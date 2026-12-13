class_name IslandEvents
extends Node
## Island events (roadmap 73; designed by Claude): things that happen to the
## island unbidden. The first comes EVENT_FIRST seconds in, then one every
## EVENT_GAP_MIN to EVENT_GAP_MAX seconds after the last has ended, never
## two at once and never the same kind twice running:
## - castaways washed up by a village, theirs once they walk in, the god's
##   until then (and worth more on the altar, since nobody misses them);
## - a comet for a day, frightening the god's people and awing the good;
## - locusts on a village's fields, which the good blame on the god;
## - a trader's canoe below the god's store, offering one swap, which the
##   god can sink for its whole cargo (and no trader ever comes again);
## - a plague ship drifting in, to be sunk or let land.
## Events under way aren't saved; whether the traders have given up on the
## island is.

enum Kind { CASTAWAYS, COMET, LOCUSTS, TRADER, PLAGUE_SHIP }

const GOODS := ["wood", "stone", "food"]

static var current: IslandEvents

## The event under way, or -1.
var active := -1
var last := -1
## Whether a trader was sunk: none ever comes again ("word gets round").
var trader_banned := false
## Seconds until the next event may start (counts down only when none is
## under way).
var wait := Balance.EVENT_FIRST
## How long the comet still hangs in the sky.
var comet_left := 0.0
var trader: EventBoat
var plague_ship: EventBoat
var swarm: LocustSwarm
## The trader's terms: {"village", "take", "give"}.
var terms := {}
## Castaways and plague-ship strangers on their way to a village:
## {"v": Villager, "left": seconds before they join wherever they are}.
var strangers: Array[Dictionary] = []
## Wrecks on the beaches: node -> seconds left.
var wrecks := {}
## Every event boat still afloat (or sinking): IslandEvents moves them.
var boats: Array[EventBoat] = []
var _event_village: Settlement
var _joined: Array[String] = []
var _trader_wait := 0.0
var _plague_landed := false
var _rng := RandomNumberGenerator.new()


func _enter_tree() -> void:
	current = self
	_rng.randomize()


func _exit_tree() -> void:
	if current == self:
		current = null
	if DayNight.current:
		DayNight.current.comet = 0.0


func _physics_process(delta: float) -> void:
	step(delta)


func capture() -> Dictionary:
	return {"trader_banned": trader_banned}


func restore(data: Dictionary) -> void:
	trader_banned = bool(data.get("trader_banned", false))


func step(dt: float) -> void:
	for k: int in range(boats.size() - 1, -1, -1):
		var boat := boats[k]
		if not is_instance_valid(boat) or boat.is_queued_for_deletion():
			boats.remove_at(k)
		elif not (wrecks.has(boat)):
			boat.step(dt)
	_tend_wrecks(dt)
	_tend_strangers(dt)
	match active:
		Kind.COMET:
			_tend_comet(dt)
		Kind.LOCUSTS:
			if not is_instance_valid(swarm) or swarm.dead:
				_end()
		Kind.TRADER:
			_tend_trader(dt)
		Kind.PLAGUE_SHIP:
			_tend_plague_ship()
		Kind.CASTAWAYS:
			if strangers.is_empty():
				_end()
	if active != -1:
		return
	wait -= dt
	if wait > 0.0:
		return
	var kinds := possible()
	kinds.erase(last)
	if kinds.is_empty():
		wait = Balance.EVENT_GAP_MIN * 0.25
		return
	if not start(kinds[_rng.randi() % kinds.size()]):
		wait = Balance.EVENT_GAP_MIN * 0.25


## The kinds of event that could happen now.
func possible() -> Array:
	var out: Array = []
	if not _shore_villages().is_empty():
		out.append(Kind.CASTAWAYS)
		out.append(Kind.PLAGUE_SHIP)
	if DayNight.current:
		out.append(Kind.COMET)
	if not get_tree().get_nodes_in_group("fields").is_empty():
		out.append(Kind.LOCUSTS)
	var home := Settlement.player
	if not trader_banned and home and is_instance_valid(home) and home.storehouse and _shore_of(home) != Vector3.INF:
		out.append(Kind.TRADER)
	return out


