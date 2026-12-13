class_name TidalWave
extends Node3D
## The Tidal Wave (roadmap 81). The god drags from the sea towards a coast,
## and a wall of water as wide as the drag rises out at sea and runs up the
## shore, further and higher the longer the drag. Whatever it reaches is
## carried off: people are thrown along with it and some drown, fields are
## swamped with salt and lie fallow for a season, huts and reed buildings
## are knocked flat and sturdier ones battered, boats capsize and fires go
## out. Where it gives out it leaves a stranded catch for the nearest
## village and a litter of wreckage. Frees itself when it has drained away.

## Where the drag began (out at sea), and the way the wave runs (flat).
var from := Vector3.ZERO
var dir := Vector3.FORWARD
var terrain: Terrain
var width := Balance.TIDE_WIDTH_MIN
var height := Balance.TIDE_HEIGHT_MIN
## How far up the shore it runs, past the waterline.
var run := Balance.TIDE_RUN_MIN
## How far along [member dir] from [member from] the waterline is, and the
## wave's front now.
var shore_at := 0.0
var front := 0.0
var drowned := 0
var flattened := 0
var done := false
var _hit := {}
var _rng := RandomNumberGenerator.new()
var _fx: Node3D


## How far along the drag's direction from [param start] the land begins
## (within 200 m), or -1 if it doesn't.
static func shore_distance(ground: Terrain, start: Vector3, direction: Vector3) -> float:
	if ground == null:
		return -1.0
	for k: int in 200:
		var p := start + direction * float(k)
		if ground.height_at(p.x, p.z) > 0.0:
			return float(k)
	return -1.0


## Why a wave can't be dragged from [param start] to [param end]: "dry"
## (it must start at sea), "shore" (no coast that way) or "" (it can).
static func refusal(ground: Terrain, start: Vector3, end: Vector3) -> String:
	if ground == null or ground.height_at(start.x, start.z) > -Balance.TIDE_START_DEPTH:
		return "dry"
	var flat := Vector3(end.x - start.x, 0.0, end.z - start.z)
	if flat.length() < 0.01 or shore_distance(ground, start, flat.normalized()) < 0.0:
		return "shore"
	return ""


## A wave dragged from [param start] towards [param end]; the drag's length
## sets its width, height and run.
static func create(start: Vector3, end: Vector3, ground: Terrain, seed_value: int) -> TidalWave:
	var w := TidalWave.new()
	w.terrain = ground
	w._rng.seed = seed_value
	var flat := Vector3(end.x - start.x, 0.0, end.z - start.z)
	w.dir = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	w.from = Vector3(start.x, 0.0, start.z)
	var strength := clampf(flat.length() / Balance.TIDE_DRAG_FULL, 0.0, 1.0)
	w.width = clampf(flat.length(), Balance.TIDE_WIDTH_MIN, Balance.TIDE_WIDTH_MAX)
	w.height = lerpf(Balance.TIDE_HEIGHT_MIN, Balance.TIDE_HEIGHT_MAX, strength)
	w.run = lerpf(Balance.TIDE_RUN_MIN, Balance.TIDE_RUN_MAX, strength)
	w.shore_at = maxf(shore_distance(ground, w.from, w.dir), 0.0)
	# It rises a little way out, so it is seen coming without a long wait.
	w.front = maxf(w.shore_at - 35.0, 0.0)
	w.position = w.from + w.dir * w.front
	return w


func _ready() -> void:
	add_to_group("tidal_waves")
	_fx = MiracleEffects.tidal_wave()
	add_child(_fx)
	look_at(global_position + dir, Vector3.UP)
	_shape_fx()
	var landfall := from + dir * shore_at
	Sound.play(&"tidal_wave", landfall)
	Events.shake_ground(landfall, 0.5, 4.0)
	Events.terrify(landfall, Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT * 0.5)


func _physics_process(delta: float) -> void:
	step(delta)


## The water's height now: full until it reaches the shore, then sinking
## to nothing as it runs up the land.
func height_now() -> float:
	var up := clampf((front - shore_at) / run, 0.0, 1.0)
	return height * (1.0 - up * 0.85)


## How far up the shore it ends, along [member dir] from [member from].
func end_at() -> float:
	return shore_at + run


## Moves it on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	if done:
		return
	var was := front
	front = minf(front + Balance.TIDE_SPEED * dt, end_at())
	var p := from + dir * front
	p.y = 0.0
	global_position = p
	_shape_fx()
	_sweep(was - 2.0, front)
	if front >= end_at():
		_drain()


func _shape_fx() -> void:
	if _fx and is_instance_valid(_fx):
		_fx.scale = Vector3(width / 10.0, height_now() / 5.0, 1.0)
		if terrain:
			_fx.global_position.y = maxf(terrain.height_at(global_position.x, global_position.z), 0.0)


