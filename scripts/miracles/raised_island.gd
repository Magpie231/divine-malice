class_name RaisedIsland
extends Node3D
## Raise an Island (great miracle, roadmap 69). New land heaves up out of the
## open sea where the god points: the peak first, breaking the surface in
## steam, then its shoulders, then its beaches, until an island about
## Balance.ISLAND_RADIUS round stands there with a black hill in the middle.
## It comes up as raw basalt; over two seasons the black weathers from the
## shore inwards to sand and green, grass grows over it and saplings take
## root. Frees itself once the island is green. Saved while it rises and
## while it greens.

## Each vertex moves over this share of the rising (the rest is when it
## starts: the middle first, the beaches last).
const MOVE_SHARE := 0.35
## How often (s) the black is weathered back while it greens.
const GREEN_EVERY := 2.0

var center := Vector3.ZERO
var terrain: Terrain
var time := 0.0
## The vertices it moves, where each started, where each ends, when each
## starts moving (0 to 1 of the rising), how far inland each is (0 at the
## coast to 1 at the peak) and how much black each keeps once green.
var indices := PackedInt32Array()
var from := PackedFloat32Array()
var to := PackedFloat32Array()
var starts := PackedFloat32Array()
var inland := PackedFloat32Array()
var crown := PackedFloat32Array()
## Saplings planted so far (two batches).
var planted := 0

var _rng := RandomNumberGenerator.new()
var _seed := 0
var _step_timer := 0.0
var _green_timer := 0.0
var _next_surge := 0.0
var _risen := false


## An island rising at [param at].
static func create(at: Vector3, ground: Terrain, seed_value: int) -> RaisedIsland:
	var island := RaisedIsland.new()
	island.center = Vector3(at.x, 0.0, at.z)
	island.terrain = ground
	island._seed = seed_value
	island._rng.seed = seed_value
	island._plan()
	return island


## Why no island can rise at [param at], or "": "shallow" (the sea isn't
## deep enough there), "land" (other land too close), "edge" (the edge of
## the world).
static func room_for(ground: Terrain, at: Vector3) -> String:
	if ground == null:
		return "land"
	var edge := ground.half_extent - Balance.ISLAND_RADIUS * 1.5 - 10.0
	if absf(at.x) > edge or absf(at.z) > edge:
		return "edge"
	if ground.height_at(at.x, at.z) > -Balance.ISLAND_MIN_DEPTH:
		return "shallow"
	var reach := Balance.ISLAND_CLEARANCE
	var step := 4.0
	var x := -reach
	while x <= reach:
		var z := -reach
		while z <= reach:
			if x * x + z * z <= reach * reach and ground.height_at(at.x + x, at.z + z) > -0.5:
				return "land"
			z += step
		x += step
	return ""


## Whether it is still coming up out of the sea.
func is_rising() -> bool:
	return not _risen


## How green it has grown, 0 (raw basalt) to 1.
func greening() -> float:
	if not _risen:
		return 0.0
	return clampf((time - Balance.ISLAND_RISE_TIME) / Balance.ISLAND_GREEN_TIME, 0.0, 1.0)


## Works out the island's shape: the same ragged coast as the islets, a
## shelf of low land and a black cone of a hill in the middle.
func _plan() -> void:
	if terrain == null:
		return
	var coast := FastNoiseLite.new()
	coast.seed = _seed
	coast.fractal_octaves = 3
	coast.frequency = 0.028
	var plains := FastNoiseLite.new()
	plains.seed = _seed + 1
	plains.frequency = 0.045
	var ridges := FastNoiseLite.new()
	ridges.seed = _seed + 2
	ridges.frequency = 0.035
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridges.fractal_octaves = 3
	# The hill stands off-centre, so the island has a lee and a long side.
	var off := Vector2.RIGHT.rotated(_rng.randf() * TAU) * Balance.ISLAND_RADIUS * 0.18
	var r := Balance.ISLAND_RADIUS
	var reach := r * 1.5
	var n := terrain.verts_per_side
	var i0 := clampi(floori((center.x - reach + terrain.half_extent) / terrain.cell_size), 0, terrain.cells)
	var i1 := clampi(ceili((center.x + reach + terrain.half_extent) / terrain.cell_size), 0, terrain.cells)
	var j0 := clampi(floori((center.z - reach + terrain.half_extent) / terrain.cell_size), 0, terrain.cells)
	var j1 := clampi(ceili((center.z + reach + terrain.half_extent) / terrain.cell_size), 0, terrain.cells)
	for j: int in range(j0, j1 + 1):
		for i: int in range(i0, i1 + 1):
			var p := terrain.vertex_position(i, j)
			var d := Vector2(p.x - center.x, p.z - center.z).length()
			if d > reach:
				continue
			var ri := d / r + coast.get_noise_2d(p.x, p.z) * 0.34
			var land := clampf(1.0 - ri, 0.0, 1.0)
			var h := lerpf(terrain.sea_floor, 2.6 + plains.get_noise_2d(p.x, p.z) * 1.8, smoothstep(0.0, 0.3, land))
			# A ragged hill off the middle: ridges and gullies down its flanks.
			var hd := Vector2(p.x - center.x - off.x, p.z - center.z - off.y).length() / r
			var hill := clampf(1.0 - hd / 0.75, 0.0, 1.0) * smoothstep(0.08, 0.35, land)
			var rough := 0.74 + 0.26 * ridges.get_noise_2d(p.x, p.z)
			h += Balance.ISLAND_PEAK * pow(hill, 1.25) * rough
			if h <= p.y + 0.05:
				continue
			indices.append(j * n + i)
			from.append(p.y)
			to.append(h)
			starts.append((1.0 - MOVE_SHARE) * clampf(d / reach, 0.0, 1.0))
			inland.append(land)
			crown.append(0.85 * smoothstep(0.55, 0.85, hill))


