class_name Field
extends StaticBody3D
## A crop field. Farmers work it for food. The placeholder is tilled earth,
## draped over the terrain, with rows of crops.

const COLLISION_LAYER := 8

@export var size := Vector2(14.0, 10.0)

var terrain: Terrain
var work_slots := WorkSlots.new(Balance.FIELD_WORKERS)


func _ready() -> void:
	add_to_group("fields")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 0.4, size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_build_placeholder.call_deferred()


func footprint_radius() -> float:
	return minf(size.x, size.y) * 0.5


func can_be_worked() -> bool:
	return true


## A random spot among the crops.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var local := Vector3(rng.randf_range(-0.4, 0.4) * size.x, 0.0, rng.randf_range(-0.4, 0.4) * size.y)
	return global_transform * local


func _ground(local_x: float, local_z: float) -> float:
	if terrain == null:
		return 0.0
	var p := global_transform * Vector3(local_x, 0.0, local_z)
	return terrain.height_at(p.x, p.z) - global_position.y


func _build_placeholder() -> void:
	var custom := Assets.instance_or_null(Assets.FIELD)
	if custom:
		custom.scale = Vector3(size.x / 14.0, 1.0, size.y / 10.0)
		add_child(custom)
		if terrain:
			_drape_custom(custom)
		return
	# Soil: a grid that follows the ground, lifted slightly.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := ceili(size.x)
	var nz := ceili(size.y)
	for j: int in nz:
		for i: int in nx:
			var x0 := -size.x * 0.5 + size.x * i / nx
			var x1 := -size.x * 0.5 + size.x * (i + 1) / nx
			var z0 := -size.y * 0.5 + size.y * j / nz
			var z1 := -size.y * 0.5 + size.y * (j + 1) / nz
			var a := Vector3(x0, _ground(x0, z0) + 0.06, z0)
			var b := Vector3(x1, _ground(x1, z0) + 0.06, z0)
			var c := Vector3(x0, _ground(x0, z1) + 0.06, z1)
			var d := Vector3(x1, _ground(x1, z1) + 0.06, z1)
			for v: Vector3 in [a, b, c, b, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	var soil := MeshInstance3D.new()
	soil.mesh = st.commit()
	soil.material_override = _material(Color(0.40, 0.27, 0.16))
	add_child(soil)
	# Crops: rows of small tufts.
	var tuft := BoxMesh.new()
	tuft.size = Vector3(0.45, 0.7, 0.45)
	var crops := MultiMesh.new()
	crops.transform_format = MultiMesh.TRANSFORM_3D
	crops.mesh = tuft
	var rows := int(size.y / 1.25)
	var per_row := int(size.x / 0.9)
	crops.instance_count = rows * per_row
	var k := 0
	for r: int in rows:
		for c: int in per_row:
			var x := -size.x * 0.5 + 0.6 + c * 0.9
			var z := -size.y * 0.5 + 0.7 + r * 1.25
			var basis := Basis(Vector3.UP, float(k) * 1.7).scaled(Vector3.ONE * (0.8 + 0.4 * fmod(k * 0.618, 1.0)))
			crops.set_instance_transform(k, Transform3D(basis, Vector3(x, _ground(x, z) + 0.35, z)))
			k += 1
	var crop_instance := MultiMeshInstance3D.new()
	crop_instance.multimesh = crops
	crop_instance.material_override = _material(Color(0.62, 0.62, 0.22))
	add_child(crop_instance)


## Conform the low crop and soil mesh to the same surface as the placeholder.
## Each plot needs its own mesh because its terrain can have a different slope.
func _drape_custom(custom: Node3D) -> void:
	var meshes := custom.find_children("*", "MeshInstance3D", true, false)
	if custom is MeshInstance3D:
		meshes.append(custom)
	for instance: MeshInstance3D in meshes:
		var source := instance.mesh as ArrayMesh
		if source == null:
			continue
		var draped := ArrayMesh.new()
		for surface: int in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in vertices.size():
				var local := to_local(instance.to_global(vertices[i]))
				local.y += _ground(local.x, local.z)
				vertices[i] = instance.to_local(to_global(local))
			arrays[Mesh.ARRAY_VERTEX] = vertices
			draped.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays)
			draped.surface_set_material(surface, source.surface_get_material(surface))
		instance.mesh = draped


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m
