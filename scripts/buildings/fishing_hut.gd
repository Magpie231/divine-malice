class_name FishingHut
extends StaticBody3D
## The fishing hut (roadmap step 49): a reed hut up on short stilts by the
## water, with racks of fish drying in the sun, nets hung out and a dugout
## canoe pulled up beside it. Fishers drop their catch here rather than
## walking it home to the store, so a hut on a far shore is a short walk.
## Only fishers' catch goes in: farmers take their grain to the store.
## Ordering or dropping someone on it makes them a fisher working the shore
## round it. It must stand within FISHING_HUT_SHORE metres of the water's
## edge. Reed and drying racks burn.

const COLLISION_LAYER := 8
const SIZE := Vector3(5.0, 3.6, 4.0)
## Where the drying rack stands, beside the hut's +X end (roadmap 79).
const RACK_AT := Vector3(4.2, 0.0, 0.0)

## Dried fish on the rack: it doesn't spoil, and the village eats it when
## its store runs out (roadmap 79).
var dried := 0
var _rack: Node3D
var _eat_check := 0.0
## Its canoe (roadmap 79), once it has one, and how long until it has a
## new one after the last sank.
var canoe: FishingCanoe
var _canoe_wait := 0.0


func _ready() -> void:
	add_to_group("fishing_huts")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.6, SIZE.y, 3.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(-0.5, SIZE.y * 0.5, -0.3)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.fishing_hut)
	_rack = make_rack()
	_rack.position = RACK_AT
	add_child(_rack)
	show_rack()


## Half of a catch of [param amount] goes up on the rack to dry, as far as
## it has room. Returns how much.
func dry(amount: int) -> int:
	var n := mini(roundi(amount * Balance.DRYING_SHARE), Balance.DRYING_CAP - dried)
	if n <= 0:
		return 0
	dried += n
	show_rack()
	return n


## The rack shows as many quarters of fish as it is full.
func show_rack() -> void:
	if _rack == null:
		return
	var quarters := ceili(4.0 * dried / float(Balance.DRYING_CAP))
	for k: int in 4:
		var hung := _rack.find_child("fish_%d" % k, true, false) as Node3D
		if hung:
			hung.visible = k < quarters


func _physics_process(delta: float) -> void:
	_keep_canoe(delta)
	_eat_check -= delta
	if _eat_check > 0.0 or dried <= 0:
		return
	_eat_check = 2.0
	eat_if_bare()


## Keeps a canoe on the water by the hut, making another a while after
## one sinks.
func _keep_canoe(delta: float) -> void:
	if canoe != null and is_instance_valid(canoe) and canoe.state != Boat.State.SUNK:
		return
	if canoe != null:
		canoe = null
		_canoe_wait = Balance.CANOE_REBUILD
	_canoe_wait -= delta
	if _canoe_wait <= 0.0:
		make_canoe()


## Puts its canoe on the nearest open water. Null with no water near or
## nobody owning the hut.
func make_canoe() -> FishingCanoe:
	var village := Settlement.owner_of(self)
	if village == null or village.terrain == null or get_parent() == null:
		_canoe_wait = 5.0
		return null
	var water := village.terrain.sea_grid().nearest_water(global_position)
	if water == Vector3.INF or Vector2(water.x - global_position.x, water.z - global_position.z).length() > Balance.CANOE_CREW_REACH:
		_canoe_wait = 30.0
		return null
	canoe = FishingCanoe.new()
	canoe.setup(self, village.terrain)
	canoe.village = village
	get_parent().add_child(canoe)
	canoe.global_position = water
	return canoe


## With the store all but empty, the village takes fish down off the rack.
func eat_if_bare() -> int:
	var village := Settlement.owner_of(self)
	if village == null or dried <= 0 or int(village.stock.get("food", 0)) >= Balance.DRIED_EAT_BELOW:
		return 0
	var n := mini(Balance.DRIED_RELEASE, dried)
	dried -= n
	village.add_resource("food", n)
	village.say(Quips.eating_dried_fish(n))
	show_rack()
	return n


