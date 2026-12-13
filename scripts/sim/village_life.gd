class_name VillageLife
extends Node
## Villagers deciding for themselves (roadmap 52, Magpie's call; designed
## by Claude). Your jobless take up whatever work the village is shortest
## of; when it is short of nothing, the idle amuse themselves: someone
## drums or tells a story and the rest gather round, children play chase,
## and now and then someone wanders off to see what is over the hill. A
## gathering is a crowd in one place, and easy to frighten. See the
## design's "Village life".

## A show or a game: who is in it, where, and for how long.
class Gathering:
	extends RefCounted
	## SPECTACLE: a crowd round the torture pit or the arena, which runs it.
	enum Kind { DRUM, STORY, PLAY, SPECTACLE }
	var kind := Kind.DRUM
	var village: Settlement
	var spot := Vector3.ZERO
	## The drummer or storyteller (null for children at play).
	var performer: Villager
	var members: Array[Villager] = []
	var time_left := 0.0
	var sound: AudioStreamPlayer3D
	var laugh_in := 8.0
	## How far out the audience's first ring stands.
	var ring := 3.4
	## A spectacle's pit or arena, how far it draws a crowd from, and how
	## big a crowd.
	var source: Node3D
	var reach := 0.0
	var most := 0

	func is_show() -> bool:
		return kind == Kind.DRUM or kind == Kind.STORY

	## Where member [param index] of the audience stands: rings round the
	## performer (or the spectacle), as many deep as it takes.
	func slot(index: int) -> Vector3:
		var per := maxi(7, int(TAU * ring / 1.5))
		var row := floori(float(index) / per)
		var a := (index % per) * TAU / per + 0.4 + row * 0.25
		var r := ring + row * 1.4
		return spot + Vector3(cos(a) * r, 0.0, sin(a) * r)

	func living() -> Array[Villager]:
		var out: Array[Villager] = []
		for v in members:
			if is_instance_valid(v) and v.is_alive() and v.gathering == self:
				out.append(v)
		return out


static var current: VillageLife

var gatherings: Array[Gathering] = []

var _timer := 0.0
var _rng := RandomNumberGenerator.new()
## Village -> seconds until its next show may start.
var _show_wait := {}
## Village -> seconds until it next tells the feed about its idle.
var _news_wait := {}
## House -> the little fire by its door on a cold evening (roadmap 80).
var _door_fires := {}
## House -> the day its children were last called in.
var _called := {}


func _enter_tree() -> void:
	current = self
	if not Events.terror.is_connected(_on_terror):
		Events.terror.connect(_on_terror)


func _exit_tree() -> void:
	if current == self:
		current = null
	if Events.terror.is_connected(_on_terror):
		Events.terror.disconnect(_on_terror)
	for g in gatherings.duplicate():
		end(g)
	for fire: Node3D in _door_fires.values():
		if is_instance_valid(fire):
			fire.queue_free()
	_door_fires.clear()


func _ready() -> void:
	_rng.randomize()


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the gatherings by [param dt], and every LIFE_TICK looks over
## each village's idle.
func step(dt: float) -> void:
	for g in gatherings.duplicate():
		_tick_gathering(g, dt)
	for key in _show_wait.keys():
		_show_wait[key] -= dt
	for key in _news_wait.keys():
		_news_wait[key] -= dt
	_timer -= dt
	if _timer > 0.0:
		return
	_timer = Balance.LIFE_TICK
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village and not village.is_queued_for_deletion():
			look_over(village)


## The idle of [param village] find something to do.
func look_over(village: Settlement) -> void:
	if not village.good:
		_self_work(village)
	for g in gatherings:
		if g.village == village and g.kind == Gathering.Kind.SPECTACLE:
			_join_spectacle(g)
	_join_shows(village)
	_start_show(village)
	_start_play(village)
	_explore(village)
	day_shape(village)


# --- The day's shape (roadmap 80) ----------------------------------------

