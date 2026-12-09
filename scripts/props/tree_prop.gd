class_name TreeProp
extends Grabbable
## A tree. Rooted (static) until the hand rips it out of the ground, after
## which it is an ordinary physics object. Later: a source of wood.

enum Kind { PINE, BROADLEAF }

@export var kind := Kind.PINE
@export var size := 1.0

var rooted := true

static var _trunk_mesh: CylinderMesh
static var _pine_meshes: Array[CylinderMesh] = []
static var _broadleaf_mesh: SphereMesh
static var _trunk_material: StandardMaterial3D
static var _pine_material: StandardMaterial3D
static var _broadleaf_material: StandardMaterial3D


func _ready() -> void:
	super()
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	_ensure_placeholders()
	var slot := Assets.TREE_PINE if kind == Kind.PINE else Assets.TREE_BROADLEAF
	var visual := Assets.instance_or_null(slot)
	if visual == null:
		visual = _build_placeholder()
	visual.scale = Vector3.ONE * size
	add_child(visual)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.7
	capsule.height = 6.5
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position = Vector3(0.0, 3.25, 0.0)
	collision.scale = Vector3.ONE * size
	collision.position *= size
	add_child(collision)
	mass = 150.0 * size
	throw_multiplier = 0.8
	# The hand holds a tree a little above the middle of the trunk.
	hold_offset = 4.0 * size


func grab() -> void:
	rooted = false
	super()


func _build_placeholder() -> Node3D:
	var root := Node3D.new()
	var trunk := MeshInstance3D.new()
	trunk.mesh = _trunk_mesh
	trunk.material_override = _trunk_material
	trunk.position.y = 2.0
	root.add_child(trunk)
	if kind == Kind.PINE:
		var heights := [3.4, 4.9, 6.2]
		for k: int in _pine_meshes.size():
			var cone := MeshInstance3D.new()
			cone.mesh = _pine_meshes[k]
			cone.material_override = _pine_material
			cone.position.y = heights[k]
			root.add_child(cone)
	else:
		var crown := MeshInstance3D.new()
		crown.mesh = _broadleaf_mesh
		crown.material_override = _broadleaf_material
		crown.position.y = 4.8
		root.add_child(crown)
	return root


static func _ensure_placeholders() -> void:
	if _trunk_mesh:
		return
	_trunk_mesh = CylinderMesh.new()
	_trunk_mesh.top_radius = 0.18
	_trunk_mesh.bottom_radius = 0.32
	_trunk_mesh.height = 4.0
	_trunk_mesh.radial_segments = 7
	for spec: Array in [[1.7, 3.0], [1.3, 2.5], [0.85, 2.1]]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = spec[0]
		cone.height = spec[1]
		cone.radial_segments = 8
		_pine_meshes.append(cone)
	_broadleaf_mesh = SphereMesh.new()
	_broadleaf_mesh.radius = 2.1
	_broadleaf_mesh.height = 3.4
	_broadleaf_mesh.radial_segments = 10
	_broadleaf_mesh.rings = 6
	_trunk_material = _flat(Color(0.36, 0.25, 0.16))
	_pine_material = _flat(Color(0.15, 0.32, 0.17))
	_broadleaf_material = _flat(Color(0.30, 0.47, 0.17))


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