## The artist's rack (with `fish_0` to `fish_3`), or a placeholder: a frame
## of bark poles hung with four rows of split fish.
static func make_rack() -> Node3D:
	var custom := Assets.instance_or_null(Assets.DRYING_RACK)
	if custom:
		return custom
	var root := Node3D.new()
	var bark := _material(Color(0.28, 0.19, 0.12))
	var fish := _material(Color(0.66, 0.70, 0.74))
	fish.metallic = 0.3
	fish.roughness = 0.45
	for z: float in [-1.5, 1.5]:
		for x: float in [-0.35, 0.35]:
			_box(root, Vector3(0.08, 1.8, 0.08), Vector3(x, 0.9, z), bark)
	for k: int in 4:
		var x := -0.3 + (k % 2) * 0.6
		var y := 1.65 - (k / 2) * 0.55
		_box(root, Vector3(0.05, 0.05, 3.1), Vector3(x, y, 0.0), bark)
		var row := Node3D.new()
		row.name = "fish_%d" % k
		root.add_child(row)
		for j: int in 7:
			_box(row, Vector3(0.04, 0.38, 0.13), Vector3(x, y - 0.22, -1.25 + j * 0.42), fish)
	return root


func footprint_radius() -> float:
	return 2.6


## What it takes in: food, from fishers only (see [method takes_from]).
func accepts(resource: String) -> bool:
	return resource == "food"


## Whose loads it takes: fishers' catch, not the farmers' grain.
func takes_from(job: int) -> bool:
	return job == Jobs.Job.FISHER


## Where a fisher coming from [param from] drops the catch.
func deposit_point(from: Vector3) -> Vector3:
	var flat := Vector2(from.x - global_position.x, from.z - global_position.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(0.0, 1.0)
	return global_position + Vector3(dir.x, 0.0, dir.y) * (footprint_radius() + 0.8)


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.5


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.5


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Fishing hut"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("fishing hut"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a reed hut on stilts with a
## pointed roof (under `roof`), a drying rack hung with fish, a net on
## poles and a dugout canoe on the ground in front.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.FISHING_HUT)
	if custom:
		return custom
	var root := Node3D.new()
	var bark := _material(Color(0.28, 0.19, 0.12))
	var wood := _material(Color(0.40, 0.28, 0.17))
	var reed := _material(Color(0.62, 0.50, 0.29))
	var clay := _material(Color(0.55, 0.30, 0.18))
	var fish := _material(Color(0.62, 0.66, 0.70))
	fish.metallic = 0.3
	fish.roughness = 0.5
	var net := _material(Color(0.72, 0.66, 0.52))
	# Stilts and a platform.
	for corner: Vector2 in [Vector2(-1.9, -1.6), Vector2(0.9, -1.6), Vector2(-1.9, 1.0), Vector2(0.9, 1.0)]:
		_box(root, Vector3(0.16, 0.8, 0.16), Vector3(corner.x, 0.4, corner.y), bark)
	_box(root, Vector3(3.2, 0.14, 3.0), Vector3(-0.5, 0.85, -0.3), wood)
	# Walls of clay and reed.
	_box(root, Vector3(2.8, 1.5, 2.6), Vector3(-0.5, 1.67, -0.3), clay)
	_box(root, Vector3(0.7, 1.1, 0.05), Vector3(-0.5, 1.5, 1.01), _material(Color(0.08, 0.06, 0.05)))
	var roof := Node3D.new()
	roof.name = "roof"
	root.add_child(roof)
	var cone := MeshInstance3D.new()
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.05
	cone_mesh.bottom_radius = 2.3
	cone_mesh.height = 1.4
	cone_mesh.radial_segments = 10
	cone.mesh = cone_mesh
	cone.material_override = reed
	cone.position = Vector3(-0.5, 3.1, -0.3)
	roof.add_child(cone)
	# A drying rack of fish at the +X end.
	for z: float in [-1.4, 1.4]:
		_box(root, Vector3(0.08, 1.7, 0.08), Vector3(2.0, 0.85, z), bark)
	_box(root, Vector3(0.06, 0.06, 2.9), Vector3(2.0, 1.65, 0.0), wood)
	for k: int in 7:
		_box(root, Vector3(0.05, 0.42, 0.12), Vector3(2.0, 1.4, -1.2 + k * 0.4), fish)
	# A net hung between two poles at the back.
	for x: float in [-2.2, 0.8]:
		_box(root, Vector3(0.07, 2.0, 0.07), Vector3(x, 1.0, -2.1), bark)
	_box(root, Vector3(3.0, 1.2, 0.03), Vector3(-0.7, 1.25, -2.1), net)
	# A dugout canoe drawn up in front.
	var canoe := MeshInstance3D.new()
	var hull := CapsuleMesh.new()
	hull.radius = 0.32
	hull.height = 3.4
	canoe.mesh = hull
	canoe.material_override = bark
	canoe.rotation.z = PI * 0.5
	canoe.scale = Vector3(1.0, 1.0, 0.75)
	canoe.position = Vector3(0.6, 0.18, 1.7)
	root.add_child(canoe)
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
