class_name HuntingLodge
extends StaticBody3D
## The hunting lodge (roadmap 80; designed by Claude): a low bark shelter
## under a steep reed roof, open at the front, with hides stretched on
## frames beside it, a rack of throwing spears by the entrance and a frame
## of meat strips drying. Its hunters walk out after rabbits, foxes, seals
## and wild goats, creep up and throw, and carry the kill back here, where
## it goes into the village's food. Wolves they take on only three
## together. Dropping someone on it makes them a hunter. Bark and reed
## burn.

const COLLISION_LAYER := 8
const SIZE := Vector3(6.0, 3.4, 5.0)
## Where the meat frame stands, beside the shelter's +X end.
const FRAME_AT := Vector3(3.6, 0.0, 0.6)

## Meat strips on the frame, shown by the last few kills (scenery).
var hung := 0
var work_slots := WorkSlots.new(Balance.HUNTING_LODGE_HUNTERS)


func _ready() -> void:
	add_to_group("hunting_lodges")
	add_to_group("flammable")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x, 2.6, 3.4)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.3, -0.8)
	add_child(collision)
	add_child(make_visual())
	Structure.attach(self, Balance.TOUGHNESS.hunting_lodge)
	_show_frame()


## The hunters who work it, alive and at it.
func hunters() -> Array[Villager]:
	var out: Array[Villager] = []
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.is_alive() and v.job == Jobs.Job.HUNTER and v.work_target == self:
			out.append(v)
	return out


## What [param hunter] should go after: a wolf its fellows are already
## after (wolves are hunted three together), else the nearest rabbit, fox,
## seal or wild goat within HUNT_RANGE of the lodge that nobody else is
## after, or a wolf if three hunters are free to go together. Null if
## nothing.
func quarry_for(hunter: Villager) -> Node3D:
	var crew := hunters()
	var taken := {}
	for v in crew:
		if v != hunter and is_instance_valid(v.quarry):
			taken[v.quarry] = taken.get(v.quarry, 0) + 1
	for q: Node3D in taken:
		if q is Critter and (q as Critter).kind == Critter.Kind.WOLF and is_quarry(q) and taken[q] < Balance.HUNT_WOLF_PARTY:
			return q
	var free := 1
	for v in crew:
		if v != hunter and not is_instance_valid(v.quarry):
			free += 1
	var best: Node3D = null
	var best_d := Balance.HUNT_RANGE
	for group: StringName in [&"rabbits", &"foxes", &"seals", &"goats", &"wolves"]:
		if group == &"wolves" and free < Balance.HUNT_WOLF_PARTY:
			continue
		for node in get_tree().get_nodes_in_group(group):
			var q := node as Node3D
			if q == null or taken.has(q) or not is_quarry(q):
				continue
			var d := Vector2(q.global_position.x - global_position.x, q.global_position.z - global_position.z).length()
			if d < best_d:
				best_d = d
				best = q
	return best


## Whether [param q] can be hunted now: alive, loose, not held, not
## hidden in its burrow and, if a goat, wild.
static func is_quarry(q: Node3D) -> bool:
	if q == null or not is_instance_valid(q) or q.is_queued_for_deletion():
		return false
	if q is Critter:
		var c := q as Critter
		return c.is_alive() and not c.is_held and not c.is_hidden() and c.state not in [Critter.State.AIRBORNE, Critter.State.PLACING]
	if q is Goat:
		var g := q as Goat
		return g.is_alive() and g.pen == null and not g.is_held
	return false


## Whether [param q] has been killed and lies there to be carried home.
static func is_kill(q: Node3D) -> bool:
	if q == null or not is_instance_valid(q) or q.is_queued_for_deletion():
		return false
	if q is Critter:
		return not (q as Critter).is_alive() and not (q as Critter).is_held
	if q is Goat:
		return not (q as Goat).is_alive() and not (q as Goat).is_held
	return false


## How much food [param q] makes, and how big a carcass it is (0.5 to 1.2).
static func food_of(q: Node3D) -> int:
	if q is Goat:
		return Balance.HUNT_FOOD.goat
	if q is Critter:
		return Balance.HUNT_FOOD.get(Critter.NAMES[(q as Critter).kind], 4)
	return 0


static func carcass_size(q: Node3D) -> float:
	if q is Goat:
		return 1.1
	if q is Critter:
		return {Critter.Kind.RABBIT: 0.5, Critter.Kind.FOX: 0.7, Critter.Kind.WOLF: 1.0, Critter.Kind.SEAL: 1.2}[(q as Critter).kind]
	return 1.0


## A kill has come in: a strip more on the frame.
func took_kill() -> void:
	hung = mini(hung + 1, 6)
	_show_frame()


func _show_frame() -> void:
	for k: int in 6:
		var strip := find_child("meat_%d" % k, true, false) as Node3D
		if strip:
			strip.visible = k < hung


## Hunters gather at the open front before they set out.
func work_position(from: Vector3, _rng: RandomNumberGenerator) -> Vector3:
	return deposit_point(from)


func footprint_radius() -> float:
	return 3.0


## What it takes in: food, from hunters only.
func accepts(resource: String) -> bool:
	return resource == "food"


func takes_from(job: int) -> bool:
	return job == Jobs.Job.HUNTER


## Where a hunter coming from [param from] drops the kill.
func deposit_point(from: Vector3) -> Vector3:
	var flat := Vector2(from.x - global_position.x, from.z - global_position.z)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector2(0.0, 1.0)
	return global_position + Vector3(dir.x, 0.0, dir.y) * (footprint_radius() + 0.8)


# --- Fire ---------------------------------------------------------------

