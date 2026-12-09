class_name Temple
extends StaticBody3D
## The god's house. Worshippers gather in front of it and pray, which makes
## belief. It also reaches out much further than other buildings, widening
## the area where miracles can be cast.

const COLLISION_LAYER := 8
const SIZE := Vector3(10.0, 6.0, 8.0)
## The god's red, glowing from the temple's eye window.
const GLOW := Color(0.95, 0.20, 0.30)

var work_slots := WorkSlots.new(Balance.TEMPLE_WORSHIPPERS)


func _ready() -> void:
	add_to_group("temples")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y * 0.5
	add_child(collision)
	add_child(make_visual())


func footprint_radius() -> float:
	return 4.5


func can_be_worked() -> bool:
	return true


## Worshippers kneel in rows on the forecourt, in front of the door (+Z).
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var row := rng.randi_range(0, 2)
	var x := rng.randf_range(-SIZE.x * 0.4, SIZE.x * 0.4)
	return to_global(Vector3(x, 0.0, SIZE.z * 0.5 + 2.0 + row * 1.4))


## The temple's look: the artist's model if there is one, otherwise a
## placeholder: a dark stone hall with a spire and a glowing red eye.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.TEMPLE)
	if custom:
		return custom
	var root := Node3D.new()
	var stone := _material(Color(0.30, 0.28, 0.30))
	var dark := _material(Color(0.18, 0.16, 0.19))
	_box(root, Vector3(SIZE.x, 0.6, SIZE.z), Vector3(0, 0.3, 0), stone)  # Plinth.
	_box(root, Vector3(SIZE.x - 1.4, 4.2, SIZE.z - 1.4), Vector3(0, 2.7, 0), dark)  # Hall.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(root, Vector3(0.8, 5.0, 0.8), Vector3(x * (SIZE.x * 0.5 - 0.6), 2.5, z * (SIZE.z * 0.5 - 0.6)), stone)
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(SIZE.z - 0.6, 2.4, SIZE.x - 0.6)
	roof.mesh = prism
	roof.position.y = 4.8 + 1.2
	roof.rotation_degrees.y = 90.0
	roof.material_override = _material(Color(0.22, 0.10, 0.12))
	root.add_child(roof)
	var spire := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.9
	cone.height = 5.0
	cone.radial_segments = 4
	spire.mesh = cone
	spire.position = Vector3(0, 8.6, -SIZE.z * 0.25)
	spire.material_override = dark
	root.add_child(spire)
	var eye := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.7
	disc.bottom_radius = 0.7
	disc.height = 0.1
	eye.mesh = disc
	eye.rotation_degrees.x = 90.0
	eye.position = Vector3(0, 3.9, SIZE.z * 0.5 - 0.65)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = GLOW
	glow.emission_enabled = true
	glow.emission = GLOW
	glow.emission_energy_multiplier = 2.5
	eye.material_override = glow
	root.add_child(eye)
	_box(root, Vector3(2.0, 2.8, 0.2), Vector3(0, 1.9, SIZE.z * 0.5 - 0.65), _material(Color(0.08, 0.05, 0.06)))  # Door.
	return root


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.position = at
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m