## Dawn at the well, a meal at midday, the doorstep at dusk.
func day_shape(village: Settlement) -> void:
	var sky := DayNight.current
	if sky == null:
		_tend_door_fires()
		return
	var day := sky.day()
	if not sky.is_night() and sky.is_night(-Balance.DAWN_HOURS):
		_to_the_well(village, day)
	var h := sky.hour()
	if h >= Balance.MEAL_START and h < Balance.MEAL_END:
		_midday_meal(village, day, sky)
	if sky.is_night(Balance.DUSK_HOURS) and not sky.is_night():
		_dusk(village, day)
	elif not sky.is_night():
		for v in village.villagers:
			if v.leisure == Villager.Leisure.SIT:
				v.end_leisure()  # Morning (or the sky dragged back): up and about.
	_tend_door_fires()


func _to_the_well(village: Settlement, day: int) -> void:
	var wells: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group("wells"):
		var well := node as Node3D
		if well and Settlement.owner_of(well) == village and not well.is_queued_for_deletion() and not (well is ConstructionSite):
			wells.append(well)
	if wells.is_empty():
		return
	var crowd := {}
	for v in village.villagers:
		if v.state == Villager.State.ROUTINE and v.routine == Villager.Routine.WELL and v.routine_at:
			crowd[v.routine_at] = int(crowd.get(v.routine_at, 0)) + 1
	for v in village.villagers.duplicate():
		if v.did_today(Villager.Routine.WELL, day) or v.state not in [Villager.State.IDLE, Villager.State.TO_WORK] or v.wants_sleep():
			continue
		var best: Node3D = null
		var near := Balance.WELL_REACH
		var land := village.terrain.landmass_at(v.global_position.x, v.global_position.z) if village.terrain else -1
		for well in wells:
			var d := well.global_position.distance_to(v.global_position)
			if d >= near or int(crowd.get(well, 0)) >= Balance.WELL_CROWD:
				continue
			if land >= 0 and village.terrain.landmass_at(well.global_position.x, well.global_position.z) != land:
				continue  # Over the water: not this morning.
			near = d
			best = well
		if best == null:
			continue
		# On their own side of the well, give or take: no walking round it.
		var a := atan2(v.global_position.z - best.global_position.z, v.global_position.x - best.global_position.x) + _rng.randf_range(-1.0, 1.0)
		var structure := Structure.of(best)
		var ring := (structure.reach() if structure else 1.5) + Balance.WELL_RING
		var spot := best.global_position + Vector3(cos(a), 0.0, sin(a)) * ring
		if v.begin_routine(Villager.Routine.WELL, best, spot, Balance.WELL_TIME * _rng.randf_range(0.8, 1.2), day):
			crowd[best] = int(crowd.get(best, 0)) + 1


## Jobs that don't stop for a meal: the army, the temple's, and the sick.
const NO_MEAL := [Jobs.Job.SOLDIER, Jobs.Job.WORSHIPPER, Jobs.Job.CELEBRANT, Jobs.Job.JAILER, Jobs.Job.HEALER]


func _midday_meal(village: Settlement, day: int, sky: DayNight) -> void:
	var store := village.storehouse
	if store == null or not is_instance_valid(store):
		return
	# In the store's shade: on its far side from the sun.
	var sun := sky.sun_direction()
	var shade := Vector3(-sun.x, 0.0, -sun.z)
	shade = shade.normalized() if shade.length() > 0.05 else Vector3.BACK
	var structure := Structure.of(store)
	var out := (structure.reach() if structure else 4.0) + Balance.MEAL_RING
	var k := 0
	for v in village.villagers.duplicate():
		if v.job == Jobs.Job.NONE or v.job in NO_MEAL or v.did_today(Villager.Routine.MEAL, day):
			continue
		if v.state not in [Villager.State.IDLE, Villager.State.TO_WORK, Villager.State.WORKING]:
			continue
		if v.global_position.distance_to(store.global_position) > Balance.MEAL_REACH:
			continue
		var a := (k % 7 - 3) * 0.32 + floorf(k / 7.0) * 0.16
		var spot := store.global_position + shade.rotated(Vector3.UP, a) * (out + floorf(k / 7.0) * 1.3)
		if v.begin_routine(Villager.Routine.MEAL, store, spot, Balance.MEAL_TIME * _rng.randf_range(0.9, 1.1), day):
			k += 1


