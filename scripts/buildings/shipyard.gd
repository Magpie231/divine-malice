class_name Shipyard
extends StaticBody3D
## The shipyard (roadmap 55; designed by Claude): a slipway of logs running
## down into the water, a hull half built on it, a reed shed and piles of
## timber. While its village has the wood it builds a boat every
## BOAT_BUILD_TIME seconds, up to SHIPYARD_BOATS, and moors them at its
## dock. Boats carry anyone whose way lies across the water (see Fleet).
## It must stand within SHIPYARD_SHORE metres of the water's edge. Reed and
## timber burn.

const COLLISION_LAYER := 8
const SIZE := Vector3(8.0, 3.4, 6.0)

## Seconds until the next boat is finished.
var building_boat := Balance.BOAT_BUILD_TIME
var _dock := Vector3.INF


func _ready() -> void:
	add_to_group("shipyards")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.6, SIZE.y, 3.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(-2.0, SIZE.y * 0.5, -1.2)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.shipyard)


func _physics_process(delta: float) -> void:
	step(delta)


func footprint_radius() -> float:
	return 3.6


## The village it belongs to: whoever owns it now (an absorbed village's
## yard works for its new owner), or the village it was built in.
func village() -> Settlement:
	var owner_village := Settlement.owner_of(self)
	return owner_village if owner_village else get_parent() as Settlement


## Builds boats while the village can pay for them.
func step(dt: float) -> void:
	var v := village()
	if v == null or Fleet.current == null:
		return
	if Fleet.current.boats_of(self).size() >= Balance.SHIPYARD_BOATS:
		building_boat = Balance.BOAT_BUILD_TIME
		return
	if v.stock.get("wood", 0) < Balance.BOAT_WOOD:
		return
	building_boat -= dt
	if building_boat > 0.0:
		return
	if dock_point() == Vector3.INF:
		return
	building_boat = Balance.BOAT_BUILD_TIME
	v.take_resource("wood", Balance.BOAT_WOOD)
	var first := Fleet.current.boats_of_village(v).is_empty()
	Fleet.current.launch(self)
	Sound.play(&"splash", dock_point())
	if first:
		v.say(Quips.boat_launched(v.good))


## The open water by the shipyard where its boats moor, or INF if the
## water has gone (the land rose).
func dock_point() -> Vector3:
	var terrain := village().terrain if village() else null
	if terrain == null:
		return _dock
	var sea := terrain.sea_grid()
	if _dock == Vector3.INF or not sea.is_sailable(sea.cell_of(_dock)):
		_dock = sea.nearest_water(global_position)
	return _dock


## Where people wait on the shore to board, near the shipyard.
func shore_point() -> Vector3:
	var terrain := village().terrain if village() else null
	if terrain == null:
		return global_position
	var mass := terrain.landmass_at(global_position.x, global_position.z)
	var p := terrain.shore_of(mass, dock_point() if dock_point() != Vector3.INF else global_position)
	return p if p != Vector3.INF else global_position


## A village landed on an island with no way back (a good god arriving
## offshore): a shipyard on the shore nearest [param near], finished, and a
## boat at its dock. Returns the shipyard, or null if there is no shore.
static func found_for(v: Settlement, near: Vector3) -> Shipyard:
	var terrain := v.terrain
	var mass := terrain.landmass_at(near.x, near.z)
	var shore := terrain.shore_of(mass, near)
	if shore == Vector3.INF:
		return null
	# Step inland from the water's edge until there's room to build.
	var inland := Vector3(near.x - shore.x, 0.0, near.z - shore.z).normalized()
	# The slipway (+Z) runs down to the water.
	var quarter := posmod(roundi(atan2(-inland.x, -inland.z) / (PI * 0.5)), 4)
	for k: int in 8:
		var at := shore + inland * (4.0 + k * 1.5)
		at.y = terrain.height_at(at.x, at.z)
		if v.can_place(BuildingDefs.Kind.SHIPYARD, at, quarter, true) == "":
			var yard := v.build_now(BuildingDefs.Kind.SHIPYARD, at, quarter) as Shipyard
			if yard and Fleet.current:
				Fleet.current.launch(yard)
			return yard
	return null


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.5


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.6


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Shipyard"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("shipyard"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a reed shed at the back (its roof
## under `roof`), a slipway of logs running out on +Z with a half-built
## hull on it, and stacked timber.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.SHIPYARD)
	if custom:
		return custom
	var root := Node3D.new()
	var bark := VillageStyle.material(Color(0.28, 0.19, 0.12))
	var wood := VillageStyle.material(Color(0.45, 0.31, 0.18))
	var reed := VillageStyle.material(Color(0.62, 0.50, 0.29))
	var fresh := VillageStyle.material(Color(0.66, 0.50, 0.32))
	# The shed: four posts and a sloping reed roof.
	for corner: Vector2 in [Vector2(-3.7, -2.7), Vector2(-0.3, -2.7), Vector2(-3.7, 0.3), Vector2(-0.3, 0.3)]:
		VillageStyle._add(root, _box_mesh(Vector3(0.18, 2.6, 0.18)), Vector3(corner.x, 1.3, corner.y), bark)
	var roof := Node3D.new()
	roof.name = "roof"
	root.add_child(roof)
	var slab := VillageStyle._add(roof, _box_mesh(Vector3(4.2, 0.18, 3.8)), Vector3(-2.0, 2.75, -1.2), reed)
	slab.rotation.x = -0.18
	# Timber stacked under the shed.
	for k: int in 4:
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.16
		log_mesh.bottom_radius = 0.16
		log_mesh.height = 3.0
		var timber := VillageStyle._add(root, log_mesh, Vector3(-2.0, 0.18 + (k / 2) * 0.3, -2.0 + (k % 2) * 0.34), wood)
		timber.rotation.z = PI * 0.5
	# The slipway: two rails of logs running down to the water on +Z.
	for x: float in [1.4, 3.0]:
		var rail := CylinderMesh.new()
		rail.top_radius = 0.14
		rail.bottom_radius = 0.14
		rail.height = 6.4
		var r := VillageStyle._add(root, rail, Vector3(x, 0.12, 0.6), bark)
		r.rotation.x = PI * 0.5
	# A hull half built on the slipway: a keel and a few ribs.
	var keel := VillageStyle._add(root, _box_mesh(Vector3(0.22, 0.22, 4.6)), Vector3(2.2, 0.4, 0.6), fresh)
	keel.name = "Keel"
	for k: int in 5:
		var z := -1.2 + k * 0.9
		for side: float in [-1.0, 1.0]:
			var rib := VillageStyle._add(root, _box_mesh(Vector3(0.1, 0.9, 0.1)), Vector3(2.2 + side * 0.45, 0.8, z), fresh)
			rib.rotation.z = side * -0.45
	return root


static func _box_mesh(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box
