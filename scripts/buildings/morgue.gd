class_name Morgue
extends StaticBody3D
## The morgue (Magpie's call): a low, windowless clay house under a dark
## reed roof, with a stone slab under an awning out front, goat skulls on
## the posts and a rack of hooks and needles. Its morticians fetch the dead
## lying about (anyone's: the god's people, the good god's, and dead goats),
## carry them in, and sew Abominations together out of the parts: two
## people and a goat apiece. An Abomination lurks by the morgue until the god
## carries it into a good village, or unleashes it (design, "Spending
## people", The morgue). The roof is reed, so it burns.

const COLLISION_LAYER := 8
const SIZE := Vector3(8.0, 4.0, 6.0)
## The slab where the stitching is done, in front of the door.
const SLAB := Vector3(0.0, 0.0, 3.6)

var work_slots := WorkSlots.new(Balance.MORGUE_MORTICIANS)
## Parts waiting: bodies of people, and of beasts.
var humans := 0
var beasts := 0
## How far the Abomination on the slab has been sewn (0 to 1).
var progress := 0.0


func _ready() -> void:
	add_to_group("morgues")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x, SIZE.y, SIZE.z - 1.6)  # The awning's yard is open.
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, SIZE.y * 0.5, -0.8)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.morgue)


func footprint_radius() -> float:
	return 3.5


func can_be_worked() -> bool:
	return true


