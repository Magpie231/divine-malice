class_name CrabBeach
extends Node3D
## A beach's crabs (roadmap 78): dozens of small shore crabs scuttling
## sideways over a stretch of sand, drawn as one MultiMesh (the crab model,
## WI-81, or a placeholder). They dig into the sand when anyone comes near,
## come out in crowds at night (by day only some are about), and pick clean
## any body left lying on their beach for CRAB_PICK_TIME seconds, after
## which it can't be raised. Foragers (roadmap 80) gather them. Put back
## fresh when a game loads. See the design, roadmap 78.

## Bible: crab shell.
const SHELL := Color(0.78, 0.55, 0.36)
## How often the crabs look about and move on (seconds).
const STEP := 0.2
## Crabs are drawn larger than life so a beach's crowd reads from above.
const READ_SCALE := 1.6

var terrain: Terrain
## Crabs: position (x, z), facing, and how far out of the sand (0 hidden,
## 1 out), in parallel arrays.
var _at: PackedVector2Array = []
var _facing: PackedFloat32Array = []
var _out: PackedFloat32Array = []
var _dir: PackedFloat32Array = []
var _multimesh: MultiMesh
var _rng := RandomNumberGenerator.new()
var _clock := 0.0
## Bodies on this beach and how long the crabs have been at them.
var _picking := {}
var _scuttled := 0.0


func _ready() -> void:
	add_to_group("crab_beaches")
	_rng.seed = get_instance_id()


## [param count] crabs over the beach round [param center], on sand
## between the tide line and the dunes.
func setup(center: Vector3, count: int) -> void:
	global_position = center
	for _k: int in count * 3:
		if _at.size() >= count:
			break
		var a := _rng.randf() * TAU
		var p := Vector2(center.x, center.z) + Vector2(cos(a), sin(a)) * _rng.randf_range(0.0, Balance.CRAB_BEACH_RADIUS)
		if not _sand(p):
			continue
		_at.append(p)
		_facing.append(_rng.randf() * TAU)
		_out.append(1.0)
		_dir.append(1.0 if _rng.randf() < 0.5 else -1.0)
	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.mesh = crab_mesh()
	_multimesh.instance_count = _at.size()
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _multimesh
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_draw()


func count() -> int:
	return _at.size()


## How many are out of the sand now.
func out_count() -> int:
	var n := 0
	for k: int in _out.size():
		if _out[k] > 0.5:
			n += 1
	return n


func _sand(p: Vector2) -> bool:
	if terrain == null:
		return true
	if not terrain.is_inside(p.x, p.y):
		return false
	var h := terrain.height_at(p.x, p.y)
	return h > 0.05 and h < 1.6


func _physics_process(delta: float) -> void:
	_clock += delta
	if _clock < STEP:
		return
	step(_clock)
	_clock = 0.0


## Advances the crabs by [param dt] seconds.
func step(dt: float) -> void:
	var night := DayNight.current != null and DayNight.current.is_night()
	var people: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.is_alive() and not v.is_held and not v.indoors and Vector2(v.global_position.x - global_position.x, v.global_position.z - global_position.z).length() < Balance.CRAB_BEACH_RADIUS + Balance.CRAB_SHY + 2.0:
			people.append(Vector2(v.global_position.x, v.global_position.z))
	_scuttled = maxf(_scuttled - dt, 0.0)
	for k: int in _at.size():
		var p := _at[k]
		var shy := false
		for person in people:
			if p.distance_to(person) < Balance.CRAB_SHY:
				shy = true
				break
		# By day only every third crab is about.
		var wants_out := not shy and (night or k % 3 == 0)
		if shy and _out[k] > 0.9 and _scuttled <= 0.0:
			_scuttled = 6.0
			Sound.play(&"crab_scuttle", Vector3(p.x, global_position.y, p.y))
		_out[k] = move_toward(_out[k], 1.0 if wants_out else 0.0, dt * (1.5 if wants_out else 4.0))
		if _out[k] < 0.9:
			continue
		# Sideways, in fits and starts, turning back at the beach's edge.
		if _rng.randf() < dt * 0.6:
			_dir[k] = -_dir[k]
		var side := Vector2(cos(_facing[k]), -sin(_facing[k])) * _dir[k]
		var next := p + side * dt * 0.5
		if _sand(next) and next.distance_to(Vector2(global_position.x, global_position.z)) < Balance.CRAB_BEACH_RADIUS:
			_at[k] = next
		else:
			_dir[k] = -_dir[k]
			_facing[k] += _rng.randf_range(-0.6, 0.6)
	_pick_bodies(dt)
	_draw()


