class_name Wildlife
extends Node
## The island's wild things besides the goats (roadmap 51): bears in caves
## in the hills, whales and pods of dolphins in the sea, and flocks of birds
## over the land. It places them, sends a new bear to an empty cave, and
## passes the god's frights on to them. Bears and caves are saved; the sea
## creatures and the birds are scenery and are put back fresh on a load.
## See the design's "Wildlife".

static var current: Wildlife

@export var terrain: Terrain
## Where bears and caves go (the props node).
@export var props: Node3D

var caves: Array[BearCave] = []

var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	current = self
	if not Events.terror.is_connected(_on_terror):
		Events.terror.connect(_on_terror)


func _exit_tree() -> void:
	if current == self:
		current = null
	if Events.terror.is_connected(_on_terror):
		Events.terror.disconnect(_on_terror)


func _ready() -> void:
	_rng.seed = (terrain.map_seed if terrain else 0) + 5151


func _physics_process(delta: float) -> void:
	step(delta)


## An empty cave takes in a new bear after a while.
func step(dt: float) -> void:
	for cave in caves:
		if not is_instance_valid(cave):
			continue
		if cave.has_bear():
			cave.vacant_for = 0.0
			continue
		cave.vacant_for += dt
		if cave.vacant_for >= Balance.BEAR_RETURN_TIME:
			cave.vacant_for = 0.0
			spawn_bear(cave)


## How many more wild things a bigger island holds (roadmap 76).
func _scale() -> float:
	return terrain.area_scale() if terrain else 1.0


## Caves with their bears in the hills away from [param avoid] (the
## villages' clearings), then the sea creatures and the birds. Returns how
## many caves it made.
func populate(avoid: Array[Vector3] = []) -> int:
	var made := 0
	for slope: float in [0.9, 0.95]:
		var guard := 0
		while made < roundi(Balance.BEAR_CAVES * _scale()) and guard < 600:
			guard += 1
			var at := _cave_spot(avoid, slope)
			if at == Vector3.INF:
				continue
			var cave := add_cave(at, _downhill(at))
			spawn_bear(cave)
			made += 1
	spawn_scenery()
	return made


## A cave at [param at], its mouth facing [param facing] (flat).
func add_cave(at: Vector3, facing: Vector3) -> BearCave:
	var cave := BearCave.new()
	cave.position = at + Vector3.DOWN * 0.3
	cave.rotation.y = atan2(facing.x, facing.z)
	(props if props else get_parent()).add_child(cave)
	caves.append(cave)
	_clear_around(at, 7.0)
	return cave


## A new bear asleep at [param cave]'s mouth.
func spawn_bear(cave: BearCave) -> Bear:
	var bear := Bear.new()
	bear.terrain = terrain
	bear.cave = cave
	bear.hunger = Balance.BEAR_HUNT_INTERVAL * _rng.randf_range(0.5, 1.2)
	var at := cave.mouth_point()
	bear.position = Vector3(at.x, terrain.height_at(at.x, at.z) if terrain else at.y, at.z)
	bear.rotation.y = cave.rotation.y + PI
	(props if props else get_parent()).add_child(bear)
	cave.bear = bear
	return bear


## Whales, dolphin pods and bird flocks, fresh.
func spawn_scenery() -> void:
	for node in get_tree().get_nodes_in_group("sea_creatures"):
		node.queue_free()
	for node in get_tree().get_nodes_in_group("bird_flocks"):
		node.queue_free()
	for _k: int in roundi(Balance.WHALES * _scale()):
		var at := _sea_spot(14.0)
		if at != Vector3.INF:
			add_sea_creature(SeaCreature.Kind.WHALE, at)
	for _k: int in roundi(Balance.DOLPHIN_PODS * _scale()):
		var at := _sea_spot(5.0)
		if at == Vector3.INF:
			continue
		var lead := add_sea_creature(SeaCreature.Kind.DOLPHIN, at)
		for m: int in _rng.randi_range(3, 5):
			var offset := Vector3(_rng.randf_range(-3.5, 3.5), 0.0, _rng.randf_range(1.5, 6.0))
			var mate := add_sea_creature(SeaCreature.Kind.DOLPHIN, at + Basis(Vector3.UP, lead.heading) * offset)
			mate.leader = lead
			mate.pod_offset = offset
			mate.heading = lead.heading
	for _k: int in roundi(Balance.BIRD_FLOCKS * _scale()):
		var at := _land_spot()
		if at == Vector3.INF:
			continue
		var flock := BirdFlock.new()
		flock.terrain = terrain
		flock.count = _rng.randi_range(12, 20)
		add_child(flock)
		flock.setup(at)


func add_sea_creature(kind: SeaCreature.Kind, at: Vector3) -> SeaCreature:
	var c := SeaCreature.new()
	c.kind = kind
	c.terrain = terrain
	c.heading = _rng.randf() * TAU - PI
	add_child(c)
	c.global_position = Vector3(at.x, c.rest_depth(), at.z)
	return c


# --- Frights ------------------------------------------------------------

