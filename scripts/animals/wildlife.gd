class_name Wildlife
extends Node
## The island's wild things besides the goats (roadmap 51): bears in caves
## in the hills, whales and pods of dolphins in the sea, and flocks of birds
## over the land; and (roadmap 78) rabbits in warrens, foxes in dens, wolf
## packs in lairs, seal colonies and crabs on the beaches. It places them,
## breeds the rabbits, sends new animals to empty homes, has the wolves howl
## at dusk and midnight, and passes the god's frights on to them. Bears,
## caves and homes are saved; the rest is put back fresh on a load.
## See the design's "Wildlife" and roadmap 78.

static var current: Wildlife

@export var terrain: Terrain
## Where bears and caves go (the props node).
@export var props: Node3D

var caves: Array[BearCave] = []
var homes: Array[CritterHome] = []
var beaches: Array[CrabBeach] = []
var shoals: Array[FishShoal] = []
## Which howl was last heard (day × 2, plus 1 for midnight's).
var _last_howl := -1
var _was_night := false
## Seconds of play, and when each grumble was last told.
var _clock := 0.0
var _told := {}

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


## An empty cave takes in a new bear after a while; warrens breed, empty
## homes fill again, and the wolves howl.
func step(dt: float) -> void:
	_clock += dt
	_step_homes(dt)
	_step_howls()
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
	populate_critters(avoid)
	populate_shoals()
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
	for beach in beaches:
		if is_instance_valid(beach):
			beach.queue_free()
	beaches.clear()
	var tries := 0
	while beaches.size() < roundi(Balance.CRAB_BEACHES * _scale()) and tries < 300:
		tries += 1
		var at := _beach_spot(Balance.HOME_SPACING, 20.0)
		if at != Vector3.INF:
			add_crab_beach(at, _rng.randi_range(Balance.CRABS_PER_BEACH.x, Balance.CRABS_PER_BEACH.y))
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


# --- Shoals (roadmap 79) -----------------------------------------------

## Shoals of fish in the water round the land, scaled to the island.
## Returns how many.
func populate_shoals() -> int:
	for shoal in shoals:
		if is_instance_valid(shoal):
			shoal.queue_free()
	shoals.clear()
	var want := roundi(_rng.randi_range(Balance.SHOALS.x, Balance.SHOALS.y) * _scale())
	var tries := 0
	while shoals.size() < want and tries < 600 and terrain:
		tries += 1
		var extent := terrain.half_extent - 10.0
		var p := Vector3(_rng.randf_range(-extent, extent), 0.0, _rng.randf_range(-extent, extent))
		if not FishShoal.good_water(terrain, p):
			continue
		var crowded := false
		for other in shoals:
			if Vector2(p.x - other.global_position.x, p.z - other.global_position.z).length() < 30.0:
				crowded = true
				break
		if not crowded:
			add_shoal(p, _rng.randi_range(Balance.SHOAL_FISH.x, Balance.SHOAL_FISH.y))
	return shoals.size()


func add_shoal(at: Vector3, fish: int) -> FishShoal:
	var shoal := FishShoal.new()
	shoal.terrain = terrain
	shoal.size = fish
	shoal.fish = fish
	add_child(shoal)
	shoal.global_position = Vector3(at.x, Terrain.SEA_LEVEL, at.z)
	shoals.append(shoal)
	return shoal


# --- Rabbits, foxes, wolves, seals and crabs (roadmap 78) -------------

