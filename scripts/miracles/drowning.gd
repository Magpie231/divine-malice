class_name Drowning
extends Node3D
## The Drowning (great calamity, roadmap 69). The sea takes a whole island:
## for Balance.DROWN_TIME seconds it shakes, heels over to one side and goes
## down, the beaches before the hills and the peak last, until all of it
## lies Balance.DROWN_FLOOR under the water. Buildings, trees and graves go
## with it; anyone left standing in deep water drowns. Its people run (for
## home over the sea if they live elsewhere, for the high ground if not),
## and every soul that drowns on it is the god's. Saved while it sinks.

## Each vertex sinks over this share of the time (the rest is when it
## starts: one side and the coast first, the peak last).
const MOVE_SHARE := 0.25
## Ground this far under the sea takes trees, graves and caves with it.
const GONE_DEPTH := 0.5

var center := Vector3.ZERO
var terrain: Terrain
var time := 0.0
## How far out (m) from [member center] the island reached.
var reach := 0.0
var indices := PackedInt32Array()
var from := PackedFloat32Array()
var starts := PackedFloat32Array()
## Those it has drowned.
var killed := 0

var _rng := RandomNumberGenerator.new()
var _mine := {}  # vertex index -> true
var _peak := Vector3.ZERO
var _step_timer := 0.0
var _run_timer := 0.0
var _fear_timer := 0.0
var _next_surge := 0.0
var _rumble := 0.0
var _done := false
var _seizure := Vector3.ZERO


## The island under [param at] sinking.
static func create(at: Vector3, ground: Terrain, seed_value: int) -> Drowning:
	var d := Drowning.new()
	d.terrain = ground
	d._rng.seed = seed_value
	d._plan(at)
	return d


## Why the island under [param at] can't be drowned, or "": "sea" (there is
## no land there), "mainland" (too big: only an island), "temple" (the
## god's own temple stands on it).
static func refusal(ground: Terrain, at: Vector3, village: Settlement) -> String:
	if ground == null:
		return "sea"
	var mass := ground.landmass_at(at.x, at.z)
	if mass < 0 or ground.height_at(at.x, at.z) <= 0.0:
		return "sea"
	if ground.landmass_cells(mass) * ground.cell_size * ground.cell_size > Balance.DROWN_MAX_AREA:
		return "mainland"
	var temple := village.temple() if village else null
	if temple and ground.landmass_at(temple.global_position.x, temple.global_position.z) == mass:
		return "temple"
	return ""


## Works out what goes down and when: the coast and one side first, the
## peak last.
func _plan(at: Vector3) -> void:
	if terrain == null:
		return
	var mass := terrain.landmass_at(at.x, at.z)
	var low := INF
	var high := -INF
	var sum := Vector3.ZERO
	var points: Array[Vector3] = []
	for v in terrain.landmass_vertices(mass, 3):
		var h := terrain.heights[v]
		if h <= Balance.DROWN_FLOOR:
			continue
		var p := terrain.vertex_position(v % terrain.verts_per_side, v / terrain.verts_per_side)
		indices.append(v)
		from.append(h)
		points.append(p)
		sum += p
		low = minf(low, h)
		if h > high:
			high = h
			_peak = p
	if indices.is_empty():
		center = at
		return
	center = sum / indices.size()
	center.y = 0.0
	for p in points:
		reach = maxf(reach, Vector2(p.x - center.x, p.z - center.z).length())
	# It heels towards one side: that side's beaches go first.
	var lean := Vector2.RIGHT.rotated(_rng.randf() * TAU)
	for k: int in indices.size():
		var p := points[k]
		var height := clampf((from[k] - maxf(low, 0.0)) / maxf(high - maxf(low, 0.0), 0.5), 0.0, 1.0)
		var side := 0.5 + 0.5 * clampf(Vector2(p.x - center.x, p.z - center.z).dot(lean) / maxf(reach, 1.0), -1.0, 1.0)
		starts.append(clampf(0.5 * height + 0.25 * side, 0.0, 1.0 - MOVE_SHARE))
	_index()


func _index() -> void:
	_mine.clear()
	for v in indices:
		_mine[v] = true


func _ready() -> void:
	add_to_group(&"drownings")
	_seizure = Vector3(center.x, center.z, reach + 8.0)
	Souls.seized.append(_seizure)
	if time <= 0.0:
		Sound.play(&"island_sink", center)
		Events.terrify(center, Balance.FEAR_OF_MIRACLE * 2.0, maxf(Balance.MIRACLE_FEAR_RADIUS * 3.0, reach + Balance.DROWN_FEAR_REACH))
	Events.shake_ground(center, 0.7, maxf(Balance.DROWN_TIME - time, 1.0))
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT)
	Chronicle.hush("drowned")


func _exit_tree() -> void:
	Souls.seized.erase(_seizure)


func _physics_process(delta: float) -> void:
	step(delta)


## Moves it on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	if _done:
		return
	time += dt
	Chronicle.hush("drowned")
	_step_timer -= dt
	if _step_timer <= 0.0:
		_step_timer = Balance.ISLAND_STEP
		_sink_to(clampf(time / Balance.DROWN_TIME, 0.0, 1.0))
		_drown_the_deep()
	_run_timer -= dt
	if _run_timer <= 0.0:
		_run_timer = Balance.DROWN_RUN_EVERY
		_run()
	_fear_timer -= dt
	if _fear_timer <= 0.0:
		_fear_timer = Balance.DROWN_FEAR_EVERY
		Events.terrify(center, Balance.DROWN_FEAR, reach + Balance.DROWN_FEAR_REACH)
	_next_surge -= dt
	if _next_surge <= 0.0:
		_next_surge = 0.35
		_surge()
	_rumble -= dt
	if _rumble <= 0.0:
		_rumble = 9.0
		Sound.play(&"quake", center)
	if time >= Balance.DROWN_TIME:
		_sink_to(1.0)
		_drown_the_deep()
		_done = true
		Souls.seized.erase(_seizure)
		Events.say(Quips.drowning(killed))
		Chronicle.note(Quips.chronicle_drowning(killed), 6.0)
		queue_free()