## Starts [param kind] now, at [param village] where it matters (chosen as
## the event chooses when null). Returns whether it could.
func start(kind: Kind, village: Settlement = null) -> bool:
	var ok := false
	match kind:
		Kind.CASTAWAYS:
			ok = _castaways(village)
		Kind.COMET:
			ok = _comet()
		Kind.LOCUSTS:
			ok = _locusts(village)
		Kind.TRADER:
			ok = _trader(village if village else Settlement.player)
		Kind.PLAGUE_SHIP:
			ok = _plague_ship(village)
	if ok:
		active = kind
		last = kind
	return ok


func _end() -> void:
	active = -1
	wait = _rng.randf_range(Balance.EVENT_GAP_MIN, Balance.EVENT_GAP_MAX)
	_event_village = null


# --- Castaways --------------------------------------------------------------

func _castaways(village: Settlement) -> bool:
	village = village if village else _pick_shore_village()
	if village == null:
		return false
	var shore := _shore_of(village)
	if shore == Vector3.INF:
		return false
	_event_village = village
	var out := _outward(village, shore)
	var wreck := make_wreck_visual()
	wreck.position = shore
	wreck.rotation.y = atan2(-out.x, -out.z) + _rng.randf_range(-0.6, 0.6)
	add_child(wreck)
	wreck.add_to_group("wrecks")
	wrecks[wreck] = Balance.EVENT_WRECK_TIME
	var count := _rng.randi_range(Balance.EVENT_CASTAWAYS_MIN, Balance.EVENT_CASTAWAYS_MAX)
	var landed := 0
	for k: int in count:
		var a := TAU * float(k) / float(count) + _rng.randf_range(-0.3, 0.3)
		var at := shore - out * 2.5 + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(1.2, 2.6)
		var v := _stranger(village, at)
		if v == null:
			continue
		v.begin_routine(Villager.Routine.DAZED, wreck, at, Balance.EVENT_DAZED_TIME, -1)
		landed += 1
	if landed == 0:
		return false
	Sound.play(&"capsize", shore)
	Settlement.tell(village, Quips.castaways_ashore(landed, name_of(village)))
	return true


## A stranger come out of the sea at [param at], bound for [param village].
func _stranger(village: Settlement, at: Vector3) -> Villager:
	if village.terrain:
		at.y = village.terrain.height_at(at.x, at.z)
	var v := village.spawn_villager(at, Jobs.Job.NONE, Names.pick(_rng))
	if v == null:
		return null
	v.stranger = true
	strangers.append({"v": v, "left": Balance.EVENT_ARRIVE_TIME})
	return v


func _tend_strangers(dt: float) -> void:
	for k: int in range(strangers.size() - 1, -1, -1):
		var entry: Dictionary = strangers[k]
		var v: Villager = entry.v
		if not is_instance_valid(v) or not v.is_alive():
			strangers.remove_at(k)
			if is_instance_valid(v) and v.stranger:
				Events.say(Quips.castaway_spent(v.villager_name))
			continue
		if v.is_held or v.state in [Villager.State.HELD, Villager.State.AIRBORNE, Villager.State.OFFERED]:
			continue  # The god's for now.
		entry.left = float(entry.left) - dt
		var village := v.settlement
		if village == null or not is_instance_valid(village):
			strangers.remove_at(k)
			v.stranger = false
			continue
		var dazed := v.state == Villager.State.ROUTINE and v.routine == Villager.Routine.DAZED
		if not dazed and (village.in_influence(v.global_position) or float(entry.left) <= 0.0):
			_join(v)
			strangers.remove_at(k)
			continue
		if not dazed and v.routine == Villager.Routine.NONE and village.storehouse:
			var store := village.storehouse
			v.begin_routine(Villager.Routine.ARRIVE, store, store.global_position + store.global_transform.basis.z * 6.0, 1.0, -1)
	if not _joined.is_empty() and (strangers.is_empty() or _joined.size() >= 4):
		var where := name_of(_event_village) if _event_village and is_instance_valid(_event_village) else "the village"
		Events.say(Quips.castaways_joined(_joined, where))
		_joined.clear()