## Warrens on the open grass, dens at the woods' edges, lairs in the hills
## and seal colonies on the shores (islets first), each with its animals,
## all away from [param avoid] and the villages. Returns how many homes.
func populate_critters(avoid: Array[Vector3] = []) -> int:
	# The pickiest first, so the warrens don't crowd them out.
	var plan := [
		[CritterHome.Kind.LAIR, Balance.WOLF_PACKS, Balance.LAIR_CLEAR],
		[CritterHome.Kind.COLONY, Balance.SEAL_COLONIES, Balance.LAIR_CLEAR],
		[CritterHome.Kind.DEN, Balance.FOX_DENS, Balance.DEN_CLEAR],
		[CritterHome.Kind.WARREN, Balance.WARRENS, Balance.WARREN_CLEAR],
	]
	var made := 0
	for entry: Array in plan:
		var want := maxi(1, roundi(int(entry[1]) * _scale()))
		var placed := 0
		# Looser each round, so a small or crowded island still gets some.
		for loosen: float in [1.0, 0.7, 0.45]:
			var guard := 0
			while placed < want and guard < 400:
				guard += 1
				var at := _home_spot(entry[0], avoid, float(entry[2]) * loosen)
				if at == Vector3.INF:
					continue
				fill_home(add_home(entry[0], at))
				placed += 1
			if placed >= want:
				break
		made += placed
	return made


## A home of [param kind] at [param at], facing downhill (a colony faces
## the sea).
func add_home(kind: CritterHome.Kind, at: Vector3) -> CritterHome:
	var home := CritterHome.new()
	home.kind = kind
	home.position = at + Vector3.DOWN * (0.15 if kind != CritterHome.Kind.COLONY else 0.0)
	var facing := _downhill(at)
	home.rotation.y = atan2(facing.x, facing.z)
	(props if props else get_parent()).add_child(home)
	homes.append(home)
	if kind in [CritterHome.Kind.DEN, CritterHome.Kind.LAIR]:
		_clear_around(at, 4.0 if kind == CritterHome.Kind.DEN else 6.0)
	return home


## A home's starting animals.
func fill_home(home: CritterHome) -> void:
	var n := 1
	match home.kind:
		CritterHome.Kind.WARREN:
			n = _rng.randi_range(Balance.WARREN_START.x, Balance.WARREN_START.y)
		CritterHome.Kind.LAIR:
			n = _rng.randi_range(Balance.WOLF_PACK_SIZE.x, Balance.WOLF_PACK_SIZE.y)
		CritterHome.Kind.COLONY:
			n = _rng.randi_range(Balance.SEAL_COLONY_SIZE.x, Balance.SEAL_COLONY_SIZE.y)
	for _k: int in n:
		spawn_critter(home)


## A new animal of [param home]'s kind at [param at] (or a rest point).
func spawn_critter(home: CritterHome, at := Vector3.INF) -> Critter:
	var c := Critter.new()
	c.kind = home.animal()
	c.home = home
	c.terrain = terrain
	var p := home.rest_point(_rng) if at == Vector3.INF else at
	c.position = Vector3(p.x, terrain.height_at(p.x, p.z) if terrain else p.y, p.z)
	c.rotation.y = _rng.randf() * TAU
	if c.kind == Critter.Kind.FOX:
		c.hunger = Balance.FOX_HUNT_INTERVAL * _rng.randf_range(0.3, 1.0)
	elif c.kind == Critter.Kind.WOLF:
		c.hunger = Balance.WOLF_HUNT_INTERVAL * _rng.randf_range(0.5, 1.2)
	(props if props else get_parent()).add_child(c)
	home.members.append(c)
	return c


func add_crab_beach(at: Vector3, count: int) -> CrabBeach:
	var beach := CrabBeach.new()
	beach.terrain = terrain
	add_child(beach)
	beach.setup(at, count)
	beaches.append(beach)
	return beach


func rabbit_count() -> int:
	var n := 0
	for node in get_tree().get_nodes_in_group("rabbits"):
		if (node as Critter).is_alive():
			n += 1
	return n


