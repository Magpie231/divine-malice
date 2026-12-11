class_name GoatPen
extends StaticBody3D
## A goat pen: a fenced yard with a trough and a heap of fodder. A goat set
## down in or beside it by the hand is the village's, and stays in the
## yard. With two or more goats it has a kid now and then; when it is full
## the kid is eaten instead, and the store gains food. Now and then, while
## it holds more than a breeding stock, someone idle is sent in to slaughter
## a goat and carry the meat to the store. Nobody works it otherwise: the
## god does the catching. Walkers pass through the yard; it doesn't burn.

const COLLISION_LAYER := 8
const SIZE := Vector3(10.0, 1.2, 8.0)

var _breed_timer := 0.0
var _report_cooldown := 0.0
var _slaughter_timer := 0.0
var _slaughter_news := 0.0


func _ready() -> void:
	add_to_group("pens")
	collision_layer = COLLISION_LAYER
	collision_mask = 0
	add_child(make_visual())


func footprint_radius() -> float:
	return 4.0


## Living goats penned here.
func goats() -> Array[Goat]:
	var out: Array[Goat] = []
	for node in get_tree().get_nodes_in_group("goats"):
		var goat := node as Goat
		if goat and goat.pen == self and goat.is_alive() and not goat.is_queued_for_deletion():
			out.append(goat)
	return out


func has_room() -> bool:
	return goats().size() < Balance.PEN_CAPACITY


## Whether [param point] is inside the fence, grown by [param margin].
func contains(point: Vector3, margin := 0.0) -> bool:
	var local := to_local(point)
	return absf(local.x) <= SIZE.x * 0.5 + margin and absf(local.z) <= SIZE.z * 0.5 + margin


## Somewhere in the yard, clear of the fence.
func yard_point(rng: RandomNumberGenerator) -> Vector3:
	var x := rng.randf_range(-SIZE.x * 0.5 + 1.0, SIZE.x * 0.5 - 1.0)
	var z := rng.randf_range(-SIZE.z * 0.5 + 1.0, SIZE.z * 0.5 - 1.0)
	return to_global(Vector3(x, 0.0, z))


## The pen with room whose yard [param point] is in or beside (within 2 m),
## for a goat set down there. A goat already in it counts as room.
static func with_room_near(scene_tree: SceneTree, point: Vector3, goat: Goat = null) -> GoatPen:
	for node in scene_tree.get_nodes_in_group("pens"):
		var pen := node as GoatPen
		if pen == null or pen.is_queued_for_deletion() or not pen.contains(point, 2.0):
			continue
		if pen.has_room() or (goat and goat.pen == pen):
			return pen
	return null


## The pen standing at [param point] (within a metre), for loading a save.
static func at_point(scene_tree: SceneTree, point: Vector3) -> GoatPen:
	for node in scene_tree.get_nodes_in_group("pens"):
		var pen := node as GoatPen
		if pen and pen.global_position.distance_to(point) < 1.0:
			return pen
	return null


func _physics_process(delta: float) -> void:
	step(delta)


## A kid every Balance.PEN_BREED_TIME with two or more goats in; a full
## pen eats it. Returns the kid, if one was born.
func step(dt: float) -> Goat:
	_report_cooldown -= dt
	_slaughter_news -= dt
	_tend_the_pot(dt)
	var herd := goats()
	if herd.size() < 2:
		_breed_timer = 0.0
		return null
	_breed_timer += dt
	if _breed_timer < Balance.PEN_BREED_TIME:
		return null
	_breed_timer = 0.0
	var village := Settlement.owner_of(self)
	if herd.size() < Balance.PEN_CAPACITY:
		if Herds.current == null:
			return null
		var rng := RandomNumberGenerator.new()
		rng.seed = get_instance_id() + Time.get_ticks_msec()
		return Herds.current.spawn_goat(yard_point(rng), -1, true, self)
	if village:
		village.add_resource("food", Balance.GOAT_FOOD)
		if _report_cooldown <= 0.0:
			_report_cooldown = 300.0
			Settlement.tell_about(self, Quips.goat_eaten(Balance.GOAT_FOOD))
	return null


## Every Balance.PEN_SLAUGHTER_TIME, while the pen holds more than a
## breeding stock (Balance.PEN_KEEP), the village sends its nearest idle
## grown follower in to slaughter a goat for the pot: a grown goat before a
## kid, the one nearest them. Returns who went, if anyone.
func _tend_the_pot(dt: float) -> Villager:
	_slaughter_timer += dt
	if _slaughter_timer < Balance.PEN_SLAUGHTER_TIME:
		return null
	var herd := goats()
	if herd.size() <= Balance.PEN_KEEP or being_slaughtered() != null:
		_slaughter_timer = 0.0 if herd.size() <= Balance.PEN_KEEP else Balance.PEN_SLAUGHTER_TIME - Balance.PEN_SLAUGHTER_RETRY
		return null
	var butcher := send_butcher(herd)
	# Nobody free: ask again shortly.
	_slaughter_timer = 0.0 if butcher else Balance.PEN_SLAUGHTER_TIME - Balance.PEN_SLAUGHTER_RETRY
	return butcher


