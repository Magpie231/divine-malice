class_name Earthquake
extends Node3D
## The Earthquake great miracle. The god drags across the land where it
## should split, and it does: the ground shakes for several seconds, a
## fissure tears along the drag from where it began, glowing the god's red
## far down, and the land sinks into a trench along it while one side heaves
## up. Everything near the fault is thrown about: people off their feet,
## buildings cracked and those on the fault brought down, trees toppled,
## rocks jostled. Anyone standing on the line as it opens falls in. Two
## smaller aftershocks follow. Frees itself when the last has passed.

## The fault: where the tear began and where it runs to.
var from := Vector3.ZERO
var to := Vector3.ZERO
var terrain: Terrain

var fissure: Fissure
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _jolt := 0.0
var _torn := 0.0
var _shaped := 0.0
var _dusted := 0.0
var _settle := 0.0
## [start, seconds, strength] for the main shock and its aftershocks.
var _shocks: Array = []
var _swallowed := {}


## An earthquake along the fault from [param start] to [param end] (clamped
## to the quake's length limits).
static func create(start: Vector3, end: Vector3, ground: Terrain, seed_value: int) -> Earthquake:
	var q := Earthquake.new()
	q.terrain = ground
	q._rng.seed = seed_value
	var span := Vector3(end.x - start.x, 0.0, end.z - start.z)
	var length := clampf(span.length(), Balance.QUAKE_MIN_LENGTH, Balance.QUAKE_MAX_LENGTH)
	var dir := span.normalized() if span.length() > 0.01 else Vector3.RIGHT
	q.from = start
	q.to = start + dir * length
	q.to.y = ground.height_at(q.to.x, q.to.z) if ground else start.y
	q._shocks = [[0.0, Balance.QUAKE_TIME, 1.0]]
	for k: int in Balance.QUAKE_AFTERSHOCKS:
		q._shocks.append([Balance.QUAKE_TIME + 5.0 + k * 9.0, 3.0, Balance.QUAKE_AFTERSHOCK])
	return q


func _ready() -> void:
	var fault := PackedVector3Array([from, to])
	fissure = Fissure.create(fault, Balance.QUAKE_FISSURE_WIDTH, terrain, _rng.randi())
	get_parent().add_child.call_deferred(fissure)
	Sound.play(&"quake")
	Events.shake_ground(midpoint(), 1.0, Balance.QUAKE_TIME)
	Events.terrify(midpoint(), Balance.FEAR_OF_MIRACLE * 1.5, Balance.MIRACLE_FEAR_RADIUS * 1.5)
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT)


func midpoint() -> Vector3:
	return from.lerp(to, 0.5)


func fault_length() -> float:
	return Vector2(to.x - from.x, to.z - from.z).length()


## How far [param p] is from the fault line, on the ground.
func distance_to_fault(p: Vector3) -> float:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var q := Vector2(p.x, p.z)
	var ab := b - a
	var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return q.distance_to(a + ab * t)


## How hard the ground is shaking now (0 to 1).
func strength() -> float:
	var most := 0.0
	for shock: Array in _shocks:
		var start: float = shock[0]
		var seconds: float = shock[1]
		var t := _time - start
		if t < 0.0 or t > seconds:
			continue
		# A sudden onset, a long hold, and a slow dying away.
		var envelope := clampf(t / 0.6, 0.0, 1.0) * clampf((seconds - t) / (seconds * 0.4), 0.0, 1.0)
		most = maxf(most, envelope * shock[2])
	return most


func _physics_process(delta: float) -> void:
	step(delta)


## Moves the quake on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	_time += dt
	for k: int in range(1, _shocks.size()):
		var shock: Array = _shocks[k]
		if _time - dt < shock[0] and _time >= shock[0]:
			Sound.play(&"quake", midpoint(), -8.0)
			Events.shake_ground(midpoint(), shock[2], shock[1])
	_tear(dt)
	var power := strength()
	if power > 0.0:
		_jolt -= dt
		if _jolt <= 0.0:
			_jolt += Balance.QUAKE_JOLT_EVERY
			jolt(power)
	_settle -= dt
	if _settle <= 0.0 and fissure and is_instance_valid(fissure):
		_settle = 0.3
		fissure.settle()
	var last: Array = _shocks[_shocks.size() - 1]
	if _time > last[0] + last[1] and _torn >= fault_length():
		if fissure and is_instance_valid(fissure):
			fissure.settle()
		queue_free()