func _dusk(village: Settlement, day: int) -> void:
	for v in village.villagers.duplicate():
		if not v.is_alive() or v.undead or not v.has_home() or v.home.is_queued_for_deletion():
			continue
		var house := v.home as House
		if house == null:
			continue
		# Children are called in by a grown-up of the house, once an evening.
		if v.is_child and v.state == Villager.State.IDLE and v.job == Jobs.Job.NONE and v.leisure != Villager.Leisure.SIT \
				and int(_called.get(house, -1)) != day:
			_call_in(village, house, day)
		if not at_leisure(v) or v.leisure in [Villager.Leisure.SIT, Villager.Leisure.PERFORM, Villager.Leisure.WATCH] \
				or (v.leisure == Villager.Leisure.PLAY and int(_called.get(house, -1)) != day):
			continue
		if not v.wants_sleep():
			v.begin_leisure(Villager.Leisure.SIT, null, _door_spot(house))


## Somebody of [param house] calls its children in for the night.
func _call_in(village: Settlement, house: House, day: int) -> void:
	var caller: Villager = null
	for r: Villager in house.residents:
		if is_instance_valid(r) and r.is_alive() and not r.is_child and not r.undead and not r.indoors \
				and r.global_position.distance_to(house.global_position) <= Balance.CALL_REACH:
			caller = r
			if r.is_woman():
				break  # Most often a mother.
	if caller == null:
		return
	_called[house] = day
	caller.say(&"call_home")
	caller.model().call_out()
	for r: Villager in house.residents:
		if is_instance_valid(r) and r.is_child and at_leisure(r) and r.leisure != Villager.Leisure.SIT:
			r.begin_leisure(Villager.Leisure.SIT, null, _door_spot(house))
	if not village.good and _news_wait.get(village, 0.0) <= 0.0 and _rng.randf() < 0.3:
		_news_wait[village] = 60.0
		village.say(Quips.called_in(caller.villager_name))


func _door_spot(house: House) -> Vector3:
	return house.door_point() + house.global_basis.x * _rng.randf_range(-Balance.DOOR_SPREAD, Balance.DOOR_SPREAD)


## A small fire by each door with someone sitting at it in the hungry
## season, and none anywhere else.
func _tend_door_fires() -> void:
	var cold := Seasons.current != null and Seasons.current.season() == Seasons.Season.HUNGRY
	var wanted := {}
	if cold:
		for node in get_tree().get_nodes_in_group("villagers"):
			var v := node as Villager
			if v and v.leisure == Villager.Leisure.SIT and v.has_home() and v.global_position.distance_to((v.home as Node3D).global_position) < 8.0:
				wanted[v.home] = true
	for house in _door_fires.keys():
		if not wanted.has(house) or not is_instance_valid(house):
			var fire: Node3D = _door_fires[house]
			if is_instance_valid(fire):
				fire.queue_free()
			_door_fires.erase(house)
	for house: House in wanted:
		if _door_fires.has(house):
			continue
		var fire := Node3D.new()
		fire.name = "DoorFire"
		var flames := Effects.flames(Vector3(0.6, 0.6, 0.6))
		fire.add_child(flames)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.62, 0.3)
		light.light_energy = 1.2
		light.omni_range = 5.0
		light.position = Vector3(0, 0.6, 0)
		fire.add_child(light)
		add_child(fire)
		var at := house.door_point() + house.global_basis.z * 1.3
		var village := Settlement.owner_of(house)
		if village and village.terrain:
			at.y = village.terrain.height_at(at.x, at.z)
		fire.global_position = at
		_door_fires[house] = fire


# --- Work ---------------------------------------------------------------

## Whether [param v] stands idle with no job and nothing else to do: free
## for work or play.
static func at_leisure(v: Villager) -> bool:
	if v == null or not v.is_alive() or v.is_held or v.state != Villager.State.IDLE or v.indoors:
		return false
	if v.job != Jobs.Job.NONE or v.broken or v.is_bedridden() or v.is_preacher() or v.missionary or v.settler or v.apprentice_to != null:
		return false
	return v.carrying == ""


