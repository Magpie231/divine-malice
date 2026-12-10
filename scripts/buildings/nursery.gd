class_name Nursery
extends House
## Where the village keeps its children, so the families can get on with
## making more. Houses within reach of a nursery breed twice as fast, and
## their newborns sleep here in cots rather than taking a family bed. Each
## child comes out of the front door (+Z) and runs off into the yard, where
## the nursery's children play until they are grown and move out to a house.
## Adults never live here. It burns like a house.

const BUILDING_SIZE := Vector3(7.0, 3.0, 5.0)


func _init() -> void:
	capacity = Balance.NURSERY_COTS


func _ready() -> void:
	add_to_group("nurseries")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = BUILDING_SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = BUILDING_SIZE.y * 0.5
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.nursery)


func footprint_radius() -> float:
	return 3.5


## Whether a child could have a cot here now.
func has_cot() -> bool:
	return has_room()


## Just outside the front door.
func door_point() -> Vector3:
	return to_global(Vector3(0.0, 0.0, BUILDING_SIZE.z * 0.5 + 1.2))


## Somewhere in the yard in front of the door, for a child to run to.
func yard_point(rng: RandomNumberGenerator) -> Vector3:
	var x := rng.randf_range(-BUILDING_SIZE.x * 0.6, BUILDING_SIZE.x * 0.6)
	var z := BUILDING_SIZE.z * 0.5 + rng.randf_range(3.0, 8.0)
	return to_global(Vector3(x, 0.0, z))


func fire_extent() -> Vector3:
	return BUILDING_SIZE + Vector3(0.0, 2.0, 0.0)


## Burns to the ground. The children are now everyone's problem.
func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Nursery"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(BUILDING_SIZE.x + 2.0, BUILDING_SIZE.z + 2.0))
	for villager in residents:
		if is_instance_valid(villager) and villager.home == self:
			villager.home = null
	residents.clear()
	queue_free()


## The artist's model, or a placeholder: a long, low clay house under a
## reed roof, with a ring of short posts fencing the yard in front and a
## few jars about the place.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.NURSERY)
	if custom:
		return custom
	var root := VillageStyle.clay_building(Vector2(BUILDING_SIZE.x, BUILDING_SIZE.z), 1.6, 0.9)
	var post_mat := VillageStyle.material(VillageStyle.POLE)
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.06
	post_mesh.bottom_radius = 0.08
	post_mesh.height = 0.8
	post_mesh.radial_segments = 5
	# The yard's fence: three sides of posts, open at the door.
	var front := BUILDING_SIZE.z * 0.5
	var depth := 8.5
	var half := BUILDING_SIZE.x * 0.5 + 1.0
	var points: Array[Vector3] = []
	for k: int in 7:
		var t := float(k) / 6.0
		points.append(Vector3(-half, 0.0, front + 0.6 + t * depth))
		points.append(Vector3(half, 0.0, front + 0.6 + t * depth))
	for k: int in range(1, 6):
		points.append(Vector3(lerpf(-half, half, float(k) / 6.0), 0.0, front + 0.6 + depth))
	for p in points:
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = post_mat
		post.position = p + Vector3(0.0, 0.4, 0.0)
		root.add_child(post)
	VillageStyle.jar(root, Vector3(BUILDING_SIZE.x * 0.4, 0.0, front + 0.3), 0.6)
	VillageStyle.jar(root, Vector3(-BUILDING_SIZE.x * 0.4, 0.0, front + 0.3), 0.5)
	return root
