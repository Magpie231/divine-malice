class_name Boulder
extends Grabbable
## A rock the hand can pick up and throw. Quarriers break it up for stone,
## and it shrinks as they do.

const VARIANTS := 6

@export var radius := 1.2
@export var variant := 0

var stone := 0
var work_slots := WorkSlots.new(Balance.BOULDER_WORKERS)

var _full_stone := 1
var _visual: Node3D
var _collision: CollisionShape3D

static var _meshes: Array[ArrayMesh] = []
static var _shapes: Array[Shape3D] = []
static var _material: StandardMaterial3D


func _ready() -> void:
	super()
	add_to_group("boulders")
	stone = maxi(1, roundi(Balance.STONE_PER_RADIUS_CUBED * radius * radius * radius))
	_full_stone = stone
	_ensure_placeholders()
	var index := variant % VARIANTS
	var visual := Assets.instance_or_null(Assets.BOULDER % index)
	if visual == null:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = _meshes[index]
		mesh_instance.material_override = _material
		visual = mesh_instance
	_visual = visual
	add_child(visual)
	_collision = CollisionShape3D.new()
	_collision.shape = _shapes[index]
	add_child(_collision)
	_apply_size()
	mass = 250.0 * radius * radius * radius
	throw_multiplier = clampf(1.3 - radius * 0.2, 0.5, 1.1)
	hold_offset = radius * 0.8


func can_be_worked() -> bool:
	return not is_held and stone > 0 and linear_velocity.length() < 0.5


## Breaks off up to [param amount] stone. The boulder shrinks as it is
## quarried and disappears when nothing is left.
func take(amount: int) -> int:
	var got := mini(amount, stone)
	stone -= got
	if stone <= 0:
		queue_free()
	else:
		_apply_size()
	return got


## Current radius, which shrinks as stone is taken.
func current_radius() -> float:
	return radius * clampf(pow(float(stone) / _full_stone, 1.0 / 3.0), 0.35, 1.0)


func work_position(from: Vector3, _rng: RandomNumberGenerator) -> Vector3:
	var flat := Vector2(from.x - global_position.x, from.z - global_position.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(1.0, 0.0)
	return global_position + Vector3(dir.x, 0.0, dir.y) * (current_radius() + 0.7)


func _apply_size() -> void:
	var r := current_radius()
	_visual.scale = Vector3.ONE * r
	_collision.scale = Vector3.ONE * r


static func _ensure_placeholders() -> void:
	if not _meshes.is_empty():
		return
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.46, 0.44, 0.45)
	_material.roughness = 1.0
	for k: int in VARIANTS:
		var mesh := _make_rock_mesh(9000 + k)
		_meshes.append(mesh)
		_shapes.append(mesh.create_convex_shape(true, true))


## A lumpy, flat-shaded unit-radius rock.
static func _make_rock_mesh(rock_seed: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = rock_seed
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 9
	sphere.rings = 5
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var noise := FastNoiseLite.new()
	noise.seed = rock_seed
	noise.frequency = 1.3
	var stretch := Vector3(rng.randf_range(1.0, 1.4), rng.randf_range(0.6, 0.9), rng.randf_range(0.9, 1.3))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)  # Flat shading: every face keeps its own normal.
	for k: int in indices.size():
		var v := verts[indices[k]]
		# Displacement depends only on position, so shared seam vertices
		# move together and the mesh stays closed.
		var bump := 1.0 + noise.get_noise_3dv(v) * 0.35
		st.add_vertex(v * bump * stretch)
	st.generate_normals()
	return st.commit()