## A housemate of [param child] with a trade to teach and no pupil yet, or
## null (roadmap 80).
static func teacher_for(child: Villager) -> Villager:
	if child.home == null or not is_instance_valid(child.home):
		return null
	for adult in child.home.residents:
		if adult != child and child._can_teach(adult) and (adult.pupil == null or not is_instance_valid(adult.pupil) or adult.pupil == child):
			return adult
	return null


## Your jobless, idle a while, take up what the village is shortest of.
func _self_work(village: Settlement) -> void:
	var want := {}
	var asked := false
	for v in village.villagers.duplicate():
		if not at_leisure(v) or v.undead or v.idle_for < Balance.SELF_WORK_DELAY:
			continue
		if v.leisure == Villager.Leisure.PERFORM:
			continue  # The show goes on.
		if v.is_child and not v.old_enough_to_forage():
			continue
		if not asked:
			want = pick_work(village)
			asked = true
		# The old and the nearly grown forage rather than stand about
		# (roadmap 80); the old take up anything the village is short of.
		if v.is_child:
			var teacher := teacher_for(v)
			if teacher:
				v.apprentice_with(teacher)  # Off to work at a parent's side.
				continue
		if v.is_child or (v.is_elder() and want.is_empty()):
			v.end_leisure()
			var center: Vector3 = village.storehouse.global_position if village.storehouse else v.global_position
			v.set_job(Jobs.Job.FORAGER, center)
			continue
		if want.is_empty():
			continue  # Short of nothing: the rest may amuse themselves.
		asked = false  # Taken: ask again for the next one.
		v.end_leisure()
		v.set_job(want.job, want.center, want.get("site"))
		if _news_wait.get(village, 0.0) <= 0.0:
			_news_wait[village] = 60.0
			village.say(Quips.took_up_work(v.villager_name, Jobs.job_name(want.job)))


## What [param village] is shortest of, as {job, center[, site]}, or {} if
## nothing.
static func pick_work(village: Settlement) -> Dictionary:
	var count := {}
	for v in village.villagers:
		if v.is_alive():
			count[v.job] = count.get(v.job, 0) + 1
	var home := village.storehouse.global_position if village.storehouse else Vector3.ZERO
	# The dead come first: every graveyard keeps a digger, and a second
	# while bodies are waiting.
	for node in village.get_tree().get_nodes_in_group("graveyards"):
		var yard := node as Graveyard
		if yard == null or yard.is_queued_for_deletion() or Settlement.owner_of(yard) != village:
			continue
		var diggers := yard.diggers()
		if diggers == 0 or (diggers < Balance.GRAVEYARD_DIGGERS and yard.nearest_body(yard.global_position) != null):
			return {"job": Jobs.Job.GRAVEDIGGER, "center": yard.global_position, "site": yard}
	var short := {"wood": 0, "stone": 0}
	for site in village.sites:
		if not is_instance_valid(site):
			continue
		var builders := 0
		for v in village.villagers:
			if v.is_alive() and v.job == Jobs.Job.BUILDER and v.work_target == site:
				builders += 1
		if builders == 0 and count.get(Jobs.Job.BUILDER, 0) < village.sites.size():
			return {"job": Jobs.Job.BUILDER, "center": site.global_position, "site": site}
		for kind: String in short:
			short[kind] += site.missing(kind)
	if short.wood > village.stock.get("wood", 0) and count.get(Jobs.Job.WOODCUTTER, 0) < 4:
		return {"job": Jobs.Job.WOODCUTTER, "center": home}
	if short.stone > village.stock.get("stone", 0) and count.get(Jobs.Job.QUARRIER, 0) < 4:
		return {"job": Jobs.Job.QUARRIER, "center": home}
	if village.stock.get("food", 0) < village.living_count() * Balance.SELF_FOOD_PER_HEAD:
		var fields: Array[Field] = []
		for child in village.get_children():
			if child is Field and not child.is_queued_for_deletion():
				fields.append(child)
		if count.get(Jobs.Job.FARMER, 0) < fields.size() * Balance.FIELD_WORKERS:
			var field := fields[count.get(Jobs.Job.FARMER, 0) % fields.size()]
			return {"job": Jobs.Job.FARMER, "center": field.global_position}
		for child in village.get_children():
			var lodge := child as HuntingLodge
			if lodge and not lodge.is_queued_for_deletion() and lodge.work_slots.count() < Balance.HUNTING_LODGE_HUNTERS:
				return {"job": Jobs.Job.HUNTER, "center": lodge.global_position, "site": lodge}
		var shore := village.shore_near(village.storehouse) if village.storehouse else Vector3.INF
		if shore != Vector3.INF and shore.distance_to(home) < 90.0:
			return {"job": Jobs.Job.FISHER, "center": shore}
		if count.get(Jobs.Job.FORAGER, 0) < 4:
			return {"job": Jobs.Job.FORAGER, "center": home}  # Nothing better: pick what grows.
	if village.stock.get("wood", 0) < Balance.SELF_WOOD_LOW and count.get(Jobs.Job.WOODCUTTER, 0) < 3:
		return {"job": Jobs.Job.WOODCUTTER, "center": home}
	if village.stock.get("stone", 0) < Balance.SELF_STONE_LOW and count.get(Jobs.Job.QUARRIER, 0) < 2:
		return {"job": Jobs.Job.QUARRIER, "center": home}
	return {}


