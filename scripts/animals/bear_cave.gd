class_name BearCave
extends StaticBody3D
## A cave in the hills where a bear lives (roadmap 51): a heap of rock with
## a dark mouth facing downhill, old bones scattered in front. The bear
## sleeps at the mouth; when it dies, the cave stands empty for a while
## until another bear moves in (Wildlife). See the design's "Wildlife".

## Bible: cave rock, the dark of the mouth, old bones.
const ROCK := Color(0.36, 0.33, 0.31)
const MOUTH := Color(0.03, 0.025, 0.03)
const BONE := Color(0.82, 0.78, 0.68)
## How far in front of the origin the bear sleeps.
const MOUTH_REACH := 2.6

## Its bear, while it has one.
var bear: Bear
## Seconds it has stood empty.
var vacant_for := 0.0


func _ready() -> void:
	add_to_group("bear_caves")
	collision_layer = 1
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(6.0, 3.6, 4.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.8, -1.0)
	add_child(collision)
	add_child(make_visual())


## Where its bear sleeps: just outside the mouth, on the ground.
func mouth_point() -> Vector3:
	return global_position + global_transform.basis.z.normalized() * MOUTH_REACH


## Whether it has a living bear.
func has_bear() -> bool:
	return bear != null and is_instance_valid(bear) and bear.is_alive() and not bear.is_queued_for_deletion()


func describe() -> String:
	return "A bear's cave" if has_bear() else "An empty cave. For now."


## The artist's model, or a placeholder: a mound of grey rock with a
## black mouth on its +Z side and bones in front. The model faces +Z
## (its mouth), unlike the buildings.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.BEAR_CAVE)
	if custom:
		return custom
	var root := Node3D.new()
	root.name = "Cave"
	var rock := VillageStyle.material(ROCK)
	var dark := VillageStyle.material(MOUTH)
	var bone := VillageStyle.material(BONE)
	var lumps := [
		[Vector3(0.0, 1.2, -1.2), Vector3(3.4, 2.6, 2.8)],
		[Vector3(-2.0, 0.9, -0.4), Vector3(1.9, 1.9, 2.0)],
		[Vector3(2.1, 0.8, -0.5), Vector3(1.8, 1.7, 2.1)],
		[Vector3(-0.9, 2.3, -1.6), Vector3(1.7, 1.4, 1.6)],
		[Vector3(1.0, 2.1, -2.2), Vector3(1.6, 1.3, 1.5)],
		[Vector3(0.2, 0.6, -2.9), Vector3(2.6, 1.4, 1.4)],
	]
	for lump: Array in lumps:
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 9
		mesh.rings = 5
		var m := VillageStyle._add(root, mesh, lump[0], rock, lump[1])
		m.rotation.y = lump[0].x * 0.7
	# The mouth: a black arch set into the front of the mound.
	var arch := CylinderMesh.new()
	arch.top_radius = 1.25
	arch.bottom_radius = 1.25
	arch.height = 0.6
	arch.radial_segments = 14
	var mouth := VillageStyle._add(root, arch, Vector3(0.0, 0.25, 1.35), dark, Vector3(1.0, 1.0, 1.25))
	mouth.rotation.x = PI * 0.5
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(2.4, 0.06, 1.6)
	VillageStyle._add(root, floor_mesh, Vector3(0.0, 0.03, 0.9), dark)
	# Old bones: a few pale sticks and a skull.
	var stick := BoxMesh.new()
	stick.size = Vector3(0.08, 0.08, 0.6)
	for k: int in 5:
		var b := VillageStyle._add(root, stick, Vector3(-1.2 + k * 0.55, 0.05, 2.0 + (k % 2) * 0.6), bone)
		b.rotation.y = k * 1.3
	var skull := SphereMesh.new()
	skull.radius = 0.16
	skull.height = 0.26
	VillageStyle._add(root, skull, Vector3(1.4, 0.12, 2.4), bone)
	return root