## [param v] has reached their village (or been set down in one): no longer
## a stranger, and frightened by what they've found.
func _join(v: Villager) -> void:
	v.stranger = false
	if v.routine == Villager.Routine.ARRIVE:
		v.end_routine()
	v.add_fear(Balance.EVENT_CASTAWAY_FEAR)
	if not v.settlement.good:
		_joined.append(v.villager_name)
	if v.settlement.terrain:
		v.settlement.assign_homes()


func _tend_wrecks(dt: float) -> void:
	for wreck: Node3D in wrecks.keys():
		if not is_instance_valid(wreck):
			wrecks.erase(wreck)
			continue
		wrecks[wreck] = float(wrecks[wreck]) - dt
		if float(wrecks[wreck]) <= 0.0:
			wrecks.erase(wreck)
			wreck.queue_free()


# --- The comet --------------------------------------------------------------

func _comet() -> bool:
	if DayNight.current == null:
		return false
	comet_left = Balance.DAY_LENGTH
	Events.say(Quips.comet_rises())
	Chronicle.note(Quips.comet_chronicle(), 2.0)
	Sound.play(&"blood_moon", Vector3.INF, -6.0)
	return true


func _tend_comet(dt: float) -> void:
	comet_left -= dt
	if DayNight.current:
		var shown := clampf(minf(Balance.DAY_LENGTH - comet_left, comet_left) / 20.0, 0.0, 1.0)
		DayNight.current.comet = shown
		DayNight.current.comet_age = 1.0 - comet_left / Balance.DAY_LENGTH
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village == null:
			continue
		if village.good and not village.is_converted:
			village.awe_from_sight(Balance.EVENT_COMET_AWE * dt, village.adult_count() + village.child_count())
			continue
		for v in village.villagers:
			if v.is_alive() and not v.undead:
				v.add_fear(Balance.EVENT_COMET_FEAR * dt)
	if comet_left <= 0.0:
		if DayNight.current:
			DayNight.current.comet = 0.0
		Events.say(Quips.comet_sets())
		_end()


# --- Locusts ---------------------------------------------------------------

func _locusts(village: Settlement) -> bool:
	var fields: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group("fields"):
		var f := node as Node3D
		if f == null or f.is_queued_for_deletion():
			continue
		if village and Settlement.owner_of(f) != village:
			continue
		fields.append(f)
	if fields.is_empty():
		return false
	# Weighted by fields: every field an equal chance.
	var field := fields[_rng.randi() % fields.size()]
	var owner := Settlement.owner_of(field)
	var terrain: Terrain = owner.terrain if owner else (Settlement.player.terrain if Settlement.player else null)
	swarm = LocustSwarm.create(field.global_position, terrain, _rng.randi())
	swarm.signed = true  # The good villages blame you anyway.
	if get_parent():
		get_parent().add_child(swarm)
	else:
		add_child(swarm)
	_event_village = owner
	Events.say(Quips.locusts_unbidden(name_of(owner) if owner else "the island"))
	return true


# --- The trader ------------------------------------------------------------

func _trader(village: Settlement) -> bool:
	if trader_banned or village == null or not is_instance_valid(village) or village.storehouse == null:
		return false
	var shore := _shore_of(village)
	if shore == Vector3.INF:
		return false
	var ranked := GOODS.duplicate()
	ranked.sort_custom(func(a: String, b: String) -> bool: return int(village.stock.get(a, 0)) > int(village.stock.get(b, 0)))
	terms = {"village": village, "take": ranked[0], "give": ranked[-1]}
	trader = _boat(EventBoat.Kind.TRADER, village, shore, Balance.EVENT_TRADER_SAIL)
	trader.sunk.connect(_on_trader_sunk)
	_trader_wait = Balance.EVENT_TRADER_WAIT
	_event_village = village
	village.say(Quips.trader_arrives(Balance.EVENT_TRADE_TAKE, terms.take, Balance.EVENT_TRADE_GIVE, terms.give))
	return true