# --- Shows --------------------------------------------------------------

func show_of(village: Settlement) -> Gathering:
	for g in gatherings:
		if g.village == village and g.is_show():
			return g
	return null


## Idle grown-ups with nothing on (not already in a show or a game).
func _free_adults(village: Settlement) -> Array[Villager]:
	var out: Array[Villager] = []
	for v in village.villagers:
		if at_leisure(v) and not v.is_child and not v.undead and v.leisure == Villager.Leisure.NONE and v.idle_for >= 3.0:
			out.append(v)
	return out


func _start_show(village: Settlement) -> void:
	if show_of(village) or _show_wait.get(village, 0.0) > 0.0 or village.storehouse == null:
		return
	var idle := _free_adults(village)
	if idle.size() < Balance.SHOW_MIN_PEOPLE:
		return
	var spot := _gathering_spot(village)
	if spot == Vector3.INF:
		return
	idle.sort_custom(func(a: Villager, b: Villager) -> bool: return a.global_position.distance_to(spot) < b.global_position.distance_to(spot))
	var performer := idle[0]
	for v in idle:
		if v.is_elder():
			performer = v  # The old tell the stories.
			break
	var g := Gathering.new()
	g.village = village
	g.spot = spot
	g.kind = Gathering.Kind.STORY if performer.is_elder() or _rng.randf() < 0.5 else Gathering.Kind.DRUM
	g.performer = performer
	g.time_left = Balance.SHOW_TIME
	g.laugh_in = _rng.randf_range(8.0, 14.0)
	gatherings.append(g)
	_show_wait[village] = Balance.SHOW_TIME + Balance.SHOW_COOLDOWN
	performer.begin_leisure(Villager.Leisure.PERFORM, g, spot)
	g.members.append(performer)
	g.sound = Sound.attach_loop(performer, &"hand_drum_loop" if g.kind == Gathering.Kind.DRUM else &"story_loop")
	_join_shows(village)
	if _news_wait.get(village, 0.0) <= 0.0:
		_news_wait[village] = 60.0
		village.say(Quips.show_started(performer.villager_name, g.kind == Gathering.Kind.DRUM))


