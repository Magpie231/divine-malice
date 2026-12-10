class_name Well
extends StaticBody3D
## A stone-lined well under a little reed roof. Firefighters fill their
## buckets here, which is much quicker than running to the sea. It doesn't
## burn, but it can be knocked in.

const COLLISION_LAYER := 8
## The footprint (x, z) and the solid ring in the middle.
const SIZE := Vector2(3.0, 3.0)
const RING := Vector3(2.0, 1.0, 2.0)


func _ready() -> void:
	add_to_group("wells")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = RING
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = RING.y * 0.5
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.well).wall_color = Structure.STONE


## Where someone stands to draw water: just in front of the ring, on the
## side nearest [param from].
func draw_point(from: Vector3) -> Vector3:
	var flat := Vector2(from.x - global_position.x, from.z - global_position.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(0.0, 1.0)
	return global_position + Vector3(dir.x, 0.0, dir.y) * (RING.x * 0.5 + 0.8)


## Knocked in: the village will have to run for the sea again.
func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("well"))
	queue_free()


## The artist's model, or a placeholder: a ring of stone with dark water
## in it, two posts, a crossbar with a rope, a bucket, and a scrap of reed
## roof against the rain.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.WELL)
	if custom:
		return custom
	var root := Node3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 1.0
	ring.bottom_radius = 1.1
	ring.height = 0.9
	ring.radial_segments = 12
	VillageStyle._add(root, ring, Vector3(0.0, 0.45, 0.0), VillageStyle.material(VillageStyle.STONE))
	var water := CylinderMesh.new()
	water.top_radius = 0.78
	water.bottom_radius = 0.78
	water.height = 0.05
	water.radial_segments = 12
	VillageStyle._add(root, water, Vector3(0.0, 0.88, 0.0), VillageStyle.material(Color(0.05, 0.10, 0.12)))
	var post := BoxMesh.new()
	post.size = Vector3(0.14, 2.2, 0.14)
	for x: float in [-1.05, 1.05]:
		VillageStyle._add(root, post, Vector3(x, 1.1, 0.0), VillageStyle.material(VillageStyle.POLE))
	var bar := CylinderMesh.new()
	bar.top_radius = 0.07
	bar.bottom_radius = 0.07
	bar.height = 2.3
	bar.radial_segments = 6
	var crossbar := VillageStyle._add(root, bar, Vector3(0.0, 2.05, 0.0), VillageStyle.material(VillageStyle.POLE))
	crossbar.rotation.z = PI * 0.5
	var rope := BoxMesh.new()
	rope.size = Vector3(0.03, 0.9, 0.03)
	VillageStyle._add(root, rope, Vector3(0.0, 1.55, 0.0), VillageStyle.material(Color(0.6, 0.5, 0.32)))
	VillageStyle._add(root, bucket_mesh(), Vector3(0.0, 1.05, 0.0), VillageStyle.material(VillageStyle.POLE))
	var roof := BoxMesh.new()
	roof.size = Vector3(2.6, 0.12, 1.4)
	for side: float in [-1.0, 1.0]:
		var half := VillageStyle._add(root, roof, Vector3(0.0, 2.45, side * 0.5), VillageStyle.material(VillageStyle.REED))
		half.rotation.x = side * 0.5
	return root


## A small wooden bucket, shared with the firefighters' placeholder.
static func bucket_mesh() -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.24
	mesh.bottom_radius = 0.18
	mesh.height = 0.4
	mesh.radial_segments = 8
	return mesh