## Morticians work round the slab out front.
func work_position(_from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	return to_global(SLAB + Vector3(side * 1.3, 0.0, rng.randf_range(-0.4, 0.6)))


## The slab, in the world.
func slab_point() -> Vector3:
	return to_global(SLAB)


## Where a body is carried in: the slab.
func deposit_point(_from: Vector3) -> Vector3:
	return to_global(SLAB + Vector3(0.0, 0.0, 1.2))


# --- Parts --------------------------------------------------------------

## Whether it wants more bodies of [param kind] ("human" or "beast").
func wants(kind: String) -> bool:
	if kind == "human":
		return humans < Balance.MORGUE_HUMANS_KEPT
	if kind == "beast":
		return beasts < Balance.MORGUE_BEASTS_KEPT
	return false


func receive(kind: String) -> void:
	if kind == "human":
		humans += 1
	elif kind == "beast":
		beasts += 1
	Sound.play(&"drop", slab_point())


## Whether there are parts enough to sew an Abomination, and room for one
## more of its village's to lurk.
func can_stitch() -> bool:
	if humans < Balance.ABOM_HUMANS or beasts < Balance.ABOM_BEASTS:
		return false
	return Abomination.count_of(get_tree(), Settlement.owner_of(self)) < Balance.ABOM_MAX


## A mortician's [param work] seconds at the slab. When it is done, the
## parts are used up and an Abomination climbs off the slab. Returns it.
func stitch(work: float) -> Abomination:
	if not can_stitch():
		return null
	progress += work / Balance.ABOM_STITCH_WORK
	if progress < 1.0:
		return null
	progress = 0.0
	humans -= Balance.ABOM_HUMANS
	beasts -= Balance.ABOM_BEASTS
	return birth()


## An Abomination climbs off the slab, already the god's.
func birth() -> Abomination:
	var village := Settlement.owner_of(self)
	var creature := Abomination.new()
	creature.owner_village = village
	creature.terrain = village.terrain if village else null
	var world := village.get_parent() if village and village.get_parent() else get_parent()
	world.add_child(creature)
	var at := to_global(SLAB + Vector3(0.0, 0.0, 2.4))
	if creature.terrain:
		at.y = creature.terrain.height_at(at.x, at.z)
	creature.global_position = at
	creature.home = at
	creature.roar()
	Settlement.tell_about(self, Quips.abomination_born())
	return creature


## A dead body [param node] the morticians may take: "human" for a person
## lying still on the ground (not burned to ash, not one of the undead, not
## on an altar or being buried), "beast" for a dead goat; "" otherwise.
## A body another mortician than [param fetcher] is fetching is "".
static func body_kind(node: Node, fetcher: Node = null) -> String:
	if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
		return ""
	if node.has_meta(&"morgue_hauler"):
		var hauler = node.get_meta(&"morgue_hauler")
		if hauler != fetcher and is_instance_valid(hauler) and hauler is Villager and (hauler as Villager).is_hauling():
			return ""  # Someone is already carrying it in.
	if node is Villager:
		var body := node as Villager
		if body.undead or body.cause_of_death in ["burned", "decayed", "ritual", "sacrificed"]:
			return ""
		return "human" if body.can_be_buried() else ""
	if node is Grave:
		# Grave-robbing (roadmap 77): a graveyard's graves keep their dead.
		var grave := node as Grave
		return "human" if grave.plot >= 0 and grave.risable else ""
	if node is Goat:
		var goat := node as Goat
		if goat.is_alive() or goat.is_held or goat.cause == "slaughtered":
			return ""
		return "beast"
	return ""


## The nearest body within reach of the morgue that it wants, or null.
func nearest_body(from: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for group: String in ["corpses", "goats"]:
		for node in get_tree().get_nodes_in_group(group):
			var kind := body_kind(node)
			if kind == "" or not wants(kind):
				continue
			var body := node as Node3D
			if body.global_position.distance_to(global_position) > Balance.MORGUE_REACH:
				continue
			var d := body.global_position.distance_to(from)
			if d < best_d:
				best_d = d
				best = body
	if best == null and wants("human"):
		# No fresh dead lying about: the freshest grave in a graveyard.
		var youngest := INF
		for node in get_tree().get_nodes_in_group("graves"):
			if body_kind(node) != "human":
				continue
			var grave := node as Grave
			if grave.global_position.distance_to(global_position) > Balance.MORGUE_REACH:
				continue
			if grave._age < youngest:
				youngest = grave._age
				best = grave
	return best


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.4


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.6


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Morgue"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("morgue"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's model, or a placeholder: a low clay house with no windows
## under a dark, steep reed roof (a node named `roof`), an awning on posts
## over a stone slab out front, goat skulls on the posts, and a rack of
## hooks and needles.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.MORGUE)
	if custom:
		return custom
	var root := Node3D.new()
	var clay := _material(Color(0.38, 0.22, 0.16))
	var stone := _material(Color(0.20, 0.19, 0.20))
	var reed := _material(Color(0.30, 0.25, 0.17))
	var wood := _material(Color(0.24, 0.16, 0.10))
	var bone := _material(Color(0.86, 0.82, 0.70))
	var stain := _material(Color(0.30, 0.06, 0.07))
	var cloth := _material(Color(0.52, 0.45, 0.36))
	var metal := _material(Color(0.35, 0.34, 0.33))
	_box(root, Vector3(SIZE.x, 0.35, SIZE.z - 1.6), Vector3(0, 0.175, -0.8), stone)
	_box(root, Vector3(SIZE.x - 0.4, 2.4, SIZE.z - 2.0), Vector3(0, 1.55, -0.8), clay)
	_box(root, Vector3(1.2, 1.9, 0.06), Vector3(0, 1.3, 1.22), _material(Color(0.05, 0.04, 0.04)))  # The doorway.
	var roof := Node3D.new()
	roof.name = "roof"
	root.add_child(roof)
	for side: float in [-1.0, 1.0]:
		var half := _box(roof, Vector3(SIZE.x + 0.4, 0.14, 3.0), Vector3(0, 3.35, -0.8 + side * 1.15), reed)
		half.rotation.x = side * 0.62
	# The awning over the slab, on four posts topped with goat skulls.
	for x: float in [-2.2, 2.2]:
		for z: float in [2.0, 4.6]:
			_box(root, Vector3(0.14, 2.5, 0.14), Vector3(x, 1.25, z), wood)
			var skull := _box(root, Vector3(0.24, 0.2, 0.34), Vector3(x, 2.62, z), bone)
			skull.rotation.y = 0.3 * x
			for horn: float in [-0.09, 0.09]:
				var h := _box(root, Vector3(0.05, 0.05, 0.3), Vector3(x + horn, 2.75, z - 0.12), bone)
				h.rotation.x = 0.7
	var awning := _box(root, Vector3(5.0, 0.1, 3.2), Vector3(0, 2.55, 3.3), reed)
	awning.rotation.x = 0.12
	# The slab, stained, with a wrapped body on it.
	_box(root, Vector3(1.0, 0.8, 2.2), SLAB + Vector3(0, 0.4, 0), stone)
	_box(root, Vector3(0.6, 0.03, 1.4), SLAB + Vector3(0.1, 0.815, 0.1), stain)
	var body := _box(root, Vector3(0.45, 0.3, 1.6), SLAB + Vector3(-0.05, 0.95, 0), cloth)
	body.rotation.y = 0.08
	# A rack of hooks and needles against the wall.
	_box(root, Vector3(1.6, 0.08, 0.08), Vector3(-2.6, 1.9, 1.24), wood)
	for k: int in 5:
		_box(root, Vector3(0.03, 0.4, 0.03), Vector3(-3.2 + k * 0.3, 1.7, 1.27), metal)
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
