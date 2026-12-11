class_name ArcheryRange
extends StaticBody3D
## The archery range: a row of straw butts at the back of a trodden yard,
## a reed shade with a rack of bows at one end. It trains archers: order a
## man to it, or drop him by it, and he takes up a bow (design, "War",
## Archers). Archers drill on a line in front of it, loosing at the butts.
## The butts are straw and the shade is reed, so it burns.

const COLLISION_LAYER := 8
const SIZE := Vector3(10.0, 2.6, 7.0)
const BUTTS := 3

var work_slots := WorkSlots.new(Balance.RANGE_ARCHERS)


func _ready() -> void:
	add_to_group("ranges")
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
	Structure.attach(self, Balance.TOUGHNESS.range)


func footprint_radius() -> float:
	return 4.0


func can_be_worked() -> bool:
	return true


## Only archers drill here: spearmen go to the barracks.
func takes(worker: Node) -> bool:
	var arms = worker.get("arms")
	return arms == null or arms == Jobs.Arms.BOW


## A place on the shooting line in front of the range.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var x := (rng.randi_range(0, 5) - 2.5) * 1.5
	return to_global(Vector3(x, 0.0, SIZE.z * 0.5 + 1.6))


## The middle of butt [param k], where practice arrows go.
func butt_point(k: int) -> Vector3:
	var x := (posmod(k, BUTTS) - (BUTTS - 1) * 0.5) * 2.8
	return to_global(Vector3(x, 1.1, -SIZE.z * 0.5 + 0.8))


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.45


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.5


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Archery range"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("archery range"))
	queue_free()


# --- Look ---------------------------------------------------------------

static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.ARCHERY_RANGE)
	if custom:
		return custom
	var root := Node3D.new()
	var earth := _material(Color(0.42, 0.22, 0.13))
	var straw := _material(Color(0.78, 0.66, 0.38))
	var wood := _material(Color(0.30, 0.21, 0.14))
	var reed := _material(Color(0.55, 0.45, 0.25))
	var red := _material(Color(0.95, 0.20, 0.30))
	var white := _material(Color(0.88, 0.85, 0.78))
	# Trodden earth.
	_box(root, Vector3(SIZE.x, 0.06, SIZE.z), Vector3(0.0, 0.03, 0.0), earth)
	# The butts: round straw bales on stands, each with a painted ring.
	for k: int in BUTTS:
		var x := (k - (BUTTS - 1) * 0.5) * 2.8
		var bale := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.75
		cyl.bottom_radius = 0.75
		cyl.height = 0.5
		bale.mesh = cyl
		bale.material_override = straw
		bale.rotation_degrees.x = 80.0
		bale.position = Vector3(x, 1.1, -SIZE.z * 0.5 + 0.6)
		root.add_child(bale)
		for r: Array in [[0.5, white], [0.28, red]]:
			var ring := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = r[0]
			disc.bottom_radius = r[0]
			disc.height = 0.02
			ring.mesh = disc
			ring.material_override = r[1]
			ring.rotation_degrees.x = 80.0
			ring.position = bale.position + Vector3(0.0, 0.05, 0.26 + (0.01 if r[0] < 0.4 else 0.0))
			root.add_child(ring)
		for side: float in [-0.5, 0.5]:
			_box(root, Vector3(0.1, 1.2, 0.1), Vector3(x + side, 0.6, -SIZE.z * 0.5 + 0.35), wood)
	# A reed shade over a rack of bows at the +X end.
	for corner: Vector2 in [Vector2(3.4, 1.4), Vector2(4.8, 1.4), Vector2(3.4, -1.4), Vector2(4.8, -1.4)]:
		_box(root, Vector3(0.14, 2.2, 0.14), Vector3(corner.x, 1.1, corner.y), wood)
	var roof := _box(root, Vector3(1.9, 0.18, 3.4), Vector3(4.1, 2.3, 0.0), reed)
	roof.name = "roof"
	_box(root, Vector3(0.1, 1.3, 2.4), Vector3(4.6, 0.85, 0.0), wood)  # The rack.
	for k: int in 4:
		var bow := MeshInstance3D.new()
		var arc := TorusMesh.new()
		arc.inner_radius = 0.55
		arc.outer_radius = 0.6
		bow.mesh = arc
		bow.material_override = wood
		bow.scale = Vector3(1.0, 1.0, 0.25)
		bow.rotation_degrees = Vector3(0.0, 90.0, 90.0)
		bow.position = Vector3(4.5, 1.0, -0.9 + k * 0.6)
		root.add_child(bow)
	# The shooting line scratched in front, and a quiver jar.
	_box(root, Vector3(SIZE.x - 1.0, 0.03, 0.12), Vector3(0.0, 0.07, SIZE.z * 0.5 - 0.3), white)
	var jar := MeshInstance3D.new()
	var jar_mesh := CylinderMesh.new()
	jar_mesh.top_radius = 0.16
	jar_mesh.bottom_radius = 0.22
	jar_mesh.height = 0.6
	jar.mesh = jar_mesh
	jar.material_override = _material(Color(0.17, 0.30, 0.55))
	jar.position = Vector3(3.6, 0.3, 1.0)
	root.add_child(jar)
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