## Something frightening happened: birds near it scatter, sea creatures
## flee, and a big enough fright rouses the bears in reach.
func _on_terror(point: Vector3, amount: float, radius: float, _signed: bool) -> void:
	if not is_inside_tree():
		return
	var reach := radius * 1.5 + 10.0
	for node in get_tree().get_nodes_in_group("bird_flocks"):
		var flock := node as BirdFlock
		if flock and flock.near(point, reach):
			flock.scatter(point)
	for node in get_tree().get_nodes_in_group("sea_creatures"):
		var c := node as SeaCreature
		if c and Vector2(c.global_position.x - point.x, c.global_position.z - point.z).length() < reach:
			c.flee_from(point)
	if amount < Balance.BEAR_ROUSE_FEAR:
		return
	for node in get_tree().get_nodes_in_group("bears"):
		var bear := node as Bear
		if bear == null or not bear.is_on_foot() or bear.is_roused():
			continue
		var d := Vector2(bear.global_position.x - point.x, bear.global_position.z - point.z).length()
		if d > 1.0 and d < radius:
			bear.rouse()


# --- Places -------------------------------------------------------------

## A hillside for a cave: high, sloping (not flat, not a cliff), clear of
## villages, the clearings and the other caves.
func _cave_spot(avoid: Array[Vector3], max_flat: float) -> Vector3:
	if terrain == null:
		return Vector3.INF
	var extent := terrain.half_extent * 0.85
	var p := Vector3(_rng.randf_range(-extent, extent), 0.0, _rng.randf_range(-extent, extent))
	var h := terrain.height_at(p.x, p.z)
	if h < 10.0 or h > 45.0:
		return Vector3.INF
	var n := terrain.normal_at(p.x, p.z).y
	if n < 0.55 or n > max_flat:
		return Vector3.INF
	p.y = h
	var keep_off: Array[Vector3] = avoid.duplicate()
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		for store in village.stores:
			keep_off.append(store.global_position)
	for other: Vector3 in keep_off:
		if Vector2(p.x - other.x, p.z - other.z).length() < Balance.BEAR_CAVE_CLEAR:
			return Vector3.INF
	for cave in caves:
		if Vector2(p.x - cave.position.x, p.z - cave.position.z).length() < Balance.BEAR_CAVE_SPACING:
			return Vector3.INF
	# Room in front of the mouth for the bear to lie.
	var front := p + _downhill(p) * BearCave.MOUTH_REACH
	if terrain.height_at(front.x, front.z) < 2.0:
		return Vector3.INF
	return p


## Flat direction down the slope at [param p].
func _downhill(p: Vector3) -> Vector3:
	var n := terrain.normal_at(p.x, p.z) if terrain else Vector3.UP
	var flat := Vector3(n.x, 0.0, n.z)
	return flat.normalized() if flat.length() > 0.01 else Vector3.BACK


## Trees and rocks are cleared from in front of a new cave.
func _clear_around(at: Vector3, radius: float) -> void:
	for group: String in ["trees", "boulders"]:
		for node in get_tree().get_nodes_in_group(group):
			var n := node as Node3D
			if n and Vector2(n.global_position.x - at.x, n.global_position.z - at.z).length() < radius:
				n.queue_free()


## Open sea at least [param depth] deep, within sight of the island.
func _sea_spot(depth: float) -> Vector3:
	if terrain == null:
		return Vector3.INF
	var extent := terrain.half_extent - 20.0
	for _try: int in 200:
		var p := Vector3(_rng.randf_range(-extent, extent), 0.0, _rng.randf_range(-extent, extent))
		if terrain.height_at(p.x, p.z) < -depth:
			return p
	return Vector3.INF


func _land_spot() -> Vector3:
	if terrain == null:
		return Vector3.ZERO
	var extent := terrain.half_extent * 0.7
	for _try: int in 100:
		var p := Vector3(_rng.randf_range(-extent, extent), 0.0, _rng.randf_range(-extent, extent))
		var h := terrain.height_at(p.x, p.z)
		if h > 2.0:
			return Vector3(p.x, h, p.z)
	return Vector3.INF


# --- Saving -------------------------------------------------------------

func capture() -> Dictionary:
	var out: Array = []
	for cave in caves:
		if not is_instance_valid(cave):
			continue
		var entry := {"at": cave.global_transform, "vacant": cave.vacant_for}
		if cave.bear and is_instance_valid(cave.bear) and not cave.bear.is_queued_for_deletion():
			entry["bear"] = cave.bear.capture()
		out.append(entry)
	# Bears that have lost their caves (their caves are gone) roam on.
	var homeless: Array = []
	for node in get_tree().get_nodes_in_group("bears"):
		var bear := node as Bear
		if bear and not bear.is_queued_for_deletion() and (bear.cave == null or not is_instance_valid(bear.cave)):
			homeless.append(bear.capture())
	return {"caves": out, "homeless": homeless}


func restore(data: Dictionary) -> void:
	for node in get_tree().get_nodes_in_group("bears"):
		node.queue_free()
	for cave in caves:
		if is_instance_valid(cave):
			cave.queue_free()
	caves.clear()
	for entry: Dictionary in data.get("caves", []):
		var cave := BearCave.new()
		(props if props else get_parent()).add_child(cave)
		cave.global_transform = entry.at
		cave.vacant_for = float(entry.get("vacant", 0.0))
		caves.append(cave)
		if entry.has("bear"):
			var bear := _restore_bear(entry.bear)
			bear.cave = cave
			cave.bear = bear
	for entry: Dictionary in data.get("homeless", []):
		_restore_bear(entry)
	spawn_scenery()


func _restore_bear(entry: Dictionary) -> Bear:
	var bear := Bear.new()
	bear.terrain = terrain
	(props if props else get_parent()).add_child(bear)
	bear.global_transform = entry.at
	bear.apply(entry)
	return bear