## Warrens breed and fill in; empty dens, lairs and colonies take in new
## animals once they have stood empty long enough.
func _step_homes(dt: float) -> void:
	var rabbits := -1
	var kept: Array[CritterHome] = []
	for home in homes:
		if not is_instance_valid(home) or home.is_queued_for_deletion():
			continue
		kept.append(home)
		var n := home.count()
		if home.kind == CritterHome.Kind.WARREN:
			if n == 0:
				home.vacant_for += dt
				if home.vacant_for >= Balance.WARREN_FILL_TIME:
					home.vacant_for = 0.0
					for _k: int in 2:
						spawn_critter(home)
				continue
			home.vacant_for = 0.0
			home.breed_timer += dt
			if home.breed_timer < Balance.RABBIT_BREED_TIME:
				continue
			home.breed_timer = 0.0
			if rabbits < 0:
				rabbits = rabbit_count()
			if n < Balance.RABBIT_WARREN_MAX and rabbits < roundi(Balance.RABBIT_CAP * _scale()):
				spawn_critter(home)
				rabbits += 1
			continue
		if n > 0:
			home.vacant_for = 0.0
			continue
		home.vacant_for += dt
		var wait: float = {CritterHome.Kind.DEN: Balance.FOX_RETURN_TIME, CritterHome.Kind.LAIR: Balance.WOLF_RETURN_TIME, CritterHome.Kind.COLONY: Balance.SEAL_RETURN_TIME}[home.kind]
		if home.vacant_for < wait:
			continue
		home.vacant_for = 0.0
		_return_to(home)
	homes = kept


## A new family comes to an empty home: a lost pack from the island's
## edge, seals in from the sea, a fox from the woods.
func _return_to(home: CritterHome) -> void:
	var count := 1
	var from := Vector3.INF
	match home.kind:
		CritterHome.Kind.LAIR:
			count = _rng.randi_range(Balance.WOLF_PACK_SIZE.x, Balance.WOLF_PACK_SIZE.y)
			if terrain:
				from = terrain.nearest_shore(home.global_position * 1.6, 400.0)
		CritterHome.Kind.COLONY:
			count = _rng.randi_range(Balance.SEAL_COLONY_SIZE.x, Balance.SEAL_COLONY_SIZE.y)
	for k: int in count:
		var at := from
		if at != Vector3.INF:
			at += Vector3(_rng.randf_range(-3.0, 3.0), 0.0, _rng.randf_range(-3.0, 3.0))
		var c := spawn_critter(home, at)
		if at != Vector3.INF:
			c.go_home()


## The wolves howl as night falls and again at midnight; villages within
## WOLF_HOWL_RANGE of a pack feel it. On a Blood Night every pack goes
## down to the nearest good village to hunt, and home again at dawn.
func _step_howls() -> void:
	var dn := DayNight.current
	if dn == null:
		return
	var night := dn.is_night()
	var key := -1
	if night and not _was_night:
		key = dn.day() * 2
	elif night and dn.hour() < 1.0:
		key = dn.day() * 2 + 1
	_was_night = night
	var blood := false
	for node in get_tree().get_nodes_in_group("settlements"):
		if (node as Settlement).blood_night:
			blood = true
	_send_packs(blood and night)
	if key < 0 or key == _last_howl:
		return
	_last_howl = key
	howl_all(blood)


## Every pack howls; nearby villagers are frightened.
func howl_all(blood: bool) -> void:
	var fear := Balance.WOLF_HOWL_FEAR_BLOOD if blood else Balance.WOLF_HOWL_FEAR
	for home in homes:
		if not is_instance_valid(home) or home.kind != CritterHome.Kind.LAIR:
			continue
		var pack := home.living()
		if pack.is_empty():
			continue
		for k: int in pack.size():
			pack[k].howl(k == 0)
		var at := pack[0].global_position
		var heard: Dictionary = {}
		for node in get_tree().get_nodes_in_group("villagers"):
			var v := node as Villager
			if v == null or not v.is_alive() or v.spectral:
				continue
			if Vector2(v.global_position.x - at.x, v.global_position.z - at.z).length() < Balance.WOLF_HOWL_RANGE:
				v.add_fear(fear)
				if v.settlement:
					heard[v.settlement] = true
		for village: Settlement in heard:
			grumble(village, "howl", Quips.wolves_howl(blood), 60.0)


## On a Blood Night the packs go after the nearest good village.
func _send_packs(on: bool) -> void:
	for node in get_tree().get_nodes_in_group("wolves"):
		var wolf := node as Critter
		if wolf == null or not wolf.is_alive():
			continue
		if not on:
			wolf.raid_village = null
			continue
		if wolf.raid_village and is_instance_valid(wolf.raid_village):
			continue
		var best: Settlement = null
		var best_d := INF
		for village_node in get_tree().get_nodes_in_group("rivals"):
			var village := village_node as Settlement
			if village.is_converted or village.storehouse == null:
				continue
			var d := village.storehouse.global_position.distance_to(wolf.global_position)
			if d < best_d:
				best_d = d
				best = village
		wolf.raid_village = best


