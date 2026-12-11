class_name Barracks
extends StaticBody3D
## Where soldiers live between wars. Followers ordered or dropped here
## become soldiers and drill in the yard in front of the door (+Z) until
## they are sent on a raid. It does not burn: it is mostly spikes.

const COLLISION_LAYER := 8
const SIZE := Vector3(8.0, 4.0, 6.0)
## The god's red, on the banner.
const BANNER := Color(0.95, 0.20, 0.30)

var work_slots := WorkSlots.new(Balance.BARRACKS_SOLDIERS)


func _ready() -> void:
	add_to_group("barracks")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y * 0.5
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.barracks)


func footprint_radius() -> float:
	return 3.5


func can_be_worked() -> bool:
	return true


## Only spearmen drill here: archers go to the archery range.
func takes(worker: Node) -> bool:
	var arms = worker.get("arms")
	return arms == null or arms == Jobs.Arms.SPEAR


## Soldiers drill in two ranks in the yard in front of the door.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var rank := rng.randi_range(0, 1)
	var x := (rng.randi_range(0, 3) - 1.5) * 1.6
	return to_global(Vector3(x, 0.0, SIZE.z * 0.5 + 2.2 + rank * 1.6))


## The artist's model, or a placeholder: a low clay hall on a dark plinth,
## a ring of sharpened stakes, and a red banner.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.BARRACKS)
	if custom:
		return custom
	var root := Node3D.new()
	var stone := _material(Color(0.22, 0.20, 0.21))
	var clay := _material(Color(0.45, 0.20, 0.13))
	var wood := _material(Color(0.30, 0.21, 0.14))
	_box(root, Vector3(SIZE.x, 0.5, SIZE.z), Vector3(0, 0.25, 0), stone)  # Plinth.
	_box(root, Vector3(SIZE.x - 1.2, 2.6, SIZE.z - 1.6), Vector3(0, 1.8, -0.3), clay)  # Hall.
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(SIZE.z - 0.8, 1.4, SIZE.x - 0.4)
	roof.mesh = prism
	roof.position = Vector3(0, 3.8, -0.3)
	roof.rotation_degrees.y = 90.0
	roof.material_override = _material(Color(0.20, 0.12, 0.10))
	root.add_child(roof)
	_box(root, Vector3(1.8, 2.0, 0.2), Vector3(0, 1.5, SIZE.z * 0.5 - 1.0), _material(Color(0.08, 0.05, 0.05)))  # Door.
	# Stakes around the back and sides, leaning out.
	for k: int in 14:
		var t := float(k) / 13.0
		var p: Vector3
		if t < 0.3:
			p = Vector3(-SIZE.x * 0.5, 0.0, lerpf(SIZE.z * 0.5, -SIZE.z * 0.5, t / 0.3))
		elif t < 0.7:
			p = Vector3(lerpf(-SIZE.x * 0.5, SIZE.x * 0.5, (t - 0.3) / 0.4), 0.0, -SIZE.z * 0.5)
		else:
			p = Vector3(SIZE.x * 0.5, 0.0, lerpf(-SIZE.z * 0.5, SIZE.z * 0.5, (t - 0.7) / 0.3))
		var stake := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.12
		cone.height = 1.8
		cone.radial_segments = 5
		stake.mesh = cone
		stake.position = p + Vector3.UP * 0.9
		var out := Vector2(p.x, p.z).normalized()
		stake.rotation = Vector3(out.y * 0.35, 0.0, -out.x * 0.35)  # Leaning out.
		stake.material_override = wood
		root.add_child(stake)
	# A banner on a pole by the door.
	_box(root, Vector3(0.12, 5.0, 0.12), Vector3(SIZE.x * 0.5 - 0.6, 2.5, SIZE.z * 0.5 - 0.4), wood)
	var banner := StandardMaterial3D.new()
	banner.albedo_color = BANNER
	banner.emission_enabled = true
	banner.emission = BANNER
	banner.emission_energy_multiplier = 0.5
	_box(root, Vector3(0.06, 1.6, 1.0), Vector3(SIZE.x * 0.5 - 0.6, 4.0, SIZE.z * 0.5 + 0.15), banner)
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
	m.roughness = 0.9
	return m


## Knocked flat: the structure has thrown the rubble about.
func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down(Settlement.building_word(self)))
	queue_free()
