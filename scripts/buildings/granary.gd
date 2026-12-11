class_name Granary
extends StaticBody3D
## The granary (Magpie's call): two round clay bins raised on stone legs
## out of reach of rats and damp, under pointed reed roofs, with a ladder
## to the hatch. Grain kept dry and threshed properly means more of each
## harvest reaches the pot: every field of the village within
## Balance.GRANARY_REACH of a granary yields Balance.GRANARY_YIELD times as
## much (more granaries don't add up). Nobody works it. The roofs are reed
## and the bins are full of grain, so it burns.

const COLLISION_LAYER := 8
const SIZE := Vector3(6.0, 5.2, 6.0)
## Where the two bins stand, from the centre.
const BINS := [Vector3(-1.4, 0.0, -0.3), Vector3(1.4, 0.0, 0.4)]


func _ready() -> void:
	add_to_group("granaries")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x - 0.6, SIZE.y, SIZE.z - 0.6)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y * 0.5
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.granary)


func footprint_radius() -> float:
	return 3.0


## Whether [param field] is within reach of a finished granary of its own
## village.
static func serves(field: Node3D) -> bool:
	if field == null or not field.is_inside_tree():
		return false
	var village := Settlement.owner_of(field)
	for node in field.get_tree().get_nodes_in_group("granaries"):
		var granary := node as Granary
		if granary == null or granary.is_queued_for_deletion() or Settlement.owner_of(granary) != village:
			continue
		var d := Vector2(granary.global_position.x - field.global_position.x, granary.global_position.z - field.global_position.z).length()
		if d <= Balance.GRANARY_REACH:
			return true
	return false


## What a granary does to a harvest from [param field]: Balance.GRANARY_YIELD
## within reach of one, otherwise 1.
static func yield_for(field: Node3D) -> float:
	return Balance.GRANARY_YIELD if serves(field) else 1.0


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.6


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.6


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Granary"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("granary"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a basalt platform on stubby stone
## legs, two fat clay bins with pointed reed roofs (under a node named
## `roof`, so they can fall in), a hatch and a ladder, and a spill of grain.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.GRANARY)
	if custom:
		return custom
	var root := Node3D.new()
	var stone := _material(Color(0.20, 0.19, 0.20))
	var clay := _material(Color(0.62, 0.30, 0.17))
	var band := _material(Color(0.86, 0.80, 0.66))
	var reed := _material(Color(0.62, 0.50, 0.28))
	var wood := _material(Color(0.30, 0.20, 0.12))
	var grain := _material(Color(0.86, 0.70, 0.34))
	var roofs := Node3D.new()
	roofs.name = "roof"
	root.add_child(roofs)
	for k: int in BINS.size():
		var at: Vector3 = BINS[k]
		var r := 1.25 if k == 0 else 1.1
		# Four squat stone legs keep the bin off the ground.
		for leg: int in 4:
			var a := leg * TAU / 4.0 + PI / 4.0
			_box(root, Vector3(0.35, 0.8, 0.35), at + Vector3(cos(a) * r * 0.6, 0.4, sin(a) * r * 0.6), stone)
		_box(root, Vector3(r * 2.0, 0.18, r * 2.0), at + Vector3(0, 0.88, 0), stone)
		var bin := _cylinder(root, r * 0.9, r, 2.0, at + Vector3(0, 1.97, 0), clay)
		bin.name = "bin_%d" % k
		_cylinder(root, r + 0.02, r + 0.02, 0.14, at + Vector3(0, 1.55, 0), band)  # A whitewashed band.
		_cylinder(root, r * 0.92, r * 0.92, 0.14, at + Vector3(0, 2.55, 0), band)
		var cone := MeshInstance3D.new()
		var cone_mesh := CylinderMesh.new()
		cone_mesh.top_radius = 0.05
		cone_mesh.bottom_radius = r * 1.25
		cone_mesh.height = 1.9 if k == 0 else 1.6
		cone_mesh.radial_segments = 10
		cone.mesh = cone_mesh
		cone.material_override = reed
		cone.position = at + Vector3(0, 2.97 + cone_mesh.height * 0.5, 0)
		roofs.add_child(cone)
		# The hatch, high on the bin's front.
		_box(root, Vector3(0.6, 0.55, 0.08), at + Vector3(0, 2.25, r * 0.92), wood)
	# A ladder up to the first bin's hatch, and grain spilled at its foot.
	var first: Vector3 = BINS[0]
	for side: float in [-0.25, 0.25]:
		var rail := _box(root, Vector3(0.07, 2.6, 0.07), first + Vector3(side, 1.2, 1.75), wood)
		rail.rotation.x = -0.32
	for rung: int in 5:
		var y := 0.35 + rung * 0.45
		_box(root, Vector3(0.55, 0.05, 0.06), first + Vector3(0, y, 2.15 - y * 0.33), wood)
	var spill := _cylinder(root, 0.55, 0.75, 0.12, first + Vector3(0.6, 0.06, 2.1), grain)
	spill.scale.z = 0.7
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


static func _cylinder(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 12
	mesh.mesh = c
	mesh.position = at
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m
