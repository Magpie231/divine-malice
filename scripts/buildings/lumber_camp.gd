class_name LumberCamp
extends StaticBody3D
## The woodcutter's camp: an open lean-to by the trees with a stack of
## logs and a chopping block. Woodcutters drop their wood here rather than
## walking it home to the store, so a camp at the forest's edge is a
## shorter walk. Each load delivered has them push a sapling into the
## ground nearby, so the woods round a camp keep coming back. Ordering or
## dropping someone on a camp makes them a woodcutter working round it.
## It is all wood, so it burns well.

const COLLISION_LAYER := 8
const SIZE := Vector3(6.0, 3.0, 5.0)

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("camps")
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
	Structure.attach(self, Balance.TOUGHNESS.camp)
	_rng.randomize()


func footprint_radius() -> float:
	return 3.0


## What it takes in: wood.
func accepts(resource: String) -> bool:
	return resource == "wood"


## Where a woodcutter coming from [param from] drops their load.
func deposit_point(from: Vector3) -> Vector3:
	var flat := Vector2(from.x - global_position.x, from.z - global_position.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(0.0, 1.0)
	return global_position + Vector3(dir.x, 0.0, dir.y) * (footprint_radius() + 0.8)


## A load of wood has arrived: the woodcutters plant a sapling in its place,
## if the woods round the camp have room for one. Returns the sapling.
func replant() -> TreeProp:
	var woodland := Woodland.current
	if woodland == null:
		return null
	var here := Vector2(global_position.x, global_position.z)
	var standing := 0
	var parents: Array[TreeProp] = []
	for node in get_tree().get_nodes_in_group("trees"):
		var tree_prop := node as TreeProp
		var p := tree_prop.global_position
		if here.distance_to(Vector2(p.x, p.z)) <= Balance.CAMP_REPLANT_RADIUS:
			standing += 1
			if tree_prop.is_grown():
				parents.append(tree_prop)
	if standing >= Balance.CAMP_TREES:
		return null
	for k: int in Balance.CAMP_REPLANT_TRIES:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(Balance.CAMP_REPLANT_MIN, Balance.CAMP_REPLANT_RADIUS)
		var at := global_position + Vector3(cos(a), 0.0, sin(a)) * d
		if woodland.can_grow_at(at):
			# The kind that grows round here, or a pine on bare ground.
			var kind := parents[_rng.randi() % parents.size()].kind if not parents.is_empty() else TreeProp.Kind.PINE
			return woodland.plant(at, kind)
	return null


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.55


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.6


func fire_extent() -> Vector3:
	return SIZE + Vector3(0.0, 1.5, 0.0)


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


## Burns away, logs and all.
func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Woodcutter's camp"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


## Knocked flat: the logs roll away.
func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("woodcutter's camp"))
	queue_free()


## The artist's model, or a placeholder: a lean-to of bark posts under a
## sloping reed roof, open at the front (+Z), a stack of logs along its back
## wall, a chopping block with an axe in it and a heap of chips.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.LUMBER_CAMP)
	if custom:
		return custom
	var root := Node3D.new()
	var pole := VillageStyle.material(VillageStyle.POLE)
	var bark := VillageStyle.material(Color(0.33, 0.22, 0.13))
	var cut := VillageStyle.material(Color(0.72, 0.58, 0.38))
	var post := CylinderMesh.new()
	post.top_radius = 0.09
	post.bottom_radius = 0.11
	post.radial_segments = 6
	# A lean-to over the west of the yard: tall posts at the front, short
	# ones at the back, so the roof slopes back.
	for x: float in [-2.7, -1.15, 0.4]:
		for z: float in [-2.1, 1.3]:
			var tall := 2.9 if z > 0.0 else 1.7
			var mesh := post.duplicate() as CylinderMesh
			mesh.height = tall
			VillageStyle._add(root, mesh, Vector3(x, tall * 0.5, z), pole)
	var roof_root := Node3D.new()
	roof_root.name = "roof"  # It can fall in (Structure).
	root.add_child(roof_root)
	var thatch := BoxMesh.new()
	thatch.size = Vector3(3.7, 0.18, 4.4)
	var slope := VillageStyle._add(roof_root, thatch, Vector3(-1.15, 2.35, -0.4), VillageStyle.material(VillageStyle.REED))
	slope.rotation.x = 0.31
	# Logs: a short stack under the roof, and a long pile in the open to the
	# east, cut ends to the front, where it reads from above.
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.22
	log_mesh.bottom_radius = 0.22
	log_mesh.height = 3.2
	log_mesh.radial_segments = 7
	for row: int in 3:
		for k: int in 4 - row:
			var at := Vector3(-1.15, 0.22 + row * 0.38, -2.05 + (k + row * 0.5) * 0.44)
			var stick := VillageStyle._add(root, log_mesh, at, bark)
			stick.rotation.z = PI * 0.5
	var long_log := log_mesh.duplicate() as CylinderMesh
	long_log.height = 4.2
	for row: int in 3:
		for k: int in 4 - row:
			var at := Vector3(1.4 + (k + row * 0.5) * 0.44, 0.22 + row * 0.38, -0.4)
			var stick := VillageStyle._add(root, long_log, at, bark)
			stick.rotation.x = PI * 0.5
			var end_cap := CylinderMesh.new()
			end_cap.top_radius = 0.2
			end_cap.bottom_radius = 0.2
			end_cap.height = 0.02
			end_cap.radial_segments = 7
			var face := VillageStyle._add(root, end_cap, at + Vector3(0.0, 0.0, 2.11), cut)
			face.rotation.x = PI * 0.5
	# Chopping block, axe and chips in front.
	var block := CylinderMesh.new()
	block.top_radius = 0.38
	block.bottom_radius = 0.42
	block.height = 0.6
	block.radial_segments = 8
	VillageStyle._add(root, block, Vector3(0.6, 0.3, 2.1), cut)
	var handle := BoxMesh.new()
	handle.size = Vector3(0.06, 0.9, 0.06)
	var axe := VillageStyle._add(root, handle, Vector3(0.6, 0.95, 2.1), pole)
	axe.rotation.z = 0.5
	var head := BoxMesh.new()
	head.size = Vector3(0.28, 0.16, 0.05)
	VillageStyle._add(root, head, Vector3(0.42, 0.66, 2.1), VillageStyle.material(VillageStyle.STONE))
	var chips := CylinderMesh.new()
	chips.top_radius = 0.6
	chips.bottom_radius = 1.1
	chips.height = 0.12
	chips.radial_segments = 9
	VillageStyle._add(root, chips, Vector3(0.3, 0.06, 2.3), cut)
	VillageStyle.jar(root, Vector3(-2.2, 0.0, 2.1), 0.7)
	return root
