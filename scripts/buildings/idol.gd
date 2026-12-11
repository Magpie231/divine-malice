class_name Idol
extends StaticBody3D
## A small idol of the god: a squat basalt stone with a carved face and a
## red eye, in a ring of crooked stakes. It does nothing for anyone but the
## rot: the ground around it seeps corruption of its own, and corruption
## creeps faster and further near it, even past the god's influence. Built
## at the edge of things, it pushes the rot outward. It doesn't burn, but
## it can be knocked over.

const COLLISION_LAYER := 8
## The footprint (x, z) and the solid stone in the middle.
const SIZE := Vector2(3.0, 3.0)
const STONE := Vector3(1.3, 2.2, 1.3)
const GLOW := Color(0.95, 0.20, 0.30)  # Bible: the god's red.


func _ready() -> void:
	add_to_group("idols")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = STONE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = STONE.y * 0.5
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.idol).wall_color = Structure.STONE


## Knocked over: the rot around it slows, and stays.
func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("idol"))
	queue_free()


## The corruption circle it seeps into and speeds, as (x, z, radius).
func reach_circle() -> Vector3:
	return Vector3(global_position.x, global_position.z, Balance.IDOL_REACH)


## The artist's model, or a placeholder: a squat, slightly leaning basalt
## stone with a carved brow and a glowing red eye, on a low plinth, in a
## ring of crooked stakes.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.IDOL)
	if custom:
		return custom
	var root := Node3D.new()
	var basalt := VillageStyle.material(Color(0.12, 0.10, 0.12))
	var plinth := CylinderMesh.new()
	plinth.top_radius = 0.95
	plinth.bottom_radius = 1.1
	plinth.height = 0.3
	plinth.radial_segments = 7
	VillageStyle._add(root, plinth, Vector3(0.0, 0.15, 0.0), VillageStyle.material(VillageStyle.STONE))
	var body := CylinderMesh.new()
	body.top_radius = 0.42
	body.bottom_radius = 0.62
	body.height = 1.6
	body.radial_segments = 6
	var stone := VillageStyle._add(root, body, Vector3(0.0, 1.1, 0.0), basalt)
	stone.rotation_degrees = Vector3(4.0, 15.0, -3.0)
	var head := SphereMesh.new()
	head.radius = 0.5
	head.height = 0.8
	head.radial_segments = 7
	head.rings = 4
	VillageStyle._add(root, head, Vector3(0.05, 2.0, 0.0), basalt, Vector3(1.0, 0.85, 0.9))
	var brow := BoxMesh.new()
	brow.size = Vector3(0.8, 0.12, 0.25)
	VillageStyle._add(root, brow, Vector3(0.05, 2.12, 0.36), basalt)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = GLOW
	glow.emission_enabled = true
	glow.emission = GLOW
	glow.emission_energy_multiplier = 2.5
	var eye := SphereMesh.new()
	eye.radius = 0.11
	eye.height = 0.16
	VillageStyle._add(root, eye, Vector3(0.05, 1.98, 0.44), glow)
	var pole := VillageStyle.material(Color(0.20, 0.13, 0.12))
	for k: int in 7:
		var a := TAU * k / 7.0 + 0.3
		var stake := CylinderMesh.new()
		stake.top_radius = 0.02
		stake.bottom_radius = 0.05
		stake.height = 0.9 + 0.35 * fmod(k * 0.618, 1.0)
		stake.radial_segments = 4
		var s := VillageStyle._add(root, stake, Vector3(cos(a) * 1.3, stake.height * 0.5, sin(a) * 1.3), pole)
		s.rotation_degrees = Vector3(sin(a * 3.0) * 12.0, 0.0, cos(a * 2.0) * 12.0)
	return root