func _tend_trader(dt: float) -> void:
	if not is_instance_valid(trader):
		_end()
		return
	if trader.is_sunk or trader.leaving or not trader.arrived():
		return
	_trader_wait -= dt
	if _trader_wait > 0.0:
		return
	var village: Settlement = terms.get("village")
	if village and is_instance_valid(village):
		if village.take_all(terms.take, Balance.EVENT_TRADE_TAKE):
			village.add_resource(terms.give, Balance.EVENT_TRADE_GIVE)
			village.say(Quips.trader_traded(Balance.EVENT_TRADE_TAKE, terms.take, Balance.EVENT_TRADE_GIVE, terms.give))
		else:
			village.say(Quips.trader_short(terms.take))
	trader.sail_away(trader.from, Balance.EVENT_TRADER_SAIL)


func _on_trader_sunk() -> void:
	if trader_banned:
		return
	trader_banned = true
	var village: Settlement = terms.get("village")
	if village and is_instance_valid(village):
		for kind: String in [terms.take, terms.give]:
			village.add_resource(kind, Balance.EVENT_TRADE_WRECK)
		Events.say(Quips.trader_sunk(Balance.EVENT_TRADE_WRECK))
	Chronicle.note(Quips.trader_sunk(Balance.EVENT_TRADE_WRECK), 1.0)


# --- The plague ship --------------------------------------------------------

func _plague_ship(village: Settlement) -> bool:
	village = village if village else _pick_shore_village()
	if village == null:
		return false
	var shore := _shore_of(village)
	if shore == Vector3.INF:
		return false
	plague_ship = _boat(EventBoat.Kind.PLAGUE, village, shore, Balance.EVENT_PLAGUE_DRIFT)
	plague_ship.sunk.connect(func() -> void: Events.say(Quips.plague_ship_sunk()))
	_plague_landed = false
	_event_village = village
	Events.say(Quips.plague_ship_sighted(name_of(village)))
	return true


func _tend_plague_ship() -> void:
	if not is_instance_valid(plague_ship) or plague_ship.is_sunk:
		if strangers.is_empty() or not _plague_landed:
			_end()
		return
	if _plague_landed:
		if strangers.is_empty():
			wrecks[plague_ship] = Balance.EVENT_WRECK_TIME * 0.5  # It lies there, empty.
			plague_ship = null
			_end()
		return
	if not plague_ship.arrived():
		return
	_plague_landed = true
	plague_ship.remove_from_group("event_boats")  # Beached: nothing left to sink.
	var village := _event_village
	if village == null or not is_instance_valid(village):
		return
	var shore := _shore_of(village)
	var out := _outward(village, shore)
	for k: int in Balance.EVENT_PLAGUE_SICK:
		var at := shore - out * 2.0 + Vector3(_rng.randf_range(-2.0, 2.0), 0.0, _rng.randf_range(-2.0, 2.0))
		var v := _stranger(village, at)
		if v and Pestilence.current and Pestilence.current.infect(v):
			v.health_time = 1.0  # Sick already; it shows as soon as they're up the beach.
	Events.say(Quips.plague_ship_landed(name_of(village)))


# --- Beaches and boats ------------------------------------------------------

## What the feed calls [param village]: its name, or "your village".
static func name_of(village: Settlement) -> String:
	if village and village.village_name != "":
		return village.village_name
	return "your village" if village == Settlement.player else "a village"


