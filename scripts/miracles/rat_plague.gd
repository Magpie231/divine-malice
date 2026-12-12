class_name RatPlague
extends Node3D
## The Plague of Rats (roadmap 81), laid on a store or a granary. Rats pour
## up out of the ground round it and eat RATS_SHARE of its village's food
## over RATS_TIME seconds. One time in three they carry the plague into the
## village. Everyone near runs from them, and the children squeal. Frees
## itself when they have gone.

var store: Node3D
var village: Settlement
var terrain: Terrain
var time := 0.0
## Food the rats will eat, and have eaten.
var to_eat := 0
var eaten := 0
## Whether they carry the plague, and who caught it from them.
var plague := false
var infected := 0
var _rng := RandomNumberGenerator.new()
var _rats: Array[Node3D] = []
var _goals: Array[Vector3] = []
var _scan := 0.0
var _squealed := {}
var _done := false

## Rats are drawn two and a half times life size, so the swarm reads from
## the god's height (as the birds are).
const DRAW_SCALE := 2.5


## The store or granary at [param point] that rats can be laid on, or null.
static func target_at(scene_tree: SceneTree, point: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for group: StringName in [&"storehouses", &"granaries"]:
		for node in scene_tree.get_nodes_in_group(group):
			var building := node as Node3D
			if building == null or building.is_queued_for_deletion() or Settlement.owner_of(building) == null:
				continue
			var d := Vector2(building.global_position.x - point.x, building.global_position.z - point.z).length()
			if d <= Balance.RATS_REACH + 3.0 and d < best_d:
				best_d = d
				best = building
	return best


## Why rats can't be laid at [param point]: "store" (nothing to lay them
## on), "empty" (no food in it) or "" (they can).
static func refusal(scene_tree: SceneTree, point: Vector3) -> String:
	var target := target_at(scene_tree, point)
	if target == null:
		return "store"
	if int(Settlement.owner_of(target).stock.get("food", 0)) <= 0:
		return "empty"
	return ""


static func create(target: Node3D, ground: Terrain, seed_value: int) -> RatPlague:
	var r := RatPlague.new()
	r.store = target
	r.terrain = ground
	r.village = Settlement.owner_of(target)
	r._rng.seed = seed_value
	r.to_eat = floori(int(r.village.stock.get("food", 0)) * Balance.RATS_SHARE) if r.village else 0
	r.plague = r._rng.randf() < Balance.RATS_PLAGUE_CHANCE
	r.position = target.global_position
	return r


func _ready() -> void:
	add_to_group("rat_plagues")
	for k: int in 3:
		var a := TAU * k / 3.0 + _rng.randf_range(-0.4, 0.4)
		MiracleEffects.rats_burst(get_parent(), _ground(global_position + Vector3(cos(a), 0.0, sin(a)) * _ring()))
	for k: int in Balance.RATS_COUNT:
		var rat := MiracleEffects.rat()
		rat.scale = Vector3.ONE * DRAW_SCALE
		add_child(rat)
		var a := _rng.randf() * TAU
		rat.global_position = _ground(global_position + Vector3(cos(a), 0.0, sin(a)) * _ring())
		_rats.append(rat)
		_goals.append(_new_goal())
	Sound.attach_loop(self, &"rats_loop")
	Settlement.tell(village, Quips.rats_came())


func _physics_process(delta: float) -> void:
	step(delta)


## Moves them on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	if _done:
		return
	time += dt
	if village and is_instance_valid(village):
		var due := floori(to_eat * minf(time / Balance.RATS_TIME, 1.0))
		if due > eaten:
			eaten += village.take_resource("food", due - eaten)
	_scuttle(dt)
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.5
		_scatter()
	if time >= Balance.RATS_TIME or store == null or not is_instance_valid(store):
		_finish()


## How far round the store the rats run.
func _ring() -> float:
	var r := 3.0
	if store and is_instance_valid(store) and store.has_method(&"footprint_radius"):
		r = store.call(&"footprint_radius")
	return r + _rng.randf_range(0.1, 1.4)


func _new_goal() -> Vector3:
	var a := _rng.randf() * TAU
	return _ground(global_position + Vector3(cos(a), 0.0, sin(a)) * _ring())


func _ground(p: Vector3) -> Vector3:
	p.y = terrain.height_at(p.x, p.z) if terrain else p.y
	return p


## Each rat runs to a spot round the store, then another.
func _scuttle(dt: float) -> void:
	for k: int in _rats.size():
		var rat := _rats[k]
		var to := _goals[k] - rat.global_position
		to.y = 0.0
		if to.length() < 0.3:
			_goals[k] = _new_goal()
			continue
		var step := to.normalized() * minf(3.2 * dt * _rng.randf_range(0.6, 1.4), to.length())
		rat.global_position = _ground(rat.global_position + step)
		rat.look_at(rat.global_position - to.normalized(), Vector3.UP)


## People near run from them; children squeal.
func _scatter() -> void:
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.indoors:
			continue
		if v.global_position.distance_to(global_position) > Balance.RATS_SCARE:
			continue
		v.flee_from(global_position)
		v.add_fear(0.02)
		if v.is_child and not _squealed.has(v):
			_squealed[v] = true
			v.say(&"yelp")


## Gone back into the ground, perhaps leaving the plague behind them.
func _finish() -> void:
	_done = true
	if plague and Pestilence.current and village and is_instance_valid(village):
		var people: Array = village.villagers.filter(func(v: Villager) -> bool:
			return is_instance_valid(v) and v.is_alive() and not v.undead and v.health == Villager.Health.WELL)
		people.sort_custom(func(a: Villager, b: Villager) -> bool:
			return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
		for v: Villager in people.slice(0, Balance.RATS_PLAGUE_PEOPLE):
			if Pestilence.current.infect(v):
				infected += 1
	Settlement.tell(village, Quips.rats_gone(eaten, infected > 0))
	queue_free()
