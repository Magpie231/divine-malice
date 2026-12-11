class_name Storehouse
extends StaticBody3D
## The settlement's store. Villagers carry goods to its door. The hand can
## also drop uprooted trees and boulders on or beside it, and they are
## broken up and added to the stock at once.

const COLLISION_LAYER := 8
const SIZE := Vector3(7.0, 4.0, 6.0)
const INTAKE_RADIUS := 8.0
const INTAKE_INTERVAL := 0.25
const DOOR_WOOD := "Oiled dark palm"
const DOOR_COLOR := Color(0.42, 0.27, 0.16)
static var _door_material: BaseMaterial3D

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
	if visual:
		_lighten_door(visual)
	add_child(visual if visual else _build_placeholder())
	# It is wrecked, never flattened, and fire takes the goods, not the walls.
	Structure.attach(self, Balance.TOUGHNESS.storehouse, false).max_burn = 0.45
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


## The artist's door is a flat leaf of oiled dark palm that read as a black
## rectangle in the doorway, at night most of all (WI-07 note). Weathered,
## sun-bleached palm keeps it a door.
func _lighten_door(visual: Node) -> void:
	for node in visual.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for surface: int in mi.mesh.get_surface_count():
			var material := mi.mesh.surface_get_material(surface) as BaseMaterial3D
			if material and material.resource_name == DOOR_WOOD:
				if _door_material == null:
					_door_material = material.duplicate() as BaseMaterial3D
					_door_material.albedo_color = DOOR_COLOR
				mi.set_surface_override_material(surface, _door_material)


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
			if (prop as TreeProp).wood <= 0:
				continue  # A sapling or a burnt stick: not worth storing.
			_absorb(prop, "wood", (prop as TreeProp).wood)
		elif prop is Boulder:
			_absorb(prop, "stone", (prop as Boulder).stone)


func _absorb(prop: Grabbable, kind: String, amount: int) -> void:
	settlement.add_resource(kind, amount)
	Settlement.tell_about(self, Quips.delivery(kind, amount))
	prop.queue_free()


# --- Fire ---------------------------------------------------------------
# The storehouse doesn't burn down (the village could not survive it), but
# a fire costs it a share of the wood and food.

func flammability() -> float:
	return 0.0 if _scorched > 0.0 else 0.3


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.5


func fire_extent() -> Vector3:
	return SIZE + Vector3(0.0, 2.0, 0.0)


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	_scorched = 120.0
	if settlement:
		# The goods are pooled across the village's stores: this one held
		# its share.
		var share := 1.0 / maxf(settlement.stores.size(), 1.0)
		for kind: String in ["wood", "food"]:
			var lost := floori(settlement.stock.get(kind, 0) * Balance.STOREHOUSE_FIRE_LOSS * share)
			settlement.take_resource(kind, lost)
	Settlement.tell_about(self, Quips.burned_down("Storehouse"))


## The village granary: a broad clay store under two scooped reed roofs,
## with jars and baskets of stock outside.
func _build_placeholder() -> Node3D:
	var root := Node3D.new()
	var halves := [Vector3(-SIZE.x * 0.22, 0.0, -0.3), Vector3(SIZE.x * 0.22, 0.0, 0.3)]
	for k: int in halves.size():
		var part := VillageStyle.clay_building(Vector2(SIZE.x * 0.62, SIZE.z * 0.95), 2.2, 1.2 + k * 0.4)
		part.position = halves[k]
		root.add_child(part)
	for spot: Vector3 in [Vector3(-2.6, 0, 3.6), Vector3(-1.9, 0, 3.9), Vector3(2.7, 0, 3.7)]:
		VillageStyle.jar(root, spot, 0.9)
	var basket := CylinderMesh.new()
	basket.top_radius = 0.5
	basket.bottom_radius = 0.38
	basket.height = 0.9
	basket.radial_segments = 8
	for spot: Vector3 in [Vector3(1.8, 0.45, 3.9), Vector3(3.7, 0.45, 2.2)]:
		var b := MeshInstance3D.new()
		b.mesh = basket
		b.position = spot
		b.material_override = VillageStyle.material(VillageStyle.POLE)
		root.add_child(b)
	return root