## Sends the village's nearest idle grown follower to slaughter one of
## [param herd]. Returns them, or null.
func send_butcher(herd: Array[Goat]) -> Villager:
	var village := Settlement.owner_of(self)
	if village == null:
		return null
	var best: Villager = null
	var best_d := Balance.PEN_BUTCHER_REACH
	for v in village.villagers:
		if not v.is_alive() or v.is_child or v.state != Villager.State.IDLE or v.carrying != "" or v.is_preacher() or v.broken or v.is_held:
			continue
		var d := v.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = v
	if best == null:
		return null
	var goat: Goat = null
	var goat_d := INF
	for g in herd:
		var d := g.global_position.distance_to(best.global_position) + (50.0 if g.kid else 0.0)
		if d < goat_d and not g.is_held:
			goat_d = d
			goat = g
	if goat == null or not best.slaughter(goat):
		return null
	if _slaughter_news <= 0.0:
		_slaughter_news = 240.0
		Settlement.tell_about(self, Quips.goat_slaughtered(best.villager_name, Balance.GOAT_MEAT))
	return best


## Whoever is slaughtering one of this pen's goats now, or null.
func being_slaughtered() -> Villager:
	var village := Settlement.owner_of(self)
	if village == null:
		return null
	for v in village.villagers:
		if v.is_slaughtering() and v.slaughter_target and is_instance_valid(v.slaughter_target) and v.slaughter_target.pen == self:
			return v
	return null


## The artist's model, or a placeholder: a fence of bark posts and two
## rails round the yard with a gap for a gate on +Z, a hollowed-log trough
## and a heap of cut fodder.
static func make_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.GOAT_PEN)
	if custom:
		return custom
	var root := Node3D.new()
	var pole := VillageStyle.material(VillageStyle.POLE)
	var bark := VillageStyle.material(Color(0.33, 0.22, 0.13))
	var post := CylinderMesh.new()
	post.top_radius = 0.06
	post.bottom_radius = 0.08
	post.height = 1.2
	post.radial_segments = 5
	var hx := SIZE.x * 0.5
	var hz := SIZE.z * 0.5
	var gate := 1.4  # Half the gate's width.
	# Posts every 2 m or so round the edge, leaving the gate open.
	var corners := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	for k: int in 4:
		var a: Vector3 = corners[k]
		var b: Vector3 = corners[(k + 1) % 4]
		var length := a.distance_to(b)
		var steps := ceili(length / 2.0)
		for s: int in steps:
			var p := a.lerp(b, float(s) / steps)
			if k == 2 and absf(p.x) < gate:
				continue
			VillageStyle._add(root, post, p + Vector3(0.0, 0.6, 0.0), bark)
		for rail_y: float in [0.45, 0.95]:
			if k == 2:
				# The front: two rails either side of the gate.
				for side: float in [-1.0, 1.0]:
					var rail := BoxMesh.new()
					rail.size = Vector3(hx - gate, 0.07, 0.07)
					VillageStyle._add(root, rail, Vector3(side * (gate + (hx - gate) * 0.5), rail_y, hz), pole)
			else:
				var rail := BoxMesh.new()
				var along := b - a
				rail.size = Vector3(absf(along.x) + 0.07, 0.07, absf(along.z) + 0.07)
				VillageStyle._add(root, rail, (a + b) * 0.5 + Vector3(0.0, rail_y, 0.0), pole)
	# A trough of a hollowed log along the back fence, and a heap of fodder.
	var trough := BoxMesh.new()
	trough.size = Vector3(2.4, 0.35, 0.5)
	VillageStyle._add(root, trough, Vector3(-2.0, 0.18, -hz + 0.7), bark)
	var hay := SphereMesh.new()
	hay.radius = 0.8
	hay.height = 0.9
	hay.radial_segments = 8
	hay.rings = 4
	VillageStyle._add(root, hay, Vector3(3.2, 0.3, -hz + 1.2), VillageStyle.material(Color(0.62, 0.55, 0.30)), Vector3(1.0, 0.7, 1.0))
	VillageStyle.jar(root, Vector3(-4.2, 0.0, -hz + 0.6), 0.7)
	return root
