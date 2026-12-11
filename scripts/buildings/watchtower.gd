class_name Watchtower
extends StaticBody3D
## The watchtower (roadmap step 47): four tall bark posts lashed together,
## a platform with a rail 6 m up under a pointed reed roof, a ladder and a
## pennant. One archer is posted on it: order or drop a man by it and he
## climbs up with a bow (design, "War", Watchtowers). From up there he
## shoots further than on the ground, and he sees raiders coming before
## they reach the village: the village's soldiers turn out to meet them. It
## stretches the village's influence a little. Bark and reed burn.

const COLLISION_LAYER := 8
const SIZE := Vector3(4.0, 9.0, 4.0)
## The platform the watchman stands on, from the origin.
const PLATFORM := Vector3(0.0, 6.0, 0.0)

var work_slots := WorkSlots.new(1)
## Seconds since this tower last raised the alarm.
var _since_alarm := INF


func _ready() -> void:
	add_to_group("watchtowers")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.6, SIZE.y, 2.6)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y * 0.5
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.watchtower)


func _physics_process(delta: float) -> void:
	_since_alarm += delta


func footprint_radius() -> float:
	return 2.0


func can_be_worked() -> bool:
	return true


## Only an archer keeps watch (a man sent here is handed a bow at the foot).
func takes(worker: Node) -> bool:
	var arms = worker.get("arms")
	return arms == null or arms == Jobs.Arms.BOW


## The foot of the ladder, where the watchman arrives.
func work_position(_from: Vector3, _rng: RandomNumberGenerator) -> Vector3:
	return to_global(Vector3(0.0, 0.0, 2.2))


## Where the watchman stands, up on the platform.
func platform_point() -> Vector3:
	return to_global(PLATFORM)


## The archer posted up there and keeping watch, if any.
func watchman() -> Villager:
	for node in work_slots.holders:
		var v := node as Villager
		if v and is_instance_valid(v) and v.is_on_watch():
			return v
	return null


## Whether a watchman up here can see [param point].
func sees(point: Vector3) -> bool:
	if watchman() == null:
		return false
	return Vector2(point.x - global_position.x, point.z - global_position.z).length() <= Balance.WATCHTOWER_SIGHT


## The watchman cries out: once every WATCHTOWER_ALARM_GAP seconds at most.
## Returns whether he did.
func sound_alarm() -> bool:
	if _since_alarm < Balance.WATCHTOWER_ALARM_GAP:
		return false
	_since_alarm = 0.0
	var village := Settlement.owner_of(self)
	Sound.play(&"war_drum")
	if village:
		Settlement.tell(village, Quips.watch_alarm())
	return true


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
	Settlement.tell_about(self, Quips.burned_down("Watchtower"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("watchtower"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: four leaning bark posts with
## cross-braces, a platform and rail 6 m up, a pointed reed roof (a node
## named `roof`), a ladder and a pennant in the god's red.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.WATCHTOWER)
	if custom:
		return custom
	var root := Node3D.new()
	var bark := _material(Color(0.28, 0.19, 0.12))
	var wood := _material(Color(0.42, 0.30, 0.18))
	var reed := _material(Color(0.60, 0.48, 0.27))
	var stone := _material(Color(0.20, 0.19, 0.20))
	var red := _material(Color(0.95, 0.20, 0.30))
	red.emission_enabled = true
	red.emission = Color(0.6, 0.08, 0.12)
	_box(root, Vector3(3.0, 0.3, 3.0), Vector3(0, 0.15, 0), stone)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var post := _box(root, Vector3(0.22, 7.6, 0.22), Vector3(corner.x * 1.05, 3.8, corner.y * 1.05), bark)
		post.rotation = Vector3(corner.y * 0.05, 0.0, -corner.x * 0.05)  # Leaning in.
	for y: float in [2.2, 4.3]:
		for side: float in [-1.0, 1.0]:
			var brace := _box(root, Vector3(2.4, 0.1, 0.1), Vector3(0, y, side * 1.1), wood)
			brace.rotation.z = 0.6 * side
			var brace2 := _box(root, Vector3(0.1, 0.1, 2.4), Vector3(side * 1.1, y, 0), wood)
			brace2.rotation.x = 0.6 * side
	_box(root, Vector3(2.8, 0.16, 2.8), PLATFORM + Vector3(0, -0.08, 0), wood)
	for side: float in [-1.0, 1.0]:
		_box(root, Vector3(2.8, 0.08, 0.08), PLATFORM + Vector3(0, 0.95, side * 1.38), wood)
		_box(root, Vector3(0.08, 0.08, 2.8), PLATFORM + Vector3(side * 1.38, 0.95, 0), wood)
	var roof := Node3D.new()
	roof.name = "roof"
	root.add_child(roof)
	var cone := MeshInstance3D.new()
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.05
	cone_mesh.bottom_radius = 2.1
	cone_mesh.height = 1.6
	cone_mesh.radial_segments = 4
	cone.mesh = cone_mesh
	cone.material_override = reed
	cone.position = PLATFORM + Vector3(0, 2.35, 0)
	cone.rotation.y = PI / 4.0
	roof.add_child(cone)
	# The ladder up the front (+Z).
	for side: float in [-0.25, 0.25]:
		var rail := _box(root, Vector3(0.07, 6.4, 0.07), Vector3(side, 3.1, 1.75), wood)
		rail.rotation.x = -0.12
	for rung: int in 12:
		var y := 0.4 + rung * 0.5
		_box(root, Vector3(0.55, 0.05, 0.06), Vector3(0, y, 1.9 - y * 0.12), wood)
	# A pennant on a pole above the roof.
	_box(root, Vector3(0.05, 1.4, 0.05), PLATFORM + Vector3(0, 3.6, 0), wood)
	_box(root, Vector3(0.7, 0.35, 0.02), PLATFORM + Vector3(0.37, 4.05, 0), red)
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