## The idle within SHOW_REACH of a show go and watch it.
func _join_shows(village: Settlement) -> void:
	var g := show_of(village)
	if g == null:
		return
	var free := _free_adults(village)
	for v in free:
		if g.living().size() > Balance.SHOW_AUDIENCE:
			return
		if v.leisure != Villager.Leisure.NONE or v.global_position.distance_to(g.spot) > Balance.SHOW_REACH:
			continue
		g.members.append(v)
		v.begin_leisure(Villager.Leisure.WATCH, g, g.slot(g.members.size() - 2))
		# Friends come along and sit beside them (roadmap 80), from further off.
		for f in v.friends:
			if g.living().size() > Balance.SHOW_AUDIENCE:
				return
			if free.has(f) and f.leisure == Villager.Leisure.NONE and f.global_position.distance_to(g.spot) <= Balance.SHOW_REACH * 1.5:
				g.members.append(f)
				f.begin_leisure(Villager.Leisure.WATCH, g, g.slot(g.members.size() - 2))
	for v in village.villagers:
		if v.is_child and at_leisure(v) and v.leisure == Villager.Leisure.NONE and v.global_position.distance_to(g.spot) < 25.0 and g.living().size() <= Balance.SHOW_AUDIENCE:
			g.members.append(v)
			v.begin_leisure(Villager.Leisure.WATCH, g, g.slot(g.members.size() - 2))


## A crowd for [param source] (the torture pit, the arena): the idle grown-
## ups of [param village] within [param reach] metres come and stand round
## it, [param ring] metres out, at most [param most] of them, and more join
## as they come free, until the spectacle ends it with end().
func spectacle(village: Settlement, source: Node3D, ring: float, reach: float, most: int) -> Gathering:
	var g := Gathering.new()
	g.kind = Gathering.Kind.SPECTACLE
	g.village = village
	g.source = source
	g.spot = source.global_position
	g.ring = ring
	g.reach = reach
	g.most = most
	g.time_left = INF
	gatherings.append(g)
	_join_spectacle(g)
	return g


func _join_spectacle(g: Gathering) -> void:
	var free := _free_adults(g.village)
	free.sort_custom(func(a: Villager, b: Villager) -> bool: return a.global_position.distance_to(g.spot) < b.global_position.distance_to(g.spot))
	for v in free:
		if g.living().size() >= g.most:
			return
		if v.global_position.distance_to(g.spot) > g.reach:
			return
		g.members.append(v)
		v.begin_leisure(Villager.Leisure.WATCH, g, g.slot(g.members.size() - 1))


## Open ground near the village's store, on land, not inside anything.
func _gathering_spot(village: Settlement) -> Vector3:
	var store := village.storehouse
	var terrain := village.terrain
	if terrain == null:
		return store.global_position + Vector3(9.0, 0.0, 0.0)
	var nav := terrain.nav()
	for _try: int in 16:
		var a := _rng.randf() * TAU
		var p := store.global_position + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(9.0, 16.0)
		if terrain.height_at(p.x, p.z) < 0.5:
			continue
		if nav and not nav.is_walkable(nav.cell_of(p)):
			continue
		p.y = terrain.height_at(p.x, p.z)
		return p
	return Vector3.INF


# --- Children -----------------------------------------------------------

func _start_play(village: Settlement) -> void:
	var free: Array[Villager] = []
	for v in village.villagers:
		if v.is_child and at_leisure(v) and v.leisure == Villager.Leisure.NONE and v.play_rest <= 0.0:
			free.append(v)
	while free.size() >= 2:
		var first: Villager = free.pop_back()
		var group: Array[Villager] = [first]
		for other in free.duplicate():
			if other.global_position.distance_to(first.global_position) < Balance.PLAY_REACH:
				group.append(other)
				free.erase(other)
		if group.size() < 2:
			continue
		var middle := Vector3.ZERO
		for v in group:
			middle += v.global_position
		middle /= group.size()
		var g := Gathering.new()
		g.kind = Gathering.Kind.PLAY
		g.village = village
		g.spot = middle
		g.time_left = Balance.PLAY_TIME * _rng.randf_range(0.8, 1.2)
		gatherings.append(g)
		for v in group:
			g.members.append(v)
			v.begin_leisure(Villager.Leisure.PLAY, g, middle)
		g.sound = Sound.attach_loop(group[0], &"children_loop")


# --- Explorers ----------------------------------------------------------

