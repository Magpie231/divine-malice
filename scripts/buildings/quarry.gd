class_name Quarry
extends StaticBody3D
## A quarry: a rough stone face cut back into the ground, ledges and all,
## with blocks stacked ready and a pole hoist. Quarriers work the face for
## ever, unlike a boulder, which runs out; how much each load yields depends
## on the ground round it (its richness), so a quarry dug by a cliff, on
## the high ground or into old lava pays far better than one on grass. It
## is also where quarriers drop their stone, wherever they cut it. It
## doesn't burn, but it can be smashed.

const COLLISION_LAYER := 8
## The footprint (x, z); the stone face along the back (-Z) is the solid part.
const SIZE := Vector3(8.0, 3.2, 8.0)
const FACE := Vector3(7.2, 3.2, 2.0)

var work_slots := WorkSlots.new(Balance.QUARRY_WORKERS)

var _richness := -1.0
var _richness_age := 0.0


func _ready() -> void:
	add_to_group("quarries")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = FACE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, FACE.y * 0.5, -SIZE.z * 0.5 + FACE.z * 0.5)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.quarry).wall_color = Structure.STONE


func _physics_process(delta: float) -> void:
	_richness_age += delta


func footprint_radius() -> float:
	return 4.0


func can_be_worked() -> bool:
	return true


## What it takes in: stone.
func accepts(resource: String) -> bool:
	return resource == "stone"


## How good the stone is here, from Balance.QUARRY_POOR to 1: the share of
## rock in the ground within Balance.QUARRY_REACH, and the boulders lying in
## it. Looked at afresh now and then, since lava and quakes change the land.
func richness() -> float:
	if _richness >= 0.0 and _richness_age < 20.0:
		return _richness
	_richness_age = 0.0
	var village := Settlement.owner_of(self)
	_richness = richness_at(get_tree(), village.terrain if village else null, global_position)
	return _richness


## The richness a quarry at [param at] would have.
static func richness_at(scene_tree: SceneTree, terrain: Terrain, at: Vector3) -> float:
	if terrain == null:
		return Balance.QUARRY_POOR
	var total := terrain.stone_at(at.x, at.z)
	var samples := 1
	for ring: float in [0.5, 1.0]:
		for k: int in 8:
			var a := TAU * (k + ring) / 8.0
			var p := at + Vector3(cos(a), 0.0, sin(a)) * Balance.QUARRY_REACH * ring
			total += terrain.stone_at(p.x, p.z)
			samples += 1
	var rock := total / samples
	var boulders := 0
	if scene_tree:
		for node in scene_tree.get_nodes_in_group("boulders"):
			var p := (node as Node3D).global_position
			if Vector2(p.x - at.x, p.z - at.z).length() <= Balance.QUARRY_REACH:
				boulders += 1
	var r := Balance.QUARRY_POOR + (1.0 - Balance.QUARRY_POOR) * rock + Balance.QUARRY_BOULDER_BONUS * boulders
	return clampf(r, Balance.QUARRY_POOR, 1.0)


## Cuts a load of stone. The face never runs out; the load depends on the
## richness.
func take(amount: int) -> int:
	return maxi(1, roundi(amount * richness()))


## Quarriers stand along the foot of the face, spread out.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var x := rng.randf_range(-FACE.x * 0.4, FACE.x * 0.4)
	return to_global(Vector3(x, 0.0, -SIZE.z * 0.5 + FACE.z + 0.8))


## Where someone coming from [param from] drops off stone: the block pile
## at the front.
func deposit_point(from: Vector3) -> Vector3:
	var front := to_global(Vector3(0.0, 0.0, SIZE.z * 0.5 + 0.6))
	var flat := Vector2(from.x - front.x, from.z - front.z)
	return front + Vector3(clampf(flat.x, -2.0, 2.0) * 0.5, 0.0, clampf(flat.y, -2.0, 2.0) * 0.25)


## Smashed: the face is rubble now.
func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("quarry"))
	queue_free()