## The tear runs along the fault: the fissure opens, the land sinks along
## it and heaves up on one side, dust bursts out, and anyone on the line
## falls in.
func _tear(dt: float) -> void:
	var length := fault_length()
	if _torn >= length:
		return
	var was := _torn
	_torn = minf(_torn + Balance.QUAKE_TEAR_SPEED * dt, length)
	if fissure and is_instance_valid(fissure):
		fissure.open_to(_torn / length * fissure.length())
	if was == 0.0:
		Sound.play(&"fissure", from)
	var dir := (to - from)
	dir.y = 0.0
	dir = dir.normalized()
	var side := Vector3(-dir.z, 0.0, dir.x)
	while _shaped + Balance.QUAKE_SHAPE_STEP <= _torn:
		_shaped += Balance.QUAKE_SHAPE_STEP
		var at := from + dir * _shaped
		if LandShaper.current:
			LandShaper.current.shape(at, Balance.QUAKE_TRENCH_RADIUS, -Balance.QUAKE_TRENCH_DEPTH, Balance.QUAKE_LAND_TIME)
			LandShaper.current.shape(at + side * Balance.QUAKE_UPLIFT_OFFSET, Balance.QUAKE_UPLIFT_RADIUS, Balance.QUAKE_UPLIFT, Balance.QUAKE_LAND_TIME)
		if Corruption.current:
			Corruption.current.blot(at, Balance.QUAKE_ROT_RADIUS, Balance.QUAKE_ROT)
	while _dusted + Balance.QUAKE_DUST_STEP <= _torn:
		_dusted += Balance.QUAKE_DUST_STEP
		var at := from + dir * _dusted
		at.y = terrain.height_at(at.x, at.z) if terrain else at.y
		Effects.quake_dust(get_parent(), at)
		for _k: int in 3:
			var chunk := at + side * _rng.randf_range(-0.6, 0.6)
			var fling := Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(5.0, 9.0), _rng.randf_range(-2.0, 2.0))
			Structure.spawn_debris(get_parent(), chunk + Vector3.UP * 0.3, fling, Color(0.42, 0.22, 0.13), false, _rng)
	_swallow(was)


## Anyone standing on the line where it has just torn falls in.
func _swallow(was: float) -> void:
	var dir := (to - from)
	dir.y = 0.0
	dir = dir.normalized()
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or _swallowed.has(v):
			continue
		var along := (v.global_position - from).dot(dir)
		if along < was - 0.5 or along > _torn + 0.5:
			continue
		if distance_to_fault(v.global_position) <= Balance.QUAKE_SWALLOW_WIDTH:
			_swallowed[v] = true
			v.die("swallowed")


## One jolt of the shaking, at [param power] (0 to 1).
func jolt(power: float) -> void:
	var reach := Balance.QUAKE_REACH
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_held or v.state == Villager.State.AIRBORNE:
			continue
		var near := 1.0 - distance_to_fault(v.global_position) / reach
		if near <= 0.0:
			continue
		v.add_fear(Balance.QUAKE_FEAR * power * near)
		if _rng.randf() < Balance.QUAKE_TOPPLE_PEOPLE * power * near:
			var push := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized()
			v.knock(push * 2.0 + Vector3.UP * _rng.randf_range(2.0, 3.5) * power, true)
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null:
			continue
		var standing: Array = village.buildings.duplicate()
		standing.append_array(village.stores)  # The stores shake too.
		for building in standing:
			if not is_instance_valid(building) or building.is_queued_for_deletion():
				continue
			var structure := Structure.of(building)
			if structure == null:
				continue
			var d := distance_to_fault(building.global_position)
			if d <= Balance.QUAKE_SPLIT_WIDTH + structure.reach() * 0.5 and _passed(building.global_position):
				structure.collapse()  # The ground opened under it.
				continue
			var near := 1.0 - d / reach
			if near > 0.0:
				structure.heave(Balance.QUAKE_JOLT_DAMAGE * power * near)
	for node in get_tree().get_nodes_in_group("trees"):
		var tree_prop := node as TreeProp
		if tree_prop == null or not tree_prop.rooted or tree_prop.is_held:
			continue
		var near := 1.0 - distance_to_fault(tree_prop.global_position) / reach
		if near > 0.0 and _rng.randf() < Balance.QUAKE_TOPPLE_TREES * power * near:
			topple(tree_prop)
	for group: StringName in [&"boulders", &"debris"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as RigidBody3D
			if body == null or body.freeze:
				continue
			var near := 1.0 - distance_to_fault(body.global_position) / reach
			if near > 0.0:
				body.sleeping = false
				body.apply_central_impulse(Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.5, 1.5), _rng.randf_range(-1, 1)) * body.mass * 1.5 * power * near)


## Whether the tear has reached the stretch of fault beside [param p].
func _passed(p: Vector3) -> bool:
	var dir := (to - from)
	dir.y = 0.0
	return (p - from).dot(dir.normalized()) <= _torn + 1.0


## A tree shaken out of the ground: it tips over and falls.
func topple(tree_prop: TreeProp) -> void:
	tree_prop.rooted = false
	tree_prop.freeze = false
	tree_prop.sleeping = false
	tree_prop.collision_mask = Grabbable.RESTING_MASK
	var lean := Vector3(_rng.randf_range(-1, 1), 0.0, _rng.randf_range(-1, 1)).normalized()
	tree_prop.apply_impulse(lean * tree_prop.mass * 2.5, Vector3.UP * 4.0)
	tree_prop._update_processing()