func _ready() -> void:
	add_to_group(&"raised_islands")
	if _risen:
		return
	if time <= 0.0:
		Sound.play(&"island_rise", center)
		Sound.play(&"quake", center)
		Events.terrify(center, Balance.FEAR_OF_MIRACLE * 1.5, Balance.MIRACLE_FEAR_RADIUS * 2.4)
	Events.shake_ground(center, 0.55, maxf(Balance.ISLAND_RISE_TIME - time, 1.0))
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT)
	# It comes up as new black rock (under the sea it barely shows).
	if terrain:
		var black := PackedFloat32Array()
		for k: int in indices.size():
			black.append(1.0 if to[k] > -2.0 else 0.0)
		terrain.set_basalt(indices, black)


func _physics_process(delta: float) -> void:
	step(delta)


## Moves it on by [param dt] seconds. Public so tests can drive it.
func step(dt: float) -> void:
	time += dt
	if not _risen:
		_step_timer -= dt
		if _step_timer <= 0.0:
			_step_timer = Balance.ISLAND_STEP
			_raise_to(clampf(time / Balance.ISLAND_RISE_TIME, 0.0, 1.0))
		_next_surge -= dt
		if _next_surge <= 0.0:
			_next_surge = 0.45
			_surge()
		if time >= Balance.ISLAND_RISE_TIME:
			_raise_to(1.0)
			_risen = true
			Sound.play(&"steam", center)
			Events.say(Quips.island_risen())
			Chronicle.note(Quips.chronicle_island_risen(), 4.0)
		return
	_green_timer -= dt
	if _green_timer <= 0.0:
		_green_timer = GREEN_EVERY
		_weather()
	var green := greening()
	if (planted == 0 and green >= 0.5) or (planted == 1 and green >= 0.9):
		planted += 1
		_plant(Balance.ISLAND_SAPLINGS)
	if green >= 1.0:
		_weather()
		queue_free()


## Brings every vertex to where it should be at [param progress] (0 to 1)
## of the rising, and everything on the land along with it.
func _raise_to(progress: float) -> void:
	if terrain == null:
		return
	var moved := PackedInt32Array()
	var values := PackedFloat32Array()
	for k: int in indices.size():
		var f := smoothstep(0.0, 1.0, clampf((progress - starts[k]) / MOVE_SHARE, 0.0, 1.0))
		var h := lerpf(from[k], to[k], f)
		var now := terrain.heights[indices[k]]
		if h > now + 0.002:
			moved.append(indices[k])
			values.append(h)
	if moved.is_empty():
		return
	var reach := Balance.ISLAND_RADIUS * 1.5 + 1.0
	var area := Rect2(center.x - reach, center.z - reach, reach * 2.0, reach * 2.0)
	if LandShaper.current and LandShaper.current.terrain == terrain:
		LandShaper.current.move(area, func() -> void: terrain.set_vertex_heights(moved, values))
	else:
		terrain.set_vertex_heights(moved, values)


## Steam and white water where the land is breaking the surface.
func _surge() -> void:
	if terrain == null or indices.is_empty() or not is_inside_tree():
		return
	for attempt: int in 12:
		var k := _rng.randi_range(0, indices.size() - 1)
		var v := indices[k]
		var h := terrain.heights[v]
		if h > -0.8 and h < 1.2:
			var p := terrain.vertex_position(v % terrain.verts_per_side, v / terrain.verts_per_side)
			p.y = 0.0
			Effects.island_surge(get_parent(), p)
			return


## The black weathers back, from the shore inwards, to the island's crown.
func _weather() -> void:
	if terrain == null:
		return
	var green := greening()
	var caps := PackedFloat32Array()
	for k: int in indices.size():
		var g := clampf(green * 1.5 - inland[k] * 0.5, 0.0, 1.0)
		caps.append(lerpf(1.0, crown[k], g))
	terrain.cap_basalt(indices, caps)


## Saplings take root on the greened low ground.
func _plant(count: int) -> void:
	if Woodland.current == null or terrain == null or indices.is_empty():
		return
	var done := 0
	for attempt: int in count * 12:
		if done >= count:
			break
		var k := _rng.randi_range(0, indices.size() - 1)
		if to[k] < 1.5 or to[k] > 14.0 or crown[k] > 0.2:
			continue
		var v := indices[k]
		var p := terrain.vertex_position(v % terrain.verts_per_side, v / terrain.verts_per_side)
		p += Vector3(_rng.randf_range(-0.8, 0.8), 0.0, _rng.randf_range(-0.8, 0.8))
		Woodland.current.plant(p, TreeProp.Kind.values()[_rng.randi_range(0, TreeProp.Kind.size() - 1)])
		done += 1


## What a save keeps of it.
func capture() -> Dictionary:
	return {"center": [center.x, center.z], "time": time, "seed": _seed, "planted": planted, "risen": _risen,
		"indices": indices, "from": from, "to": to, "starts": starts, "inland": inland, "crown": crown}


## An island as a save left it, rising or greening.
static func restore(data: Dictionary, ground: Terrain) -> RaisedIsland:
	var island := RaisedIsland.new()
	island.center = Vector3(data.center[0], 0.0, data.center[1])
	island.terrain = ground
	island.time = data.time
	island._seed = data.seed
	island._rng.seed = data.seed + int(data.time)
	island.planted = data.planted
	island._risen = data.risen
	island.indices = data.indices
	island.from = data.from
	island.to = data.to
	island.starts = data.starts
	island.inland = data.inland
	island.crown = data.crown
	return island