## Rabbits on [param point]'s field: what is left of the harvest.
static func nibble_at(point: Vector3) -> float:
	if current == null or not current.is_inside_tree():
		return 1.0
	var n := 0
	for node in current.get_tree().get_nodes_in_group("rabbits"):
		var c := node as Critter
		if c and c.is_alive() and not c.is_hidden() and not c.is_held \
				and Vector2(c.global_position.x - point.x, c.global_position.z - point.z).length() < Balance.RABBIT_NIBBLE_RANGE:
			n += 1
	return 1.0 - minf(n * Balance.RABBIT_NIBBLE, Balance.RABBIT_NIBBLE_MAX)


## What the seals leave of a catch landed at [param point]: a colony
## within SEAL_THIEF_RANGE takes its share.
static func seal_share_at(point: Vector3) -> float:
	if current == null or not current.is_inside_tree():
		return 1.0
	for home in current.homes:
		if is_instance_valid(home) and home.kind == CritterHome.Kind.COLONY and home.count() > 0 \
				and Vector2(home.global_position.x - point.x, home.global_position.z - point.z).length() < Balance.SEAL_THIEF_RANGE:
			return 1.0 - Balance.SEAL_THIEF_SHARE
	return 1.0


## Tells [param village] something, but not that [param key] more often
## than every [param every] seconds.
func grumble(village: Settlement, key: String, text: String, every := 240.0) -> void:
	if village == null or not is_instance_valid(village):
		return
	var id := "%d:%s" % [village.get_instance_id(), key]
	if _told.has(id) and _clock - float(_told[id]) < every:
		return
	_told[id] = _clock
	Settlement.tell(village, text)


## A spot for a home of [param kind]: warrens on open grass, dens near
## trees, lairs high in the hills, colonies on a shore (islets first),
## at least [param clear] from every village and [param avoid], and
## HOME_SPACING from other homes.
func _home_spot(kind: CritterHome.Kind, avoid: Array[Vector3], clear: float) -> Vector3:
	if terrain == null:
		return Vector3.INF
	var p := Vector3.INF
	match kind:
		CritterHome.Kind.COLONY:
			p = _shore_spot(_rng.randf() < 0.7)
		_:
			var extent := terrain.half_extent * 0.85
			var q := Vector3(_rng.randf_range(-extent, extent), 0.0, _rng.randf_range(-extent, extent))
			var h := terrain.height_at(q.x, q.z)
			var n := terrain.normal_at(q.x, q.z).y
			match kind:
				CritterHome.Kind.WARREN:
					if h < 3.0 or h > 30.0 or n < 0.92 or _near_group("trees", q, 5.0):
						return Vector3.INF
				CritterHome.Kind.DEN:
					if h < 3.0 or h > 40.0 or n < 0.8 or not _near_group("trees", q, 12.0) or _near_group("trees", q, 2.5):
						return Vector3.INF
				CritterHome.Kind.LAIR:
					if h < 12.0 or h > 50.0 or n < 0.6 or n > 0.96:
						return Vector3.INF
			p = Vector3(q.x, h, q.z)
	if p == Vector3.INF:
		return p
	var keep_off: Array[Vector3] = avoid.duplicate()
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		for store in village.stores:
			keep_off.append(store.global_position)
	for other: Vector3 in keep_off:
		if Vector2(p.x - other.x, p.z - other.z).length() < clear:
			return Vector3.INF
	for home in homes:
		if is_instance_valid(home) and Vector2(p.x - home.position.x, p.z - home.position.z).length() < Balance.HOME_SPACING:
			return Vector3.INF
	for cave in caves:
		if is_instance_valid(cave) and Vector2(p.x - cave.position.x, p.z - cave.position.z).length() < Balance.HOME_SPACING:
			return Vector3.INF
	return p


