class_name BirdFlock
extends Node3D
## A flock of birds (roadmap 51): they wheel together high over the land,
## drifting from place to place, come down now and then to peck about on
## the ground, and roost there at night. Anything frightening nearby, the
## god's hand coming close or people walking through scatters them into
## the air; they wheel off and settle again somewhere else. Scenery, not
## saved. Drawn as one multimesh with a wing-beat shader. See the design's
## "Wildlife".

enum Mode { WHEEL, LANDING, GROUNDED, SCATTER }

## Height of the wheel above the ground under it (metres).
const WHEEL_HEIGHT := 20.0
const WHEEL_SPEED := 7.0
const FLY_SPEED := 14.0
const SCATTER_SPEED := 19.0
## Bible: birds.
const PLUMAGE := Color(0.12, 0.10, 0.12)

var terrain: Terrain
var count := 16
var mode := Mode.WHEEL
## The middle of the wheel (in the air), or the patch of ground it is on.
var centre := Vector3.ZERO
## Where the wheel is drifting to.
var goal := Vector3.ZERO

var _rng := RandomNumberGenerator.new()
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
## Per bird: orbit radius, angle, angular speed, height offset.
var _orbit: Array[Vector4] = []
var _spot := PackedVector3Array()
var _landed := PackedByteArray()
var _flap := PackedFloat32Array()
var _fold := PackedFloat32Array()
var _yaw := PackedFloat32Array()
var _timer := 0.0
var _check := 0.0
var _hop := 0.0
var _clock := 0.0
var _mm: MultiMesh
var _mmi: MultiMeshInstance3D


func _ready() -> void:
	add_to_group("bird_flocks")
	_rng.seed = get_instance_id()
	_build()


## Puts the flock in the air over [param at].
func setup(at: Vector3) -> void:
	centre = Vector3(at.x, _ground(at) + WHEEL_HEIGHT, at.z)
	goal = centre
	_pos.resize(count)
	_vel.resize(count)
	_spot.resize(count)
	_landed.resize(count)
	_flap.resize(count)
	_fold.resize(count)
	_yaw.resize(count)
	_orbit.clear()
	var turn := 1.0 if _rng.randf() < 0.5 else -1.0
	for i: int in count:
		var o := Vector4(_rng.randf_range(3.0, 10.0), _rng.randf() * TAU, turn * _rng.randf_range(0.45, 0.8), _rng.randf_range(-2.5, 2.5))
		_orbit.append(o)
		_pos[i] = centre + Vector3(cos(o.y) * o.x, o.w, sin(o.y) * o.x)
		_vel[i] = Vector3.ZERO
		_landed[i] = 0
		_flap[i] = 0.5
		_fold[i] = 0.0
	_timer = _rng.randf_range(15.0, 35.0)
	if _mm:
		_mm.instance_count = count
		_push()


func is_grounded() -> bool:
	return mode == Mode.GROUNDED


## Where its birds are on average.
func middle() -> Vector3:
	var sum := Vector3.ZERO
	for p in _pos:
		sum += p
	return sum / maxf(count, 1)


## Whether any bird is within [param reach] of [param point] (flat).
func near(point: Vector3, reach: float) -> bool:
	for p in _pos:
		if Vector2(p.x - point.x, p.z - point.z).length() < reach:
			return true
	return false


## Every bird bursts up and away from [param from], then the flock wheels
## off and settles somewhere else.
func scatter(from: Vector3) -> void:
	if mode == Mode.SCATTER:
		return
	var was_down := mode == Mode.GROUNDED or mode == Mode.LANDING
	mode = Mode.SCATTER
	_timer = 2.6
	for i: int in count:
		var away := Vector3(_pos[i].x - from.x, 0.0, _pos[i].z - from.z)
		away = away.normalized() if away.length() > 0.2 else Vector3(cos(_rng.randf() * TAU), 0.0, sin(_rng.randf() * TAU))
		_spot[i] = _pos[i] + away.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6)) * _rng.randf_range(14.0, 26.0) + Vector3.UP * _rng.randf_range(12.0, 20.0)
		_landed[i] = 0
		_vel[i] += Vector3.UP * 6.0
	var flee := Vector3(middle().x - from.x, 0.0, middle().z - from.z)
	flee = flee.normalized() if flee.length() > 0.2 else Vector3.RIGHT
	goal = _air_point(middle() + flee * 45.0)
	if was_down:
		Sound.play(&"wings", middle())


## Comes down on the ground at [param spot].
func land_at(spot: Vector3) -> void:
	mode = Mode.LANDING
	centre = spot
	for i: int in count:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 6.0
		var p := spot + Vector3(cos(a) * r, 0.0, sin(a) * r)
		_spot[i] = Vector3(p.x, _ground(p) + 0.05, p.z)
		_landed[i] = 0