func flammability() -> float:
	return 0.6


func burn_duration() -> float:
	return Balance.HOUSE_BURN_TIME * 0.5


func fire_extent() -> Vector3:
	return SIZE


func on_ignite() -> void:
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)


func burn_out() -> void:
	Sound.play(&"collapse", global_position)
	Settlement.tell_about(self, Quips.burned_down("Hunting lodge"))
	Events.terrify(global_position, Balance.FEAR_OF_FIRE, Balance.WITNESS_RADIUS)
	Effects.scorch(get_parent(), global_position, Vector2(SIZE.x + 2.0, SIZE.z + 2.0))
	queue_free()


func knock_down() -> void:
	Settlement.tell_about(self, Quips.knocked_down("hunting lodge"))
	queue_free()


# --- Look ---------------------------------------------------------------

## The artist's lodge (WI-83), or a placeholder: a bark lean-to open at the
## front under a steep reed roof (under `roof`), two hide frames, a spear
## rack by the entrance and a frame of meat strips (`meat_0` to `meat_5`)
## with a goat skull on its post.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.HUNTING_LODGE)
	if custom:
		_add_meat(custom, true)
		return custom
	var root := Node3D.new()
	var bark := VillageStyle.material(Color(0.28, 0.19, 0.12))
	var pole := VillageStyle.material(Color(0.42, 0.30, 0.18))
	var reed := VillageStyle.material(Color(0.60, 0.48, 0.28))
	var hide := VillageStyle.material(Color(0.62, 0.46, 0.30))
	var bone := VillageStyle.material(Color(0.86, 0.82, 0.72))
	var dark := VillageStyle.material(Color(0.10, 0.07, 0.05))
	# The shelter: a back wall of bark, two side walls, a floor of earth.
	VillageStyle._add(root, _box(Vector3(4.6, 2.0, 0.18)), Vector3(0.0, 1.0, -2.0), bark)
	for x: float in [-2.3, 2.3]:
		VillageStyle._add(root, _box(Vector3(0.18, 1.8, 2.4)), Vector3(x, 0.9, -0.9), bark)
	VillageStyle._add(root, _box(Vector3(4.4, 0.04, 2.2)), Vector3(0.0, 0.02, -0.9), dark)
	for x: float in [-2.2, 2.2]:
		VillageStyle._add(root, _box(Vector3(0.14, 2.2, 0.14)), Vector3(x, 1.1, 0.3), pole)
	var roof := Node3D.new()
	roof.name = "roof"
	root.add_child(roof)
	for side: float in [-1.0, 1.0]:
		var panel := VillageStyle._add(roof, _box(Vector3(5.2, 0.16, 1.9)), Vector3(0.0, 2.65, -0.9 + side * 0.8), reed)
		panel.rotation.x = side * 0.85
	# Two hides stretched on frames at the −X end.
	for k: int in 2:
		var z := -1.2 + k * 1.5
		VillageStyle._add(root, _box(Vector3(0.08, 1.7, 0.08)), Vector3(-3.0, 0.85, z - 0.6), pole)
		VillageStyle._add(root, _box(Vector3(0.08, 1.7, 0.08)), Vector3(-3.0, 0.85, z + 0.6), pole)
		VillageStyle._add(root, _box(Vector3(0.03, 1.1, 1.0)), Vector3(-3.0, 1.0, z), hide)
	# A spear rack by the entrance.
	VillageStyle._add(root, _box(Vector3(1.4, 0.08, 0.08)), Vector3(1.2, 1.2, 0.8), pole)
	for k: int in 4:
		var spear := VillageStyle._add(root, _box(Vector3(0.04, 1.7, 0.04)), Vector3(0.7 + k * 0.32, 0.85, 0.85), pole)
		spear.rotation.x = -0.12
	# The meat frame at the +X end, with a goat skull on its post.
	for z: float in [-0.9, 0.9]:
		VillageStyle._add(root, _box(Vector3(0.08, 1.8, 0.08)), FRAME_AT + Vector3(0.0, 0.9, z), pole)
	VillageStyle._add(root, _box(Vector3(0.06, 0.06, 2.0)), FRAME_AT + Vector3(0.0, 1.75, 0.0), pole)
	VillageStyle._add(root, _box(Vector3(0.22, 0.2, 0.3)), FRAME_AT + Vector3(0.0, 1.95, -0.9), bone)
	_add_meat(root)
	return root


## Six strips of meat hung along the frame (hidden until kills come in),
## unless the model has its own.
static func _add_meat(root: Node3D, with_frame := false) -> void:
	if root.find_child("meat_0", true, false):
		return
	var meat := VillageStyle.material(Color(0.45, 0.14, 0.10))
	if with_frame:
		# The art's own rack is part of its mesh, so the kills that are
		# counted hang on a small frame of their own beside it.
		var pole := VillageStyle.material(Color(0.36, 0.25, 0.15))
		for z: float in [-1.0, 1.0]:
			var post := VillageStyle._add(root, _box(Vector3(0.1, 1.85, 0.1)), FRAME_AT + Vector3(0.0, 0.92, z), pole)
			post.rotation.x = z * 0.06
		VillageStyle._add(root, _box(Vector3(0.08, 0.08, 2.2)), FRAME_AT + Vector3(0.0, 1.78, 0.0), pole)
	for k: int in 6:
		var strip := VillageStyle._add(root, _box(Vector3(0.05, 0.5, 0.14)), FRAME_AT + Vector3(0.0, 1.5, -0.75 + k * 0.3), meat)
		strip.name = "meat_%d" % k
		strip.visible = false


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box