## Bodies left lying on the beach are picked clean.
func _pick_bodies(dt: float) -> void:
	var here := Vector2(global_position.x, global_position.z)
	for node in get_tree().get_nodes_in_group("corpses"):
		var body := node as Villager
		if body == null or body.is_held or body.picked_clean or body.is_queued_for_deletion():
			continue
		if Vector2(body.global_position.x, body.global_position.z).distance_to(here) > Balance.CRAB_BEACH_RADIUS + 2.0:
			_picking.erase(body)
			continue
		var t: float = _picking.get(body, 0.0) + dt
		_picking[body] = t
		if t >= Balance.CRAB_PICK_TIME:
			body.picked_clean = true
			_picking.erase(body)
			Settlement.tell(body.settlement, Quips.picked_clean(body.villager_name))
	for body in _picking.keys():
		if not is_instance_valid(body):
			_picking.erase(body)


func _draw() -> void:
	if _multimesh == null:
		return
	for k: int in _at.size():
		var p := _at[k]
		var h := terrain.height_at(p.x, p.y) if terrain else global_position.y
		var dig := 1.0 - _out[k]
		var basis := Basis(Vector3.UP, _facing[k]).scaled(Vector3.ONE * (READ_SCALE if _out[k] > 0.05 else 0.001))
		var wobble := sin(_clock * 40.0 + k) * 0.02 if _out[k] > 0.9 else 0.0
		_multimesh.set_instance_transform(k, Transform3D(basis, to_local(Vector3(p.x, h - dig * 0.12 + 0.01, p.y)) + Vector3(wobble, 0.0, 0.0)))


## The crab model's first mesh, or a placeholder: a flat shell with legs
## splayed and one big claw.
static func crab_mesh() -> Mesh:
	var custom := Assets.instance_or_null(Assets.CRAB)
	if custom:
		var mesh_node := custom.find_children("*", "MeshInstance3D", true, false)
		if not mesh_node.is_empty():
			var mesh := (mesh_node[0] as MeshInstance3D).mesh
			custom.free()
			return mesh
		custom.free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shell := SphereMesh.new()
	shell.radius = 0.1
	shell.height = 0.07
	shell.radial_segments = 8
	shell.rings = 3
	st.append_from(shell, 0, Transform3D(Basis(), Vector3(0, 0.04, 0)))
	var leg := BoxMesh.new()
	leg.size = Vector3(0.12, 0.015, 0.015)
	for side: float in [-1.0, 1.0]:
		for k: int in 3:
			st.append_from(leg, 0, Transform3D(Basis(Vector3.UP, side * (0.4 - k * 0.4)), Vector3(side * 0.12, 0.02, -0.04 + k * 0.04)))
	var claw := BoxMesh.new()
	claw.size = Vector3(0.06, 0.03, 0.05)
	st.append_from(claw, 0, Transform3D(Basis(), Vector3(0.06, 0.03, -0.1)))
	st.append_from(claw, 0, Transform3D(Basis().scaled(Vector3.ONE * 0.6), Vector3(-0.05, 0.03, -0.09)))
	var mesh := st.commit()
	mesh.surface_set_material(0, VillageStyle.material(SHELL))
	return mesh
