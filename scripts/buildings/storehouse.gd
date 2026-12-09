class_name Storehouse
extends StaticBody3D
## The settlement's store. Villagers carry goods to its door. The hand can
## also drop uprooted trees and boulders on or beside it, and they are
## broken up and added to the stock at once.

const COLLISION_LAYER := 8
const SIZE := Vector3(7.0, 4.0, 6.0)
const INTAKE_RADIUS := 8.0
const INTAKE_INTERVAL := 0.25

var settlement: Settlement

var _intake: Area3D
var _intake_timer := 0.0
## After a fire there is nothing left to burn for a while.
var _scorched := 0.0


func _ready() -> void:
	add_to_group("storehouses")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y * 0.5
	add_child(collision)
	var visual := Assets.instance_or_null(Assets.STOREHOUSE)
	add_child(visual if visual else _build_placeholder())
	_intake = Area3D.new()
	_intake.collision_layer = 0
	_intake.collision_mask = Grabbable.COLLISION_LAYER
	var sphere := SphereShape3D.new()
	sphere.radius = INTAKE_RADIUS
	var area_shape := CollisionShape3D.new()
	area_shape.shape = sphere
	area_shape.position.y = 2.0
	_intake.add_child(area_shape)
	add_child(_intake)


func footprint_radius() -> float:
	return 4.0


## Where a villager coming from [param from] should stand to drop off goods.
func deposit_point(from: Vector3) -> Vector3:
	var flat := Vector2(from.x - global_position.x, from.z - global_position.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(0.0, 1.0)
	return global_position + Vector3(dir.x, 0.0, dir.y) * (footprint_radius() + 0.8)


func _physics_process(delta: float) -> void:
	_scorched = maxf(0.0, _scorched - delta)
	_intake_timer -= delta
	if _intake_timer > 0.0 or settlement == null:
		return
	_intake_timer = INTAKE_INTERVAL
	for body in _intake.get_overlapping_bodies():
		var prop := body as Grabbable
		if prop == null or prop.is_held or prop.is_queued_for_deletion() or not prop.released_by_hand:
			continue
		if prop is TreeProp and not (prop as TreeProp).rooted:
			_absorb(prop, "wood", (prop as TreeProp).wood)
		elif prop is Boulder:
			_absorb(prop, "stone", (prop as Boulder).stone)


func _absorb(prop: Grabbable, kind: String, amount: int) -> void:
	settlement.add_resource(kind, amount)
	Events.say(Quips.delivery(kind, amount))
	prop.queue_free()


# --- Fire ---------------------------------------------------------------
# The storehouse doesn't burn down (the village could not survive it), but
# a fire costs it a share of the wood and food.

func flammability() -> float:
	return 0.0 if _scorched > 0.0 else 0.3


func burn_duration() -> float:
	return 20.0


func fire_extent() -> Vector3:
	return SIZE + Vector3(0.0, 2.0, 0.0)


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	_scorched = 120.0
	if settlement:
		for kind: String in ["wood", "food"]:
			var lost := floori(settlement.stock.get(kind, 0) * Balance.STOREHOUSE_FIRE_LOSS)
			settlement.take_resource(kind, lost)
	Events.say(Quips.burned_down("Storehouse"))


func _build_placeholder() -> Node3D:
	var root := Node3D.new()
	var walls := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(SIZE.x, 2.6, SIZE.z)
	walls.mesh = box
	walls.position.y = 1.3
	walls.material_override = _material(Color(0.55, 0.40, 0.25))
	root.add_child(walls)
	var roof := MeshInstance3D.new()
	# A prism's ridge runs along its Z axis; turn it so the ridge runs along
	# the building's long (X) side.
	var prism := PrismMesh.new()
	prism.size = Vector3(SIZE.z + 0.8, 1.8, SIZE.x + 0.8)
	roof.mesh = prism
	roof.position.y = 2.6 + 0.9
	roof.rotation_degrees.y = 90.0
	roof.material_override = _material(Color(0.42, 0.18, 0.16))
	root.add_child(roof)
	var door := MeshInstance3D.new()
	var door_box := BoxMesh.new()
	door_box.size = Vector3(1.6, 2.0, 0.2)
	door.mesh = door_box
	door.position = Vector3(0.0, 1.0, SIZE.z * 0.5 + 0.05)
	door.material_override = _material(Color(0.20, 0.13, 0.09))
	root.add_child(door)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var crate := MeshInstance3D.new()
		var crate_box := BoxMesh.new()
		crate_box.size = Vector3(0.9, 0.9, 0.9)
		crate.mesh = crate_box
		crate.position = Vector3(corner.x * (SIZE.x * 0.5 + 0.7), 0.45, corner.y * (SIZE.z * 0.5 - 0.8))
		crate.material_override = _material(Color(0.62, 0.48, 0.30))
		root.add_child(crate)
	return root


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
