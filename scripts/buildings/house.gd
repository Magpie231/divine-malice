class_name House
extends StaticBody3D
## A family home for a few villagers. A house with a couple in it and a
## free bed produces children (the settlement runs the timing).

const COLLISION_LAYER := 8
const SIZE := Vector3(6.0, 3.0, 5.0)

var capacity := Balance.HOUSE_CAPACITY
var residents: Array[Villager] = []
## Counts down to the next birth while the house can have one.
var birth_timer := Balance.BIRTH_INTERVAL


func _ready() -> void:
	add_to_group("houses")
	add_to_group("flammable")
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
	return 3.0


func has_room() -> bool:
	prune()
	return residents.size() < capacity


func adult_count() -> int:
	prune()
	var n := 0
	for villager in residents:
		if not villager.is_child:
			n += 1
	return n


func move_in(villager: Villager) -> void:
	if villager.home and is_instance_valid(villager.home):
		villager.home.residents.erase(villager)
	villager.home = self
	if not residents.has(villager):
		residents.append(villager)


## Forgets residents who have died or gone.
func prune() -> void:
	for k: int in range(residents.size() - 1, -1, -1):
		var v := residents[k]
		if not is_instance_valid(v) or not v.is_alive() or v.home != self:
			residents.remove_at(k)


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.45


func burn_duration() -> float:
	return 25.0


func fire_extent() -> Vector3:
	return SIZE + Vector3(0.0, 2.0, 0.0)


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


## Burns to the ground. The family will have to find somewhere else.
func burn_out() -> void:
	Events.say(Quips.burned_down("House"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	for villager in residents:
		if is_instance_valid(villager) and villager.home == self:
			villager.home = null
	residents.clear()
	queue_free()


## Just outside the front door.
func door_point() -> Vector3:
	return to_global(Vector3(0.0, 0.0, SIZE.z * 0.5 + 1.2))


## The house's look: the artist's model if there is one, otherwise a
## placeholder cottage. Construction sites use this too, for the building
## that rises as work goes on.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.HOUSE)
	if custom:
		return custom
	var root := Node3D.new()
	var walls := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(SIZE.x - 0.4, 2.4, SIZE.z - 0.4)
	walls.mesh = box
	walls.position.y = 1.2
	walls.material_override = _material(Color(0.80, 0.72, 0.58))
	root.add_child(walls)
	# Dark timber corner posts, so it reads as a cottage from far away.
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var post := MeshInstance3D.new()
		var post_box := BoxMesh.new()
		post_box.size = Vector3(0.35, 2.5, 0.35)
		post.mesh = post_box
		post.position = Vector3(corner.x * (SIZE.x * 0.5 - 0.25), 1.25, corner.y * (SIZE.z * 0.5 - 0.25))
		post.material_override = _material(Color(0.30, 0.20, 0.13))
		root.add_child(post)
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(SIZE.z + 0.6, 2.0, SIZE.x + 0.6)
	roof.mesh = prism
	roof.position.y = 2.4 + 1.0
	roof.rotation_degrees.y = 90.0
	roof.material_override = _material(Color(0.62, 0.50, 0.26))  # Thatch.
	root.add_child(roof)
	var door := MeshInstance3D.new()
	var door_box := BoxMesh.new()
	door_box.size = Vector3(1.1, 1.8, 0.2)
	door.mesh = door_box
	door.position = Vector3(0.0, 0.9, SIZE.z * 0.5 - 0.15)
	door.material_override = _material(Color(0.24, 0.15, 0.10))
	root.add_child(door)
	var chimney := MeshInstance3D.new()
	var chimney_box := BoxMesh.new()
	chimney_box.size = Vector3(0.7, 1.6, 0.7)
	chimney.mesh = chimney_box
	chimney.position = Vector3(SIZE.x * 0.25, 3.9, -0.6)
	chimney.material_override = _material(Color(0.50, 0.48, 0.45))
	root.add_child(chimney)
	return root


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