## The beach nearest [param village]'s store, or INF if none is in reach.
func _shore_of(village: Settlement) -> Vector3:
	if village == null or village.storehouse == null or village.terrain == null:
		return Vector3.INF
	return village.terrain.nearest_shore(village.storehouse.global_position, Balance.EVENT_SHORE_REACH)


## Which way is out to sea from [param shore], for [param village].
func _outward(village: Settlement, shore: Vector3) -> Vector3:
	var from := village.storehouse.global_position if village.storehouse else Vector3.ZERO
	var out := Vector3(shore.x - from.x, 0.0, shore.z - from.z)
	return out.normalized() if out.length() > 0.5 else Vector3.FORWARD


func _shore_villages() -> Array[Settlement]:
	var out: Array[Settlement] = []
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village and not village.is_queued_for_deletion() and _shore_of(village) != Vector3.INF:
			out.append(village)
	return out


## A village by the sea: the god's twice as often as any other.
func _pick_shore_village() -> Settlement:
	var pool := _shore_villages()
	if pool.is_empty():
		return null
	var total := 0.0
	for village in pool:
		total += _weight(village)
	var roll := _rng.randf() * total
	for village in pool:
		roll -= _weight(village)
		if roll <= 0.0:
			return village
	return pool[-1]


func _weight(village: Settlement) -> float:
	return 1.0 if village.good and not village.is_converted else Balance.EVENT_OWN_WEIGHT


## A boat coming in from offshore to the water off [param shore] below
## [param village], taking [param seconds].
func _boat(kind: EventBoat.Kind, village: Settlement, shore: Vector3, seconds: float) -> EventBoat:
	var out := _outward(village, shore)
	var dest := shore + out * 5.0
	if village.terrain:
		var water := village.terrain.sea_grid().nearest_water(dest)
		if water != Vector3.INF:
			dest = water
	var boat := EventBoat.create(kind, dest + out * Balance.EVENT_OFFSHORE, dest, seconds)
	boat.set_physics_process(false)  # Moved by step(), here.
	add_child(boat)
	boats.append(boat)
	return boat


# --- Look ---------------------------------------------------------------

## The artist's wreck (WI-87), or a placeholder: a dugout broken in two on
## the sand, a snapped mast, a torn sail and a scatter of planks.
static func make_wreck_visual() -> Node3D:
	var custom := Assets.instance_or_null(Assets.WRECK)
	if custom:
		return custom
	var root := Node3D.new()
	var hull := VillageStyle.material(Color(0.30, 0.21, 0.14))
	var wet := VillageStyle.material(Color(0.20, 0.15, 0.11))
	var cloth := VillageStyle.material(Color(0.66, 0.55, 0.38)).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k: int in 2:
		var half := CapsuleMesh.new()
		half.radius = 0.62
		half.height = 3.2
		var h := VillageStyle._add(root, half, Vector3(0.5 - k * 1.1, 0.15, -1.3 + k * 2.7), hull if k == 0 else wet, Vector3(1.0, 0.5, 1.0))
		h.rotation = Vector3(PI * 0.5, 0.35 - k * 0.6, 0.5 - k * 1.1)
	var mast := CylinderMesh.new()
	mast.top_radius = 0.06
	mast.bottom_radius = 0.08
	mast.height = 2.6
	var m := VillageStyle._add(root, mast, Vector3(1.4, 0.12, 0.6), wet)
	m.rotation.z = PI * 0.5
	var sail := QuadMesh.new()
	sail.size = Vector2(1.9, 1.2)
	var s := VillageStyle._add(root, sail, Vector3(-0.8, 0.06, 1.6), cloth)
	s.rotation = Vector3(-PI * 0.5, 0.4, 0.0)
	for k: int in 5:
		var plank := BoxMesh.new()
		plank.size = Vector3(0.22, 0.06, 1.0 + 0.2 * (k % 3))
		var p := VillageStyle._add(root, plank, Vector3(-2.0 + k * 0.9, 0.04, -2.2 + (k % 2) * 4.0), wet)
		p.rotation.y = k * 1.3
	return root