func _process(delta: float) -> void:
	step(delta)


## Advances the flock by [param dt] seconds.
func step(dt: float) -> void:
	_clock += dt
	_timer -= dt
	var night := DayNight.current != null and DayNight.current.is_night()
	match mode:
		Mode.WHEEL:
			var flat := Vector3(goal.x - centre.x, 0.0, goal.z - centre.z)
			if flat.length() < 4.0:
				goal = _air_point(centre + _wander())
			else:
				centre += flat.normalized() * minf(WHEEL_SPEED * dt, flat.length())
			centre.y = lerpf(centre.y, _ground(centre) + WHEEL_HEIGHT, 1.0 - exp(-0.8 * dt))
			if _timer <= 0.0 or night:
				var spot := _landing_spot(centre)
				if spot != Vector3.INF:
					land_at(spot)
				_timer = _rng.randf_range(15.0, 30.0)
			for i: int in count:
				var o := _orbit[i]
				o.y += o.z * dt
				_orbit[i] = o
				var target := centre + Vector3(cos(o.y) * o.x, o.w + sin(o.y * 2.0 + i) * 1.2, sin(o.y) * o.x)
				_fly(i, target, FLY_SPEED, dt)
		Mode.LANDING:
			var down := 0
			for i: int in count:
				if _landed[i] == 1:
					down += 1
					continue
				_fly(i, _spot[i], FLY_SPEED, dt)
				if _pos[i].distance_to(_spot[i]) < 0.35:
					_landed[i] = 1
					_pos[i] = _spot[i]
					_vel[i] = Vector3.ZERO
			if down == count:
				mode = Mode.GROUNDED
				_timer = _rng.randf_range(20.0, 45.0)
		Mode.GROUNDED:
			_hop -= dt
			if _hop <= 0.0:
				# Someone hops or turns to peck.
				_hop = _rng.randf_range(0.2, 0.6)
				var i := _rng.randi() % count
				var step_to := _spot[i] + Vector3(_rng.randf_range(-0.6, 0.6), 0.0, _rng.randf_range(-0.6, 0.6))
				_spot[i] = Vector3(step_to.x, _ground(step_to) + 0.05, step_to.z)
				_yaw[i] = _rng.randf() * TAU
			for i: int in count:
				_pos[i] = _pos[i].lerp(_spot[i], 1.0 - exp(-10.0 * dt))
			_check -= dt
			if _check <= 0.0:
				_check = 0.5
				_look_about()
			if _timer <= 0.0 and not night and mode == Mode.GROUNDED:
				mode = Mode.WHEEL
				centre = Vector3(centre.x, _ground(centre) + 8.0, centre.z)
				goal = _air_point(centre + _wander())
				_timer = _rng.randf_range(20.0, 40.0)
				Sound.play(&"wings", middle(), -6.0)
		Mode.SCATTER:
			for i: int in count:
				_fly(i, _spot[i], SCATTER_SPEED, dt)
			if _timer <= 0.0:
				mode = Mode.WHEEL
				centre = middle()
				_timer = _rng.randf_range(12.0, 25.0)
	_update_wings(dt)
	_push()


## A grounded flock flushes when the hand comes close, or anyone walks
## through it.
func _look_about() -> void:
	var hand := get_tree().get_first_node_in_group("god_hand") as GodHand
	if hand and not hand.pointer_in_sky and near(hand.pointer, Balance.BIRD_SHY_RADIUS):
		scatter(hand.pointer)
		return
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.is_alive() and near(v.global_position, 3.0):
			scatter(v.global_position)
			return
	for node in get_tree().get_nodes_in_group("bears"):
		var b := node as Node3D
		if b and near(b.global_position, 6.0):
			scatter(b.global_position)
			return


func _fly(i: int, target: Vector3, top_speed: float, dt: float) -> void:
	var to := target - _pos[i]
	var d := to.length()
	var want := to / d * minf(top_speed, d * 2.2) if d > 0.01 else Vector3.ZERO
	_vel[i] = _vel[i].lerp(want, 1.0 - exp(-2.6 * dt))
	_pos[i] += _vel[i] * dt
	var floor_y := _ground(_pos[i]) + 0.05
	if _pos[i].y < floor_y:
		_pos[i].y = floor_y
	if Vector2(_vel[i].x, _vel[i].z).length() > 0.3:
		_yaw[i] = lerp_angle(_yaw[i], atan2(-_vel[i].x, -_vel[i].z), 1.0 - exp(-8.0 * dt))