## The artist's model, or a placeholder: a stepped face of grey rock along
## the back, cut into ledges, with loose spoil at its foot, stacked cut
## blocks at the front, a sledge, and a three-legged pole hoist.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.QUARRY)
	if custom:
		return custom
	var root := Node3D.new()
	var rock := VillageStyle.material(Color(0.42, 0.40, 0.41))
	var dark := VillageStyle.material(Color(0.30, 0.29, 0.30))
	var cut := VillageStyle.material(Color(0.58, 0.55, 0.52))
	var pole := VillageStyle.material(VillageStyle.POLE)
	var back := -SIZE.z * 0.5
	# The face: three ledges stepping up and back, roughened by tilted slabs.
	for step: int in 3:
		var slab := BoxMesh.new()
		slab.size = Vector3(FACE.x - step * 0.6, 1.1 + step * 1.05, 0.9)
		var at := Vector3(0.0, slab.size.y * 0.5, back + FACE.z - 0.45 - step * 0.6)
		var piece := VillageStyle._add(root, slab, at, rock if step % 2 == 0 else dark)
		piece.rotation.y = (step - 1) * 0.04
	for k: int in 5:
		var chunk := BoxMesh.new()
		chunk.size = Vector3(1.2, 0.9, 0.9) * (0.7 + 0.15 * (k % 3))
		var x := -FACE.x * 0.4 + k * FACE.x * 0.2
		var piece := VillageStyle._add(root, chunk, Vector3(x, 3.0 + (k % 2) * 0.3, back + 0.6), dark)
		piece.rotation = Vector3(0.2 * (k % 2), 0.5 * k, 0.15)
	# Spoil at the foot of the face.
	var spoil := CylinderMesh.new()
	spoil.top_radius = 0.4
	spoil.bottom_radius = 1.3
	spoil.height = 0.5
	spoil.radial_segments = 7
	for x: float in [-2.6, 2.8]:
		VillageStyle._add(root, spoil, Vector3(x, 0.25, back + FACE.z + 0.4), dark)
	# Cut blocks stacked at the front, where the stone is dropped.
	var block := BoxMesh.new()
	block.size = Vector3(0.9, 0.6, 0.6)
	for row: int in 2:
		for k: int in 3 - row:
			VillageStyle._add(root, block, Vector3(-2.8 + k * 0.95 + row * 0.47, 0.3 + row * 0.6, SIZE.z * 0.5 - 0.8), cut)
	# A sledge for dragging blocks.
	var runner := BoxMesh.new()
	runner.size = Vector3(0.12, 0.15, 2.0)
	for x: float in [1.4, 2.2]:
		VillageStyle._add(root, runner, Vector3(x, 0.08, 2.4), pole)
	var deck := BoxMesh.new()
	deck.size = Vector3(1.0, 0.08, 1.4)
	VillageStyle._add(root, deck, Vector3(1.8, 0.19, 2.4), pole)
	VillageStyle._add(root, block, Vector3(1.8, 0.53, 2.4), cut)
	# A pole hoist over the face.
	var leg := CylinderMesh.new()
	leg.top_radius = 0.06
	leg.bottom_radius = 0.08
	leg.height = 4.6
	leg.radial_segments = 6
	var apex := Vector3(2.2, 4.2, back + FACE.z + 0.3)
	for k: int in 3:
		var a := TAU * k / 3.0 + 0.4
		var foot := apex + Vector3(cos(a) * 1.4, -apex.y, sin(a) * 1.4)
		var mid := (apex + foot) * 0.5
		var piece := VillageStyle._add(root, leg, mid, pole)
		piece.look_at_from_position(mid, apex, Vector3.RIGHT)
		piece.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	var rope := BoxMesh.new()
	rope.size = Vector3(0.03, 2.4, 0.03)
	VillageStyle._add(root, rope, apex - Vector3(0.0, 1.2, 0.0), VillageStyle.material(Color(0.6, 0.5, 0.32)))
	return root