## Whether [param p] stands on the land it is taking.
func is_on_it(p: Vector3) -> bool:
	if terrain == null:
		return false
	var i := clampi(roundi((p.x + terrain.half_extent) / terrain.cell_size), 0, terrain.cells)
	var j := clampi(roundi((p.z + terrain.half_extent) / terrain.cell_size), 0, terrain.cells)
	return _mine.has(j * terrain.verts_per_side + i)


func _sink_to(progress: float) -> void:
	if terrain == null or indices.is_empty():
		return
	var moved := PackedInt32Array()
	var values := PackedFloat32Array()
	for k: int in indices.size():
		var f := smoothstep(0.0, 1.0, clampf((progress - starts[k]) / MOVE_SHARE, 0.0, 1.0))
		var h := lerpf(from[k], Balance.DROWN_FLOOR, f)
		if h < terrain.heights[indices[k]] - 0.002:
			moved.append(indices[k])
			values.append(h)
	if moved.is_empty():
		return
	var r := reach + 4.0
	var area := Rect2(center.x - r, center.z - r, r * 2.0, r * 2.0)
	if LandShaper.current and LandShaper.current.terrain == terrain:
		LandShaper.current.move(area, func() -> void: terrain.set_vertex_heights(moved, values))
	else:
		terrain.set_vertex_heights(moved, values)


## Anyone standing in deep water on it drowns; trees, graves and caves the
## sea has closed over are gone.
func _drown_the_deep() -> void:
	if terrain == null or not is_inside_tree():
		return
	var deep := -Balance.DROWN_DEPTH
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.aboard != null or v.state in [Villager.State.HELD, Villager.State.AIRBORNE]:
			continue
		var p := v.global_position
		if is_on_it(p) and terrain.height_at(p.x, p.z) < deep:
			v.die("drowned")
			killed += 1
	for group: StringName in [&"goats", &"bears", &"abominations", &"rabbits", &"foxes", &"wolves"]:
		for node in get_tree().get_nodes_in_group(group):
			var beast := node as Node3D
			if beast == null or beast.is_queued_for_deletion() or not is_on_it(beast.global_position):
				continue
			var loose := beast as Grabbable
			if loose and loose.is_held:
				continue
			if terrain.height_at(beast.global_position.x, beast.global_position.z) >= deep:
				continue
			if beast.has_method(&"fall_apart"):
				beast.call(&"fall_apart", "drowned")
			elif beast.has_method(&"die"):
				beast.call(&"die", "drowned")
	for group: StringName in [&"trees", &"graves", &"bear_caves"]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or thing.is_queued_for_deletion() or not is_on_it(thing.global_position):
				continue
			var loose := thing as Grabbable
			if loose and loose.is_held:
				continue
			if terrain.height_at(thing.global_position.x, thing.global_position.z) < -GONE_DEPTH:
				thing.queue_free()


## Its people run: for home if home is elsewhere, for the high ground if not.
func _run() -> void:
	if not is_inside_tree():
		return
	var high := _peak
	high.y = terrain.height_at(high.x, high.z) if terrain else high.y
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or not is_on_it(v.global_position):
			continue
		var home := _home_of(v)
		v.run_for(home if home != Vector3.INF else high)


## Where [param v]'s village stands, if not on this island; INF if it does
## (or they have none).
func _home_of(v: Villager) -> Vector3:
	var village := v.settlement
	if village == null or not is_instance_valid(village):
		return Vector3.INF
	for store in village.stores:
		if is_instance_valid(store) and not store.is_queued_for_deletion() and not is_on_it(store.global_position):
			return store.global_position
	return Vector3.INF


## Steam and white water along the shrinking coast.
func _surge() -> void:
	if terrain == null or indices.is_empty() or not is_inside_tree():
		return
	for attempt: int in 16:
		var v := indices[_rng.randi_range(0, indices.size() - 1)]
		var h := terrain.heights[v]
		if h > -0.8 and h < 0.8:
			var p := terrain.vertex_position(v % terrain.verts_per_side, v / terrain.verts_per_side)
			p.y = 0.0
			Effects.island_surge(get_parent(), p, _rng.randf() < 0.4)
			return


## What a save keeps of it.
func capture() -> Dictionary:
	return {"center": [center.x, center.z], "reach": reach, "time": time, "killed": killed,
		"peak": [_peak.x, _peak.z], "indices": indices, "from": from, "starts": starts}


## A drowning as a save left it, part sunk.
static func restore(data: Dictionary, ground: Terrain) -> Drowning:
	var d := Drowning.new()
	d.terrain = ground
	d.center = Vector3(data.center[0], 0.0, data.center[1])
	d.reach = data.reach
	d.time = data.time
	d.killed = data.killed
	d._peak = Vector3(data.peak[0], 0.0, data.peak[1])
	d.indices = data.indices
	d.from = data.from
	d.starts = data.starts
	d._rng.seed = int(data.time * 1000.0)
	d._index()
	return d