## Whether [param point] lies in the strip the wave swept between
## [param a] and [param b] along its way.
func _in_band(point: Vector3, a: float, b: float) -> bool:
	var off := Vector3(point.x - from.x, 0.0, point.z - from.z)
	var along := off.dot(dir)
	if along < a or along > b:
		return false
	return absf(off.dot(Vector3(-dir.z, 0.0, dir.x))) <= width * 0.5


## Everything in the strip from [param a] to [param b] is struck once.
func _sweep(a: float, b: float) -> void:
	var tree := get_tree()
	var push := dir * (4.0 + height_now() * 1.2)
	for node in tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or _hit.has(v) or not v.is_alive() or v.is_held or v.aboard != null or not _in_band(v.global_position, a, b):
			continue
		_hit[v] = true
		v.add_fear(Balance.TIDE_FEAR)
		v.knock(push + Vector3.UP * _rng.randf_range(2.0, 3.5), true)
		if _rng.randf() < Balance.TIDE_DROWN_CHANCE:
			v.die("drowned")
			drowned += 1
	for node in tree.get_nodes_in_group("boats"):
		var boat := node as Node3D
		if boat == null or _hit.has(boat) or not _in_band(boat.global_position, a, b):
			continue
		_hit[boat] = true
		if boat is Boat:
			(boat as Boat).roll_storm(0.0)  # Over it goes, unless blessed.
		elif boat.has_method(&"capsize"):
			boat.call(&"capsize")
	for node in tree.get_nodes_in_group("event_boats"):
		var visitor := node as EventBoat
		if visitor and not _hit.has(visitor) and _in_band(visitor.global_position, a, b):
			_hit[visitor] = true
			visitor.capsize()
	for node in tree.get_nodes_in_group("fields"):
		var field := node as Field
		if field and not _hit.has(field) and _in_band(field.global_position, a, b):
			_hit[field] = true
			field.strip(Balance.SEASON_LENGTH)
	if FireSystem.current:
		for burning in FireSystem.current.burning_nodes():
			if _in_band(burning.global_position, a, b):
				FireSystem.current.extinguish(burning)
	for node in tree.get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null:
			continue
		var standing: Array = village.buildings.duplicate()
		standing.append_array(village.stores)
		for building in standing:
			if not is_instance_valid(building) or building.is_queued_for_deletion() or _hit.has(building):
				continue
			if not _in_band(building.global_position, a, b):
				continue
			_hit[building] = true
			var structure := Structure.of(building)
			if structure == null:
				continue
			if structure.toughness <= Balance.TIDE_FLATTENS and structure.can_fall:
				structure.collapse()
				flattened += 1
			else:
				structure.heave(Balance.TIDE_BATTER)
	for group: StringName in [&"goats", &"rabbits", &"foxes"]:
		for node in tree.get_nodes_in_group(group):
			var beast := node as Node3D
			if beast == null or _hit.has(beast) or beast.is_queued_for_deletion() or not _in_band(beast.global_position, a, b):
				continue
			_hit[beast] = true
			var loose := beast as Grabbable
			if loose and loose.is_held:
				continue
			if group != &"goats" or _rng.randf() < Balance.TIDE_DROWN_CHANCE:
				if beast.has_method(&"die"):
					beast.call(&"die", "drowned")


## It gives out: the water drains back, leaving fish and wreckage behind.
func _drain() -> void:
	done = true
	var end := from + dir * end_at()
	end.y = terrain.height_at(end.x, end.z) if terrain else 0.0
	_strand_catch(end)
	var side := Vector3(-dir.z, 0.0, dir.x)
	for k: int in Balance.TIDE_DEBRIS:
		var at := end - dir * _rng.randf_range(2.0, run * 0.5) + side * _rng.randf_range(-width * 0.5, width * 0.5)
		at.y = (terrain.height_at(at.x, at.z) if terrain else 0.0) + 0.5
		var color := Color(0.30, 0.22, 0.15) if k % 3 else Color(0.52, 0.45, 0.30)
		Structure.spawn_debris(get_parent(), at, -dir * _rng.randf_range(0.5, 2.0) + Vector3.UP, color, k % 2 == 0, _rng)
	Events.say(Quips.tidal_wave(drowned, flattened))
	if _fx and is_instance_valid(_fx):
		Effects.stop_looping(_fx, 2.5)
	var tween := create_tween()
	tween.tween_interval(2.7)
	tween.tween_callback(queue_free)


## The fish left flapping on the land go to the nearest village's store.
func _strand_catch(end: Vector3) -> void:
	var best: Settlement = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null or village.is_queued_for_deletion():
			continue
		var store: Node3D = village.store_for(end)
		if store == null:
			continue
		var d := store.global_position.distance_to(end)
		if d < best_d:
			best_d = d
			best = village
	if best:
		best.add_resource("food", Balance.TIDE_CATCH)
		Settlement.tell(best, Quips.tide_catch(Balance.TIDE_CATCH))