func _update_wings(dt: float) -> void:
	for i: int in count:
		var want_flap := 0.0
		var want_fold := 0.0
		if mode == Mode.GROUNDED or _landed[i] == 1:
			want_fold = 1.0
		elif mode == Mode.SCATTER or _vel[i].y > 1.0 or (mode == Mode.LANDING and _pos[i].distance_to(_spot[i]) < 4.0):
			want_flap = 1.0
		else:
			# Flap a little, glide a little.
			want_flap = clampf(0.25 + _vel[i].y * 0.3 + 0.45 * sin(_clock * 0.8 + i * 1.7), 0.0, 1.0)
		_flap[i] = lerpf(_flap[i], want_flap, 1.0 - exp(-5.0 * dt))
		_fold[i] = lerpf(_fold[i], want_fold, 1.0 - exp(-6.0 * dt))


func _push() -> void:
	if _mm == null:
		return
	for i: int in count:
		var pitch := clampf(_vel[i].y * 0.06, -0.5, 0.5)
		var b := Basis.from_euler(Vector3(pitch, _yaw[i], 0.0))
		_mm.set_instance_transform(i, Transform3D(b, _pos[i]))
		_mm.set_instance_custom_data(i, Color(float(i) * 2.399, _flap[i], _fold[i], 0.0))


func _wander() -> Vector3:
	var a := _rng.randf() * TAU
	return Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(30.0, 80.0)


## [param p] kept over the island, at wheeling height.
func _air_point(p: Vector3) -> Vector3:
	if terrain:
		var edge := terrain.half_extent * 0.8
		p.x = clampf(p.x, -edge, edge)
		p.z = clampf(p.z, -edge, edge)
	return Vector3(p.x, _ground(p) + WHEEL_HEIGHT, p.z)


## Open, dry, gentle ground near [param p] to come down on, or INF.
func _landing_spot(p: Vector3) -> Vector3:
	if terrain == null:
		return Vector3(p.x, 0.0, p.z)
	for _try: int in 8:
		var a := _rng.randf() * TAU
		var q := p + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.0, 30.0)
		if not terrain.is_inside(q.x, q.z):
			continue
		var h := terrain.height_at(q.x, q.z)
		if h > 1.5 and terrain.normal_at(q.x, q.z).y > 0.85:
			return Vector3(q.x, h, q.z)
	return Vector3.INF


## The ground (or the sea's surface) under [param p].
func _ground(p: Vector3) -> float:
	if terrain == null or not terrain.is_inside(p.x, p.z):
		return 0.0
	return maxf(terrain.height_at(p.x, p.z), 0.0)


# --- Look ---------------------------------------------------------------

func _build() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = bird_mesh()
	_mm.instance_count = count
	_mmi = MultiMeshInstance3D.new()
	_mmi.multimesh = _mm
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/bird.gdshader")
	mat.set_shader_parameter("color", PLUMAGE)
	_mmi.material_override = mat
	# The flock's birds roam the island: never cull it by its bounds.
	_mmi.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 400, 4000))
	add_child(_mmi)
	if not _pos.is_empty():
		_push()


## The artist's bird (the first mesh in its scene, wings along X, facing
## −Z), or a placeholder: a slim body and two swept, pointed wings, about
## 1.3 m across so it reads from the god's height.
static func bird_mesh() -> Mesh:
	var custom := Assets.instance_or_null(Assets.BIRD)
	if custom:
		var found := custom.find_children("*", "MeshInstance3D", true, false)
		var mesh: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
		custom.free()
		if mesh:
			return mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var tris := [
		# Body: a long diamond.
		[Vector3(0.0, 0.0, -0.3), Vector3(0.07, 0.0, 0.0), Vector3(0.0, 0.0, 0.3)],
		[Vector3(0.0, 0.0, -0.3), Vector3(0.0, 0.0, 0.3), Vector3(-0.07, 0.0, 0.0)],
		# Tail.
		[Vector3(0.0, 0.0, 0.2), Vector3(0.09, 0.0, 0.42), Vector3(-0.09, 0.0, 0.42)],
	]
	for side: float in [-1.0, 1.0]:
		tris.append([Vector3(0.05 * side, 0.0, -0.1), Vector3(0.38 * side, 0.0, -0.06), Vector3(0.05 * side, 0.0, 0.12)])
		tris.append([Vector3(0.38 * side, 0.0, -0.06), Vector3(0.66 * side, 0.0, 0.14), Vector3(0.05 * side, 0.0, 0.12)])
	for tri: Array in tris:
		for v: Vector3 in tri:
			st.add_vertex(v)
	return st.commit()
