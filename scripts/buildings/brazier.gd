class_name Brazier
extends StaticBody3D
## The brazier: a great clay bowl of fire on a basalt plinth, ringed with
## charred practice stakes. It trains torchbearers, the evil god's own
## soldiers: order a man to it, or drop him by it, and he takes up a torch
## (design, "War", Torchbearers). They wait round the bowl, swinging their
## torches, until they are sent to burn someone else's village. It does not
## burn: it is already on fire.

const COLLISION_LAYER := 8
const SIZE := Vector3(5.0, 2.2, 5.0)
## The bowl's flames, on the plinth.
const FLAME_AT := Vector3(0.0, 1.55, 0.0)

var work_slots := WorkSlots.new(Balance.BRAZIER_TORCHES)


func _ready() -> void:
	add_to_group("braziers")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, SIZE.y, 2.4)  # Only the plinth and bowl are solid.
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y * 0.5
	add_child(collision)
	add_child(make_visual())
	if not has_node("Bowl"):
		var flames := Effects.flames(Vector3(1.2, 0.9, 1.2))
		flames.name = "Bowl"
		flames.position = FLAME_AT
		add_child(flames)
		Sound.attach_loop(flames, &"fire_loop", -10.0)
	Structure.attach(self, Balance.TOUGHNESS.brazier)


func footprint_radius() -> float:
	return 2.5


func can_be_worked() -> bool:
	return true


## Only torchbearers wait here: spearmen and archers have their own yards.
func takes(worker: Node) -> bool:
	var arms = worker.get("arms")
	return arms == null or arms == Jobs.Arms.TORCH


## A place in the ring round the bowl, just inside the stakes.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var a := (rng.randi_range(0, 5) + 0.5) * TAU / 6.0
	return to_global(Vector3(cos(a), 0.0, sin(a)) * 2.6)


## Knocked flat: the structure has thrown the rubble about.
func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("brazier"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a basalt plinth, a fat clay bowl
## blackened at the lip, and six charred stakes in a ring.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.BRAZIER)
	if custom:
		return custom
	var root := Node3D.new()
	var stone := _material(Color(0.16, 0.15, 0.16))
	var clay := _material(Color(0.50, 0.22, 0.13))
	var soot := _material(Color(0.08, 0.07, 0.07))
	var earth := _material(Color(0.32, 0.17, 0.11))
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color(1.0, 0.45, 0.12)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.38, 0.08)
	ember.emission_energy_multiplier = 2.0
	# Scorched earth round it.
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = SIZE.x * 0.5
	disc.bottom_radius = SIZE.x * 0.5
	disc.height = 0.05
	ground.mesh = disc
	ground.material_override = earth
	ground.position.y = 0.025
	root.add_child(ground)
	_box(root, Vector3(2.2, 0.7, 2.2), Vector3(0, 0.35, 0), stone)  # Plinth.
	var bowl := MeshInstance3D.new()
	var bowl_mesh := CylinderMesh.new()
	bowl_mesh.top_radius = 1.05
	bowl_mesh.bottom_radius = 0.55
	bowl_mesh.height = 0.8
	bowl.mesh = bowl_mesh
	bowl.material_override = clay
	bowl.position.y = 1.1
	root.add_child(bowl)
	var lip := MeshInstance3D.new()
	var lip_mesh := TorusMesh.new()
	lip_mesh.inner_radius = 0.92
	lip_mesh.outer_radius = 1.12
	lip.mesh = lip_mesh
	lip.material_override = soot
	lip.position.y = 1.5
	root.add_child(lip)
	var coals := MeshInstance3D.new()
	var coal_mesh := CylinderMesh.new()
	coal_mesh.top_radius = 0.95
	coal_mesh.bottom_radius = 0.95
	coal_mesh.height = 0.05
	coals.mesh = coal_mesh
	coals.material_override = ember
	coals.position.y = 1.45
	root.add_child(coals)
	for k: int in 6:
		var a := k * TAU / 6.0
		var stake := _box(root, Vector3(0.16, 1.7, 0.16), Vector3(cos(a), 0.0, sin(a)) * 2.2 + Vector3(0, 0.85, 0), soot)
		stake.rotation_degrees = Vector3(sin(k * 1.7) * 8.0, 0.0, cos(k * 2.3) * 8.0)  # Crooked.
	return root


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