## A point on a beach just above the water: on an islet when
## [param islet] and there are islets, anywhere on the coast otherwise.
func _shore_spot(islet: bool) -> Vector3:
	var near := Vector3.INF
	if islet and not terrain.islets.is_empty():
		var isl: Vector3 = terrain.islets[_rng.randi() % terrain.islets.size()]
		var a := _rng.randf() * TAU
		near = Vector3(isl.x + cos(a) * isl.z, 0.0, isl.y + sin(a) * isl.z)
	else:
		var a := _rng.randf() * TAU
		var r := terrain.half_extent * _rng.randf_range(0.3, 0.9)
		near = Vector3(cos(a) * r, 0.0, sin(a) * r)
	var p := terrain.nearest_shore(near, 60.0)
	if p == Vector3.INF:
		return p
	var h := terrain.height_at(p.x, p.z)
	if h < 0.2 or h > 1.6 or terrain.normal_at(p.x, p.z).y < 0.8:
		return Vector3.INF
	return Vector3(p.x, h, p.z)


## A beach for crabs: a shore spot [param spacing] from other beaches and
## [param clear] from the villages' stores.
func _beach_spot(spacing: float, clear: float) -> Vector3:
	var p := _shore_spot(_rng.randf() < 0.4)
	if p == Vector3.INF:
		return p
	for beach in beaches:
		if is_instance_valid(beach) and Vector2(p.x - beach.position.x, p.z - beach.position.z).length() < spacing:
			return Vector3.INF
	for node in get_tree().get_nodes_in_group("settlements"):
		for store in (node as Settlement).stores:
			if Vector2(p.x - store.global_position.x, p.z - store.global_position.z).length() < clear:
				return Vector3.INF
	return p


func _near_group(group: StringName, p: Vector3, radius: float) -> bool:
	for node in get_tree().get_nodes_in_group(group):
		var n := node as Node3D
		if n and absf(n.global_position.x - p.x) < radius and absf(n.global_position.z - p.z) < radius \
				and Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length() < radius:
			return true
	return false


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
	for node in get_tree().get_nodes_in_group("critters"):
		var critter := node as Critter
		if critter and critter.is_on_foot() and Vector2(critter.global_position.x - point.x, critter.global_position.z - point.z).length() < reach:
			critter.frighten(point)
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
	var dens: Array = []
	for home in homes:
		if is_instance_valid(home) and not home.is_queued_for_deletion():
			dens.append({"kind": int(home.kind), "at": home.global_transform, "count": home.count(), "vacant": home.vacant_for})
	var fish: Array = []
	for shoal in shoals:
		if is_instance_valid(shoal) and not shoal.is_queued_for_deletion():
			fish.append(shoal.capture())
	return {"caves": out, "homeless": homeless, "homes": dens, "shoals": fish}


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
	for node in get_tree().get_nodes_in_group("critters"):
		node.queue_free()
	for home in homes:
		if is_instance_valid(home):
			home.queue_free()
	homes.clear()
	for entry: Dictionary in data.get("homes", []):
		var home := CritterHome.new()
		home.kind = int(entry.kind) as CritterHome.Kind
		(props if props else get_parent()).add_child(home)
		home.global_transform = entry.at
		home.vacant_for = float(entry.get("vacant", 0.0))
		homes.append(home)
		for _k: int in int(entry.get("count", 0)):
			spawn_critter(home)
	if not data.has("homes"):
		populate_critters()  # A game saved before roadmap 78.
	if data.has("shoals"):
		for shoal in shoals:
			if is_instance_valid(shoal):
				shoal.queue_free()
		shoals.clear()
		for entry: Dictionary in data.shoals:
			add_shoal(entry.at, int(entry.get("size", 80))).apply(entry)
	else:
		populate_shoals()  # A game saved before roadmap 79.
	spawn_scenery()


func _restore_bear(entry: Dictionary) -> Bear:
	var bear := Bear.new()
	bear.terrain = terrain
	(props if props else get_parent()).add_child(bear)
	bear.global_transform = entry.at
	bear.apply(entry)
	return bear
