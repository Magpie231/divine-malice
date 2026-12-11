class_name Fissure
extends MeshInstance3D
## The crack an earthquake leaves in the land: a ragged strip laid over the
## ground along the fault, drawn by the fissure shader (torn red earth,
## black depths, the god's red glowing far down). It opens along its length
## as the quake tears through, stays a while, and closes up in the end.
## Every fissure is in the group "fissures", and is saved.

## The fault, as points on the ground, from where the tear began.
var points := PackedVector3Array()
## How wide it is at its widest, in metres.
var width := 1.6
## How far along it has torn open, in metres.
var opened := 0.0
## Seconds since it opened.
var age := 0.0

var _terrain: Terrain
var _material: ShaderMaterial
var _length := 0.0
var _widths := PackedFloat32Array()
var _sides := PackedFloat32Array()
var _built_to := -1.0


## A fissure along [param fault] (two or more points on the ground),
## [param crack_width] metres at its widest, not yet open.
static func create(fault: PackedVector3Array, crack_width: float, ground: Terrain, seed_value: int) -> Fissure:
	var f := Fissure.new()
	f._terrain = ground
	f.width = crack_width
	f.points = _wander(fault, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k: int in f.points.size():
		f._widths.append(rng.randf_range(0.55, 1.15))
		f._sides.append(rng.randf_range(-0.25, 0.25))
	for k: int in range(1, f.points.size()):
		f._length += f.points[k].distance_to(f.points[k - 1])
	return f


func _ready() -> void:
	add_to_group("fissures")
	set_meta(&"fx", true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/fissure.gdshader")
	var earth := Assets.texture_or_null(Assets.FISSURE_TEXTURE)
	if earth:
		_material.set_shader_parameter("has_texture", true)
		_material.set_shader_parameter("earth", earth)
	material_override = _material
	_rebuild()


func _physics_process(delta: float) -> void:
	age += delta
	var left := Balance.QUAKE_FISSURE_LIFETIME - age
	if left <= 0.0:
		queue_free()
		return
	if left < Balance.QUAKE_FISSURE_CLOSE:
		_material.set_shader_parameter("fade", left / Balance.QUAKE_FISSURE_CLOSE)
	# The land may have moved under it since.
	if _terrain and absf(_built_to - opened) > 0.01:
		_rebuild()


## The whole length of the crack, in metres.
func length() -> float:
	return _length


## Tears it open as far as [param metres] along its length.
func open_to(metres: float) -> void:
	opened = clampf(metres, 0.0, _length)
	if is_inside_tree():
		_rebuild()


## Lays the strip over the ground again (after the land has settled).
func settle() -> void:
	_built_to = -1.0
	if is_inside_tree():
		_rebuild()


func _rebuild() -> void:
	_built_to = opened
	if points.size() < 2 or opened <= 0.0:
		mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var rows: Array = []
	for k: int in points.size():
		if k > 0:
			along += points[k].distance_to(points[k - 1])
		if along > opened + 1.0:
			break
		var dir := (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)])
		dir.y = 0.0
		dir = dir.normalized()
		var side := Vector3(-dir.z, 0.0, dir.x)
		# Narrow at both ends, and pinched shut where it hasn't torn yet.
		var taper := clampf(along / 3.0, 0.15, 1.0) * clampf((_length - along) / 3.0, 0.15, 1.0)
		var tear := clampf((opened - along) / 2.5, 0.0, 1.0)
		var half := width * 0.5 * _widths[k] * taper * tear
		var mid := points[k] + side * _sides[k] * width
		var a := mid - side * half
		var b := mid + side * half
		rows.append([_on_ground(a), _on_ground(b), along])
	for k: int in range(1, rows.size()):
		var r0: Array = rows[k - 1]
		var r1: Array = rows[k]
		_vertex(st, r0[0], Vector2(r0[2], 0.0))
		_vertex(st, r1[0], Vector2(r1[2], 0.0))
		_vertex(st, r1[1], Vector2(r1[2], 1.0))
		_vertex(st, r0[0], Vector2(r0[2], 0.0))
		_vertex(st, r1[1], Vector2(r1[2], 1.0))
		_vertex(st, r0[1], Vector2(r0[2], 1.0))
	if rows.size() < 2:
		mesh = null
		return
	mesh = st.commit()


func _vertex(st: SurfaceTool, p: Vector3, uv: Vector2) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(uv)
	st.add_vertex(to_local(p))


func _on_ground(p: Vector3) -> Vector3:
	var y := _terrain.height_at(p.x, p.z) if _terrain else p.y
	return Vector3(p.x, y + 0.08, p.z)


## Breaks a straight fault into a zig-zag, a point a metre, so it looks
## torn rather than ruled.
static func _wander(fault: PackedVector3Array, seed_value: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.12
	var along := 0.0
	for k: int in range(1, fault.size()):
		var a := fault[k - 1]
		var b := fault[k]
		var span := a.distance_to(b)
		var dir := (b - a).normalized()
		var side := Vector3(-dir.z, 0.0, dir.x)
		var steps := maxi(ceili(span), 1)
		for s: int in steps:
			var t := float(s) / steps
			var offset := noise.get_noise_1d(along + t * span) * 1.6
			out.append(a.lerp(b, t) + side * offset)
		along += span
	out.append(fault[fault.size() - 1])
	return out


## What a save needs to rebuild it.
func capture() -> Dictionary:
	return {"points": points, "width": width, "opened": opened, "age": age, "widths": _widths, "sides": _sides}


static func restore(data: Dictionary, ground: Terrain) -> Fissure:
	var f := Fissure.new()
	f._terrain = ground
	f.points = data.points
	f.width = data.width
	f._widths = data.widths
	f._sides = data.sides
	f.opened = data.opened
	f.age = data.age
	for k: int in range(1, f.points.size()):
		f._length += f.points[k].distance_to(f.points[k - 1])
	return f