func _explore(village: Settlement) -> void:
	for v in _free_adults(village):
		if _rng.randf() >= Balance.EXPLORE_CHANCE:
			continue
		var to := explore_point(village, v)
		if to == Vector3.INF:
			continue
		v.begin_leisure(Villager.Leisure.EXPLORE, null, to)
		if _news_wait.get(village, 0.0) <= 0.0:
			_news_wait[village] = 90.0
			village.say(Quips.gone_exploring(v.villager_name))
		return  # One at a time.


## Somewhere past the edge of [param village]'s influence, out from
## [param v], on dry ground.
func explore_point(village: Settlement, v: Villager) -> Vector3:
	var terrain := village.terrain
	var middle := village.storehouse.global_position if village.storehouse else v.global_position
	var out := Vector3(v.global_position.x - middle.x, 0.0, v.global_position.z - middle.z)
	var base := atan2(out.z, out.x) if out.length() > 1.0 else _rng.randf() * TAU
	for _try: int in 12:
		var a := base + _rng.randf_range(-1.2, 1.2)
		var dir := Vector3(cos(a), 0.0, sin(a))
		# Walk out until past the influence, then on a little further.
		var reach := 20.0
		while reach < 250.0 and village.in_influence(middle + dir * reach):
			reach += 10.0
		var p := middle + dir * (reach + _rng.randf_range(Balance.EXPLORE_MIN, Balance.EXPLORE_MAX))
		if terrain == null:
			return p
		if not terrain.is_inside(p.x, p.z) or terrain.height_at(p.x, p.z) < 0.6:
			continue
		var nav := terrain.nav()
		if nav and not nav.is_walkable(nav.cell_of(p)):
			continue
		p.y = terrain.height_at(p.x, p.z)
		return p
	return Vector3.INF


## An explorer is home: now and then with something to eat.
func explorer_back(v: Villager) -> void:
	if v.settlement and _rng.randf() < Balance.EXPLORE_FIND:
		v.settlement.add_resource("food", Balance.EXPLORE_FOOD)
		if _news_wait.get(v.settlement, 0.0) <= 0.0:
			_news_wait[v.settlement] = 90.0
			v.settlement.say(Quips.explorer_found(v.villager_name))


# --- Running gatherings -------------------------------------------------

func _tick_gathering(g: Gathering, dt: float) -> void:
	if g.kind == Gathering.Kind.SPECTACLE:
		if g.source == null or not is_instance_valid(g.source) or g.source.is_queued_for_deletion():
			end(g)
		return  # The pit or the arena ends it.
	g.time_left -= dt
	if g.is_show():
		if g.performer == null or not is_instance_valid(g.performer) or not g.performer.is_alive() or g.performer.gathering != g:
			end(g)
			return
		if g.performer.is_performing():
			g.laugh_in -= dt
			if g.laugh_in <= 0.0:
				g.laugh_in = _rng.randf_range(9.0, 16.0)
				if g.living().size() > 2:
					if g.kind == Gathering.Kind.STORY:
						Sound.play(&"laugh", g.spot)
					for v in g.living():
						if v != g.performer:
							v.cheer()
	elif g.living().size() < 2:
		end(g)
		return
	if g.time_left <= 0.0:
		end(g)


## Ends [param g]: everyone in it goes back to whatever they were doing.
func end(g: Gathering) -> void:
	gatherings.erase(g)
	if g.sound and is_instance_valid(g.sound):
		g.sound.queue_free()
	g.sound = null
	for v in g.members:
		if is_instance_valid(v) and v.gathering == g:
			v.end_leisure()


## A fright near a gathering breaks it up.
func _on_terror(point: Vector3, amount: float, radius: float, _signed: bool) -> void:
	if amount < Balance.SHOW_BREAK_FEAR:
		return
	for g in gatherings.duplicate():
		if g.kind == Gathering.Kind.SPECTACLE:
			continue  # They came to be frightened.
		if Vector2(g.spot.x - point.x, g.spot.z - point.z).length() < radius + 6.0:
			end(g)
