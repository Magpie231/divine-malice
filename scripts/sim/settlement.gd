class_name Settlement
extends Node3D
## One village: its storehouse, its stock of goods, its buildings, the
## construction sites the player has placed, and its people. It also runs
## the village's life: meals from the store, homes, births and growing up,
## and keeps the god's belief and the reach of its influence.
##
## The player's village is [member Settlement.player]. A [member good]
## village belongs to a rival good god: its people are devoted to their
## god, and what they see of yours builds awe. When awe overtakes
## devotion, or nobody is left, the player's village absorbs it.

signal stock_changed(kind: String, total: int)
signal villager_died(villager: Villager, cause: String)
signal building_finished(building: Node3D)
signal villager_born(villager: Villager)
## The area of influence grew or shrank.
signal influence_changed
## A rival village went over to the player (sent by the rival).
signal converted(by: Settlement)

## Gap kept between footprints (metres), so there is room to walk.
const BUILDING_GAP := 1.5
## Seconds between checks that everyone has a home.
const HOUSING_INTERVAL := 2.0

@export var terrain: Terrain

## The player's village, while there is one.
static var player: Settlement

## The first store; [member stores] holds every one, the villages it has
## absorbed included.
var storehouse: Storehouse
var stores: Array[Storehouse] = []
## Whether this village belongs to a good god.
var good := false
var village_name := ""
## A good village's love for its own god, from 0 to 1. Worship raises it.
var devotion := 0.0
## How much the evil god's displays have impressed a good village.
var awe := 0.0
var _fire_timer := 0.0
## Seconds until friendships are next looked over (roadmap 80).
var _friend_timer := 0.0
var _guard_timer := 0.0
var _quarantine_quiet := 0.0
var _rioting := false
var _riot_quiet := 0.0
## Trades whose workers died, waiting for someone to take them up.
var _vacancies: Array[Dictionary] = []
var _tryst_quiet := 0.0
var _rally_quiet := INF
## Set once a good village has been absorbed; it is an empty husk after.
var is_converted := false
## The good god watching over this village, if any (a [GoodGod]).
var guardian: Node
var stock := {"wood": 0, "stone": 0, "food": 0}
var villagers: Array[Villager] = []
var buildings: Array[Node3D] = []
var sites: Array[ConstructionSite] = []
## The god's mana, spent on miracles.
var belief := 0.0
## Souls the god has harvested (see Souls): a currency apart from belief,
## for the miracles paid in souls.
var souls := 0
## The names of the last souls banked, newest last: the soul host's shades
## come back as them.
var soul_names: Array[String] = []
## Seconds left of a Feast of Fear's afterglow: fear turns to despair more
## slowly (see Ceremony).
var feast_time := 0.0
## Seconds left of working harder after the god punished a petitioner
## (roadmap 72).
var cowed_time := 0.0
## A Blood Night is on: until dawn every death inside the influence feeds
## the god and every soul on the island is dragged to the temple.
var blood_night := false

var _footprints := {}  # building or site -> Rect2
var _exit_callbacks := {}  # building or villager -> Callable on tree_exiting
var _last_shortage := {}  # resource -> msec
var _housing_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _terrified := false
var _despairing := false
## Whether a good village's hope has given out (-1 not yet known), and when
## it last said that awe alone wasn't enough.
var _hope_broken := -1
var _hope_holds_said := -INF
## Whether the player's own people have been told of a kinder god.
var _heard_of_hope := false


func _enter_tree() -> void:
	add_to_group("settlements")
	if good:
		add_to_group("rivals")
	elif player == null or not is_instance_valid(player):
		player = self


func _exit_tree() -> void:
	if player == self:
		player = null


func _ready() -> void:
	Events.terror.connect(terrify)
	if good and devotion <= 0.0:
		devotion = Balance.DEVOTION_START


func _physics_process(delta: float) -> void:
	simulate_life(delta)


## Meals, growing up, homes and births, advanced by [param delta] seconds.
func simulate_life(delta: float) -> void:
	feast_time = maxf(feast_time - delta, 0.0)
	cowed_time = maxf(cowed_time - delta, 0.0)
	if blood_night and DayNight.current and not DayNight.current.is_night():
		blood_night = false
		say(Quips.blood_night_ends())
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = 1.0
		fight_fires()
		bury_the_dead()
		grow_tenements()
		repair_buildings()
		visit_graves()
		despair_acts(1.0)
		freeze(1.0)
		if not _vacancies.is_empty():
			fill_vacancies()
	_friend_timer -= delta
	if _friend_timer <= 0.0:
		_friend_timer = Balance.FRIEND_TICK
		Friendship.tick(self, Balance.FRIEND_TICK, _rng)
	_rally_quiet += delta
	_tryst_quiet -= delta
	_quarantine_quiet -= delta
	_guard_timer -= delta
	if _guard_timer <= 0.0 and guardian == null:
		# A good village's god does this itself, and has its own things to say.
		_guard_timer = 0.5
		var intruders := armed_intruders()
		_watch_alarm(intruders)
		if not intruders.is_empty():
			if call_to_arms(intruders) > 0 and _rally_quiet > 30.0:
				say(Quips.soldiers_rally())
				if not good:
					Sound.play(&"war_drum")
			_rally_quiet = 0.0
		scatter_from_raiders()
	for villager in villagers.duplicate():
		if not is_instance_valid(villager) or not villager.is_alive():
			continue
		if villager.undead:
			# No meals, no feelings: just the slow business of falling apart.
			var rot := Corruption.current.at(villager.global_position) if Corruption.current else 0.0
			if villager.is_dread():
				continue  # Bound by the arena: it doesn't rot.
			villager.undead_time -= delta * (1.0 - rot * Balance.CORRUPT_UNDEAD_SLOWER)
			if villager.undead_time <= 0.0:
				villager.die("decayed")
			else:
				villager.haunt(delta)
			continue
		if not villager.is_asleep():
			_feed(villager, delta)  # Nobody gets hungry in their sleep.
		_feel(villager, delta)
		var was_elder: bool = villager.is_elder()
		villager.age += delta
		if villager.is_child:
			if villager.age >= Balance.CHILD_GROWTH_TIME:
				villager.grow_up()
				say(Quips.grown_up(villager.villager_name))
		elif villager.age >= villager.lifespan:
			villager.die("old age")
			continue
		elif not was_elder and villager.is_elder():
			villager.refresh_look()
			say(Quips.grown_old(villager.villager_name))
	_housing_timer -= delta
	if _housing_timer <= 0.0:
		_housing_timer = HOUSING_INTERVAL
		assign_homes()
	for house in houses():
		_breed(house, delta)
	add_belief(float(adult_count()) * Balance.BELIEF_PASSIVE * delta)
	_report_mood()
	if good:
		_keep_faith(delta)


# --- Defence --------------------------------------------------------------

## Everyone else's soldiers and raiders on this village's land.
func armed_intruders() -> Array[Villager]:
	var out: Array[Villager] = []
	if not is_inside_tree():
		return out
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and (v.is_armed_intruder_in(self) or sighted_from_watch(v)):
			out.append(v)
	return out


## Whether one of the village's manned watchtowers sees [param v], another
## village's soldier or raider, coming.
func sighted_from_watch(v: Villager) -> bool:
	if v.settlement == self or v.settlement == null or not v.is_alive() or v.is_held:
		return false
	if not v.is_armed_soldier() and not v.is_raiding():
		return false
	if good and v.settlement.good:
		return false
	for building in buildings:
		if building is Watchtower and is_instance_valid(building) and (building as Watchtower).sees(v.global_position):
			return true
	return false


## A watchman who sees [param intruders] coming before they reach the
## village's land cries out (each tower now and then at most).
func _watch_alarm(intruders: Array[Villager]) -> void:
	if Spies.current and Spies.current.gate_open(self):
		return  # The watch was told it was nothing.
	for v in intruders:
		if in_influence(v.global_position):
			continue
		for building in buildings:
			var tower := building as Watchtower
			if tower and is_instance_valid(tower) and tower.sees(v.global_position):
				tower.sound_alarm()
				return


## Sends every soldier at home (not already out raiding or fighting) after
## the nearest armed intruder on the village's land (all of them, unless
## [param intruders] is given). Returns how many went.
func call_to_arms(intruders: Array[Villager] = []) -> int:
	if intruders.is_empty():
		intruders = armed_intruders()
	if intruders.is_empty():
		return 0
	var sent := 0
	for soldier in villagers:
		if soldier.job not in [Jobs.Job.SOLDIER, Jobs.Job.HUNTER] or not soldier.is_alive() or soldier.is_raiding() or soldier.is_held:
			continue
		if soldier.job == Jobs.Job.HUNTER and not in_influence(soldier.global_position):
			continue  # Out on the hunt, too far to hear.
		if soldier.is_on_watch():
			continue  # They shoot from up there.
		var nearest := intruders[0]
		for v in intruders:
			if _flat_distance(v.global_position, soldier.global_position) < _flat_distance(nearest.global_position, soldier.global_position):
				nearest = v
		if soldier.defend(nearest.global_position):
			sent += 1
	return sent


## The village's people run from any raider near them (its soldiers stand
## their ground). Returns how many ran.
func scatter_from_raiders() -> int:
	if not is_inside_tree():
		return 0
	var raiders: Array[Villager] = []
	for node in get_tree().get_nodes_in_group("villagers"):
		var v := node as Villager
		if v and v.is_raiding() and v.settlement != self and not v.is_defending():
			raiders.append(v)
	if raiders.is_empty():
		return 0
	var ran := 0
	for villager in villagers:
		var nearest: Villager = null
		var nearest_d := Balance.FLEE_RADIUS
		for raider in raiders:
			var d := _flat_distance(raider.global_position, villager.global_position)
			if d < nearest_d:
				nearest_d = d
				nearest = raider
		if nearest and villager.state != Villager.State.MOVING and villager.job not in [Jobs.Job.SOLDIER, Jobs.Job.HUNTER]:
			villager.flee_from(nearest.global_position)
			ran += 1
	return ran


# --- Fear and despair ---------------------------------------------------

## Frightens everyone within [param radius] of [param point]: up to
## [param amount] fear, less towards the edge.
func terrify(point: Vector3, amount: float, radius: float, signed := false) -> void:
	var felt := 0.0
	if Weather.current:
		radius = Weather.current.sight(radius)  # In fog, only those close by see it.
	for villager in villagers:
		if not villager.is_alive():
			continue
		var d := villager.global_position.distance_to(point)
		if d <= radius:
			var before := villager.fear
			villager.add_fear(amount * (1.0 - 0.5 * d / radius))
			felt += villager.fear - before  # The terrified can't get much more so.
	if good and felt > 0.0 and (_awed_by_player(point) or (signed and player != null and is_instance_valid(player) and player != self)):
		# Awe is how much of the village saw it, and how bad it was.
		var hidden := Weather.current.fog * Balance.FOG_AWE_CUT if Weather.current else 0.0
		awe = minf(awe + felt / maxf(adult_count() + child_count(), 1.0) * Balance.AWE_PER_FEAR * (1.0 - hidden) * _hope_shield(), 1.0)


## Good villagers have seen something of the god's: [param watchers] of them,
## each second, for [param amount] of awe at most (how much of the village
## saw it scales it down). Hope shields against it as against fear.
func awe_from_sight(amount: float, watchers := 1) -> void:
	if not good or is_converted:
		return
	var share := float(watchers) / maxf(adult_count() + child_count(), 1.0)
	awe = minf(awe + amount * minf(share, 1.0) * _hope_shield(), 1.0)


## The god has dragged the sun (or moon) across the sky: everyone awake and
## out of doors sees it, wherever they are, and takes up to [param amount]
## fear. A good village knows whose hand that was, and is awed.
func see_the_sky_move(amount: float) -> void:
	var felt := 0.0
	for villager in villagers:
		if not villager.is_alive() or villager.undead or villager.indoors or villager.is_asleep():
			continue
		var before := villager.fear
		villager.add_fear(amount)
		felt += villager.fear - before
	if good and felt > 0.0 and player != null and is_instance_valid(player) and player != self:
		awe = minf(awe + felt / maxf(adult_count() + child_count(), 1.0) * Balance.AWE_PER_FEAR * _hope_shield(), 1.0)


## Whether a terror at [param point] is put down to the player's god:
## only where the player's influence reaches. Out there, it's just a
## bad day.
func _awed_by_player(point: Vector3) -> bool:
	return player != null and is_instance_valid(player) and player != self and player.in_influence(point)


func average_fear() -> float:
	return _average("fear")


func average_despair() -> float:
	return _average("despair")


func average_hope() -> float:
	return _average("hope")


## How much of the awe a terror would build gets through a good village's
## hope (all of it with none left).
func _hope_shield() -> float:
	return 1.0 - average_hope() * Balance.HOPE_AWE_SHIELD


## Whether a good village's hope has given out, so awe can take it. Once
## broken it stays broken until hope rallies past HOPE_HOLDS + HOPE_RALLY
## (kept by _watch_hope).
func hope_broken() -> bool:
	if _hope_broken == -1:
		return average_hope() < Balance.HOPE_HOLDS
	return _hope_broken == 1


## Lifts [param villager]'s hope by [param amount] (a blessing, a cure, a
## blow turned aside), and a little the hope of everyone who saw it.
func hearten(villager: Villager, amount: float) -> void:
	villager.add_hope(amount)
	villager.fear = maxf(villager.fear - Balance.HOPE_BLESS_CALM, 0.0)
	for other in villagers:
		if other != villager and other.is_alive() and not other.undead \
				and _flat_distance(other.global_position, villager.global_position) <= Balance.HOPE_ONLOOKER_RADIUS:
			other.add_hope(Balance.HOPE_ONLOOKER)


func broken_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.broken:
			n += 1
	return n


## Fear fades; fear held too long turns into despair, and despair breaks
## people.
func _feel(villager: Villager, delta: float) -> void:
	var over := villager.fear - Balance.DESPAIR_THRESHOLD
	if over > 0.0:
		var rate := Balance.DESPAIR_RATE * (Balance.FEAST_DESPAIR if feast_time > 0.0 else 1.0)
		rate *= 1.0 - villager.hope * Balance.HOPE_DESPAIR_SHIELD  # Hope holds it off.
		rate *= 1.0 - villager.devotion * Balance.DEVOTION_DESPAIR_SHIELD  # So does faith.
		villager.despair = minf(villager.despair + over * rate * delta, 1.0)
	else:
		villager.despair = maxf(villager.despair - Balance.DESPAIR_RECOVERY * delta, 0.0)
	# In the lean seasons an empty belly breeds despair (roadmap 64).
	var famine := Seasons.famine()
	if famine > 0.0 and villager.hunger >= 1.0:
		var pang := Balance.FAMINE_DESPAIR * famine * minf(villager.hunger, 3.0)
		pang *= 1.0 - villager.hope * Balance.HOPE_DESPAIR_SHIELD
		villager.despair = minf(villager.despair + pang * delta, 1.0)
	villager.fear = maxf(villager.fear - Balance.FEAR_DECAY * delta, 0.0)
	_hope_for(villager, delta)
	_devote(villager, delta)
	if not villager.broken and villager.despair >= Balance.BROKEN_DESPAIR:
		villager.set_broken(true)
		say(Quips.broken(villager.villager_name))
	elif villager.broken and villager.despair <= Balance.BROKEN_RECOVERY:
		villager.set_broken(false)


## The god's own people: awe fades; awe and fear together grow devotion,
## despair and hope eat it. At its height they turn zealot.
func _devote(villager: Villager, delta: float) -> void:
	if good and not is_converted:
		if villager.spy_for == null:  # The god's spy keeps their faith, hidden.
			villager.awe = 0.0
			villager.devotion = 0.0
			villager.zealot = false
		return
	villager.awe = maxf(villager.awe - Balance.AWE_FADE * delta, 0.0)
	var grip := minf(villager.awe, villager.fear)
	var gain := grip * Balance.DEVOTION_RATE * (1.0 - villager.hope)
	var loss := Balance.DEVOTION_FADE + maxf(villager.despair - Balance.DEVOTION_DESPAIR, 0.0) * Balance.DEVOTION_DESPAIR_EROSION \
		+ villager.hope * Balance.DEVOTION_HOPE_EROSION
	villager.devotion = clampf(villager.devotion + (gain - loss) * delta, 0.0, 1.0)
	if villager.is_child or villager.undead:
		villager.zealot = false
	elif not villager.zealot and villager.devotion >= Balance.ZEALOT:
		villager.zealot = true
		say(Quips.zealot(villager.villager_name))
	elif villager.zealot and villager.devotion <= Balance.ZEALOT_RECOVERY:
		villager.zealot = false


func average_devotion() -> float:
	return _average("devotion")


## A good village's hope drifts back to where it rests, and its worshippers
## pray themselves hopeful; the evil god's people lose what hope they are
## given.
func _hope_for(villager: Villager, delta: float) -> void:
	if not good or is_converted:
		villager.hope = maxf(villager.hope - Balance.HOPE_FADE * delta, 0.0)
		return
	if villager.job == Jobs.Job.WORSHIPPER and villager.is_working():
		villager.hope = minf(villager.hope + Balance.HOPE_PRAYER * delta, maxf(villager.hope, Balance.HOPE_PRAYER_MAX))
	elif villager.hope < Balance.HOPE_GOOD_REST:
		villager.hope = minf(villager.hope + Balance.HOPE_DRIFT * delta, Balance.HOPE_GOOD_REST)
	else:
		villager.hope = maxf(villager.hope - Balance.HOPE_DRIFT * delta, Balance.HOPE_GOOD_REST)


func _report_mood() -> void:
	if villagers.is_empty():
		return
	var fear := average_fear()
	if not _terrified and fear >= 0.5:
		_terrified = true
		say(Quips.terrified())
	elif _terrified and fear < 0.2:
		_terrified = false
		say(Quips.calm())
	var despair := average_despair()
	if not _despairing and despair >= 0.4:
		_despairing = true
		say(Quips.despairing())
	elif _despairing and despair < 0.2:
		_despairing = false
	if not good:
		var hope := average_hope()
		if not _heard_of_hope and hope >= 0.3:
			_heard_of_hope = true
			say(Quips.hope_spreading())
		elif _heard_of_hope and hope < 0.1:
			_heard_of_hope = false


## The average of [param property] over the living (the undead feel nothing).
func _average(property: String) -> float:
	var total := 0.0
	var n := 0
	for villager in villagers:
		if not villager.undead:
			total += villager.get(property)
			n += 1
	return total / n if n > 0 else 0.0


# --- Faith --------------------------------------------------------------

## Belief gained over the whole game (the gauge's rate).
var belief_earned := 0.0


func add_belief(amount: float) -> void:
	belief += amount
	if amount > 0.0:
		belief_earned += amount
	if good:
		belief = minf(belief, Balance.GOOD_BELIEF_MAX)  # A good god doesn't hoard.


## Spends [param amount] belief if there is enough. Returns whether it did.
func spend_belief(amount: float) -> bool:
	if belief < amount:
		return false
	belief -= amount
	return true


## How much harder [param villager] prays than a calm villager would.
func worship_multiplier(villager: Villager) -> float:
	var rot := Corruption.current.at(villager.global_position) if Corruption.current else 0.0
	# Corrupted ground: the god's own pray harder on it, a good god's falter.
	var ground := 1.0 - rot * Balance.CORRUPT_WORSHIP if good and not is_converted else 1.0 + rot * Balance.CORRUPT_WORSHIP
	# The evil god's hopeful pray with half a heart.
	var doubt := 1.0 - villager.hope * Balance.HOPE_WORSHIP_CUT if not good or is_converted else 1.0
	var faith := 1.0 + villager.devotion * Balance.DEVOTION_WORSHIP_BONUS
	return (1.0 + villager.fear * Balance.FEAR_WORSHIP_BONUS) * ground * doubt * faith


## How much faster [param villager] works and walks than a calm villager.
func work_multiplier(villager: Villager) -> float:
	var luck := Balance.CURSE_ILL_LUCK_WORK if Curse.of(villager, Curse.Kind.ILL_LUCK) else 1.0
	var sting := Balance.SLAP_WORK_BOOST if villager.smarting > 0.0 else 1.0
	var cowed := Balance.PETITION_COWED_WORK if cowed_time > 0.0 else 1.0
	return (1.0 + villager.fear * Balance.FEAR_WORK_BONUS) * luck * sting * cowed


func temple() -> Temple:
	for building in buildings:
		if building is Temple and is_instance_valid(building):
			return building
	return null


func altars() -> Array[Altar]:
	var out: Array[Altar] = []
	for building in buildings:
		if building is Altar and is_instance_valid(building) and not building.is_queued_for_deletion():
			out.append(building)
	return out


## The altar whose slab is under [param point], or null.
func altar_under(point: Vector3) -> Altar:
	for altar in altars():
		if altar.is_on_slab(point) and absf(point.y - altar.global_position.y) < 4.0:
			return altar
	return null


## The moon turns red: a Blood Night begins (see Ceremony), until dawn.
func begin_blood_night() -> void:
	blood_night = true
	Sound.play(&"blood_moon")
	say(Quips.blood_night_falls())
	Events.feel_dread(Balance.MUSIC_DREAD_GREAT)


## A death at [param point] on a Blood Night: inside the influence, it
## feeds the god.
func feed_on_death(point: Vector3) -> void:
	if blood_night and in_influence(point):
		add_belief(Balance.BLOOD_DEATH_BELIEF)


## The altar with the most celebrants kneeling around it, or null if
## there are none.
func ritual_altar() -> Altar:
	var best: Altar = null
	var most := 0
	for altar in altars():
		var n := altar.celebrants().size()
		if n > most:
			most = n
			best = altar
	return best


## Circles (Vector3: x, z, radius) that together make up the influence.
func influence_circles() -> Array[Vector3]:
	var circles: Array[Vector3] = []
	var sources: Array[Node3D] = buildings.duplicate()
	for store in stores:
		sources.append(store)
	for building in sources:
		if not is_instance_valid(building) or building.is_queued_for_deletion():
			continue
		var r := Balance.INFLUENCE_RADIUS
		if building is Temple:
			r = Balance.TEMPLE_INFLUENCE_RADIUS
		elif building is Watchtower:
			r = Balance.WATCHTOWER_INFLUENCE_RADIUS
		elif building is LandingCamp:
			r = Balance.LANDING_RADIUS
		elif building is Monument:
			r = (building as Monument).influence_radius()
		circles.append(Vector3(building.global_position.x, building.global_position.z, r))
	return circles


## Tells those watching the influence that it has changed (a monument
## risen a stage).
func mark_influence_changed() -> void:
	influence_changed.emit()


## This village's monument, if it has one.
func monument() -> Monument:
	for building in buildings:
		if building is Monument and is_instance_valid(building) and not building.is_queued_for_deletion():
			return building
	return null


## Whether the god's influence reaches [param point].
func in_influence(point: Vector3) -> bool:
	for c in influence_circles():
		if Vector2(point.x - c.x, point.z - c.y).length() <= c.z:
			return true
	return false


## Whether [param point] lies within [param margin] metres of the god's
## influence (inside it counts).
func near_influence(point: Vector3, margin: float) -> bool:
	if margin <= 0.0:
		return in_influence(point)
	for c in influence_circles():
		if Vector2(point.x - c.x, point.z - c.y).length() <= c.z + margin:
			return true
	return false


## Living adults (the undead don't count: they don't pray or breed).
func adult_count() -> int:
	var n := 0
	for villager in villagers:
		if not villager.is_child and not villager.undead:
			n += 1
	return n


## Villagers visibly sick with the plague.
func sick_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.health == Villager.Health.SICK:
			n += 1
	return n


func undead_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.undead and not villager.spectral:
			n += 1
	return n


## The soul host's shades walking about.
func shade_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.spectral:
			n += 1
	return n


## Banks a soul: [param soul_name] is whose it was.
func bank_soul(soul_name: String) -> void:
	souls += 1
	if soul_name != "":
		soul_names.append(soul_name)
		if soul_names.size() > Balance.SOUL_NAMES_KEPT:
			soul_names.pop_front()


## Spends [param count] banked souls, returning whose they were (newest
## first; "" for any whose names are forgotten). Returns an empty list if
## there aren't enough.
func spend_souls(count: int) -> Array[String]:
	var spent: Array[String] = []
	if count > souls:
		return spent
	souls -= count
	for _k: int in count:
		spent.append(soul_names.pop_back() if not soul_names.is_empty() else "")
	return spent


## The family homes (not the nurseries).
func houses() -> Array[House]:
	var list: Array[House] = []
	for building in buildings:
		if building is House and not building is Nursery and is_instance_valid(building) and not building.is_queued_for_deletion():
			list.append(building)
	return list


func nurseries() -> Array[Nursery]:
	var list: Array[Nursery] = []
	for building in buildings:
		if building is Nursery and is_instance_valid(building) and not building.is_queued_for_deletion():
			list.append(building)
	return list


func pest_houses() -> Array[PestHouse]:
	var list: Array[PestHouse] = []
	for building in buildings:
		if building is PestHouse and is_instance_valid(building) and not building.is_queued_for_deletion():
			list.append(building)
	return list


## The nearest of the village's pest houses with a free mat, or null.
func pest_house_with_bed(point: Vector3) -> PestHouse:
	var best: PestHouse = null
	var best_d := INF
	for house in pest_houses():
		var d := _flat_distance(house.global_position, point)
		if d < best_d and house.has_bed():
			best_d = d
			best = house
	return best


## The nearest nursery within reach of [param house]; with [param need_cot],
## only one with a free cot. Null if there is none.
func nursery_for(house: House, need_cot := false) -> Nursery:
	var best: Nursery = null
	var best_d := Balance.NURSERY_RADIUS
	for nursery in nurseries():
		if need_cot and not nursery.has_cot():
			continue
		var d := _flat_distance(nursery.global_position, house.global_position)
		if d <= best_d:
			best_d = d
			best = nursery
	return best


func housing_capacity() -> int:
	var total := 0
	for house in houses():
		total += house.capacity
	return total


## Villagers with a bed in a house (children in nursery cots not counted).
func housed_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.has_home() and not villager.home is Nursery:
			n += 1
	return n


## Children in nursery cots, and how many cots there are.
func cots_used() -> int:
	var n := 0
	for nursery in nurseries():
		nursery.prune()
		n += nursery.residents.size()
	return n


func cot_count() -> int:
	var n := 0
	for nursery in nurseries():
		n += nursery.capacity
	return n


func hungry_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.hunger >= 1.0:
			n += 1
	return n


func child_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.is_child:
			n += 1
	return n


## Gives every homeless villager a bed in the nearest house with room (a
## child takes a nursery cot first, if there is one), and moves grown-up
## children out of the nursery.
func assign_homes() -> void:
	for house in houses():
		house.prune()
	for nursery in nurseries():
		nursery.prune()
		for child in nursery.residents.duplicate():
			if not child.is_child:
				nursery.residents.erase(child)
				child.home = null
	for villager in villagers:
		if villager.has_home() or not villager.is_alive() or villager.undead or villager.settler:
			continue
		var best: House = null
		var best_d := INF
		if villager.is_child:
			for nursery in nurseries():
				if nursery.has_cot():
					var d := _flat_distance(nursery.global_position, villager.global_position)
					if d < best_d:
						best_d = d
						best = nursery
			if best:
				best.move_in(villager)
				continue
		for house in houses():
			if house.has_room():
				var d := _flat_distance(house.global_position, villager.global_position)
				if d < best_d:
					best_d = d
					best = house
		if best == null:
			continue  # No bed for this one; a child further on may still get a cot.
		best.move_in(villager)
	_match_lonely()


## Spreads adults out so that houses with a free bed have couples: an
## adult living alone gets a partner from another lonely house, from a
## full house (which can't breed anyway) or from a house with adults to
## spare. Empty houses are filled the same way, from full or crowded ones.
func _match_lonely() -> void:
	for _move: int in 8:
		if not _make_one_match():
			return


func _make_one_match() -> bool:
	var all_houses := houses()
	for want: int in [1, 0]:
		for house in all_houses:
			# Room for the newcomer and still a bed to spare for a child.
			if has_parents(house) or house.residents.size() + 2 > house.capacity:
				continue
			var adults := _adults_in(house)
			if adults.size() != want and not (want == 1 and adults.size() > 1):
				continue
			# The house is all one sex (or empty): it wants the other.
			var need := -1 if adults.is_empty() else (0 if adults[0].female else 1)
			var donor := _spare_adult(all_houses, house, need, want == 1)
			if donor:
				house.move_in(donor)
				return true
	return false


## The adults of [param house] who could still be parents (elders can't).
func _adults_in(house: House) -> Array[Villager]:
	var out: Array[Villager] = []
	for resident in house.residents:
		if not resident.is_child and not resident.undead and resident.is_alive() and not resident.is_elder():
			out.append(resident)
	return out


## An adult of the sex [param need] (1 a woman, 0 a man, -1 either) who can
## move into [param target] without breaking up a couple that could still
## breed; null if there is none.
func _spare_adult(all_houses: Array[House], target: House, need: int, lonely_ok: bool) -> Villager:
	for house in all_houses:
		if house == target:
			continue
		var adults := _adults_in(house)
		var stuck := not house.has_room() and nursery_for(house, true) == null
		for resident in adults:
			if need >= 0 and resident.female != (need == 1):
				continue
			var same := 0
			for other in adults:
				if other.female == resident.female:
					same += 1
			var still_a_couple := same >= 2 and has_parents(house)
			var no_couple_to_break := not has_parents(house) and (lonely_ok or adults.size() >= 2)
			if still_a_couple or no_couple_to_break or (stuck and adults.size() >= 2):
				return resident
	return null


## A new child of [param house]. With a [param nursery] (one with a free
## cot), it comes out of the nursery's front door, runs off into the yard
## and sleeps there; otherwise it is born at the house's door.
func spawn_child(house: House, nursery: Nursery = null) -> Villager:
	var at := nursery.door_point() if nursery else house.door_point()
	var child := spawn_villager(at, Jobs.Job.NONE, Names.pick(_rng), true)
	Sound.play(&"birth", at)
	if nursery:
		nursery.move_in(child)
		child.order_move(nursery.yard_point(_rng))
		say(Quips.nursery_birth(child.villager_name))
	else:
		house.move_in(child)
		say(Quips.birth(child.villager_name))
	villager_born.emit(child)
	return child


## A meal comes out of what [param villager] carries, eaten on the move. With
## nothing on them they go hungry until they fetch more from the store (a
## village with no store left eats straight from what it still has).
func _feed(villager: Villager, delta: float) -> void:
	var chill := Weather.current.cold if Weather.current else 0.0
	villager.hunger += delta / Balance.MEAL_INTERVAL * lerpf(1.0, Balance.COLD_HUNGER, chill)
	if villager.hunger < 1.0:
		return
	if villager.rations > 0:
		villager.rations -= 1
		villager.hunger = maxf(villager.hunger - 1.0, 0.0)
		return
	if store_for(villager.global_position) == null and take_resource("food", Balance.FOOD_PER_MEAL) > 0:
		villager.hunger = maxf(villager.hunger - 1.0, 0.0)
		return
	if stock.get("food", 0) < Balance.FOOD_PER_MEAL:
		report_shortage("food", Quips.hunger())
	if villager.hunger >= Balance.STARVE_AFTER_MEALS:
		villager.die("starved")


## A house with a couple and a free bed (or a free cot in a nursery
## nearby) has a child now and then, as long as the store can spare the
## food.
func _breed(house: House, delta: float) -> void:
	if not house.tryst.is_empty():
		_tend_tryst(house, delta)
		return
	if not has_parents(house) or not house.has_roof():
		return
	if nursery_for(house, true) == null and not house.has_room():
		return
	if good and living_count() >= housing_capacity() + cot_count():
		return  # The good plan their families: no more mouths than beds and cots.
	house.birth_timer -= delta * birth_rate(house)
	if house.birth_timer > 0.0:
		return
	house.birth_timer = Balance.BIRTH_INTERVAL * _rng.randf_range(0.7, 1.3)
	if stock.food < Balance.BIRTH_MIN_FOOD:
		return
	if not start_tryst(house):
		house.birth_timer = Balance.TRYST_RETRY  # Nobody can be spared just now.


## Calls a woman and a man of [param house] home to make a child. Returns
## whether both were free to go.
func start_tryst(house: House) -> bool:
	var woman: Villager = null
	var man: Villager = null
	for resident in house.residents:
		if not resident.can_tryst():
			continue
		if resident.female and woman == null:
			woman = resident
		elif not resident.female and man == null:
			man = resident
	if woman == null or man == null:
		return false
	house.tryst = {"woman": woman, "man": man, "age": 0.0, "together": 0.0}
	woman.go_tryst(house)
	man.go_tryst(house)
	return true


func _tend_tryst(house: House, delta: float) -> void:
	var t := house.tryst
	var on_fire := FireSystem.current != null and FireSystem.current.is_burning(house)
	t.age += delta
	if not (_keeping_tryst(t.woman, house) and _keeping_tryst(t.man, house)) or on_fire or not house.has_roof() or t.age > Balance.TRYST_TIMEOUT:
		end_tryst(house, false)
		house.birth_timer = Balance.TRYST_RETRY
		return
	if t.woman.indoors and t.man.indoors:
		if not house.is_rocking():
			house.set_rocking(true)
			_mention_tryst(t.woman, t.man)
		t.together += delta
		if t.together >= Balance.TRYST_TIME:
			end_tryst(house, true)


static func _keeping_tryst(v: Variant, house: House) -> bool:
	if not is_instance_valid(v):
		return false
	var villager := v as Villager
	return villager.is_alive() and villager.tryst_house == house and villager.state == Villager.State.TRYST and villager.home == house


## Lets the couple out of [param house]; with [param conceived], a child
## follows them (if there is still a bed or a cot, and food for it).
func end_tryst(house: House, conceived: bool) -> Villager:
	house.set_rocking(false)
	for key: String in ["woman", "man"]:
		var v: Variant = house.tryst.get(key)
		if is_instance_valid(v) and (v as Villager).tryst_house == house:
			(v as Villager).leave_house()
	house.tryst = {}
	if not conceived or stock.food < Balance.BIRTH_MIN_FOOD:
		return null
	var nursery := nursery_for(house, true)
	if nursery == null and not house.has_room():
		return null
	take_resource("food", Balance.BIRTH_FOOD)
	return spawn_child(house, nursery)


## Now and then, says that someone has gone to the pest house.
func mention_quarantine(villager: Villager) -> void:
	if _quarantine_quiet <= 0.0:
		_quarantine_quiet = 30.0
		say(Quips.quarantined(villager.villager_name))


func _mention_tryst(woman: Villager, man: Villager) -> void:
	if _tryst_quiet <= 0.0:
		_tryst_quiet = Balance.TRYST_MESSAGE_INTERVAL
		say(Quips.tryst(woman.villager_name, man.villager_name))


## How fast [param house] produces children: faster near a nursery, and
## slower the more its adults despair.
func birth_rate(house: House) -> float:
	if Curse.of(house, Curse.Kind.BARREN):
		return 0.0  # Cursed barren: nothing will come of it.
	var total := 0.0
	var adults := 0
	for villager in house.residents:
		if not villager.is_child:
			total += villager.despair
			adults += 1
	var despair := total / adults if adults > 0 else 0.0
	var boost := Balance.NURSERY_BIRTH_BOOST if nursery_for(house) else 1.0
	if DayNight.current and DayNight.current.is_night():
		boost *= Balance.NIGHT_BIRTHS  # What else is there to do?
	if house is Tenement:
		boost *= maxf(house.couples(), 1)  # A couple to a storey, all at it.
	return boost * maxf(1.0 - despair * Balance.DESPAIR_BIRTH_PENALTY, 0.0)


func add_resource(kind: String, amount: int) -> void:
	if amount <= 0:
		return
	stock[kind] = stock.get(kind, 0) + amount
	stock_changed.emit(kind, stock[kind])


## Takes up to [param amount] of [param kind] out of the store. Returns how
## much was actually there.
func take_resource(kind: String, amount: int) -> int:
	var got := mini(amount, stock.get(kind, 0))
	if got > 0:
		stock[kind] -= got
		stock_changed.emit(kind, stock[kind])
	return got


## Takes [param amount] of [param kind] out of the store only if all of it
## is there (mending a wall needs a whole bundle of wood, not the last
## splinters). Returns whether it did.
func take_all(kind: String, amount: int) -> bool:
	if stock.get(kind, 0) < amount:
		return false
	take_resource(kind, amount)
	return true


## Puts news from [param village] in the feed: a rival's news is marked
## with its name. With no village, it is the player's news.
static func tell(village: Settlement, text: String) -> void:
	if village and is_instance_valid(village) and village.good:
		Events.say("In %s: %s" % [village.village_name, text])
	else:
		Events.say(text)


## The rival village whose influence covers [param point], or null.
static func hostile_at(scene_tree: SceneTree, point: Vector3) -> Settlement:
	for node in scene_tree.get_nodes_in_group("rivals"):
		var rival := node as Settlement
		if not rival.is_converted and not rival.is_queued_for_deletion() and rival.in_influence(point):
			return rival
	return null


## News about [param node]: from whichever village owns it.
static func tell_about(node: Node, text: String) -> void:
	tell(owner_of(node), text)


## Puts [param text] in the player's message feed, if this is the
## player's village: a rival's grumbles are its own business.
func say(text: String) -> void:
	if not good:
		Events.say(text)


## Says that the store has run out of [param kind], but not too often.
func report_shortage(kind: String, text := "") -> void:
	var now := Time.get_ticks_msec()
	if now - _last_shortage.get(kind, -1000000) < Balance.SHORTAGE_MESSAGE_INTERVAL * 1000.0:
		return
	_last_shortage[kind] = now
	say(text if text != "" else Quips.shortage(kind))


func build_storehouse(at: Vector3) -> Storehouse:
	var store := Storehouse.new()
	store.settlement = self
	add_child(store)
	store.global_position = at
	var rect := BuildingDefs.footprint_rect(at, Vector2(Storehouse.SIZE.x, Storehouse.SIZE.z), 0)
	_register(store, rect, true)
	return store


## The nearest store to [param point], or null if there is none.
func store_for(point: Vector3) -> Storehouse:
	var best: Storehouse = null
	var best_d := INF
	for store in stores:
		if not is_instance_valid(store) or store.is_queued_for_deletion():
			continue
		var d := _flat_distance(store.global_position, point)
		if d < best_d:
			best_d = d
			best = store
	return best


## Where someone at [param point] carrying [param resource] drops it off:
## the nearest store, or the nearest of the village's work buildings that
## takes it (a woodcutter's camp for wood, a quarry for stone, a fishing
## hut for a fisher's catch, [param job] saying whose load it is). With no
## resource, only a store will do. Null if there is nowhere.
func drop_for(point: Vector3, resource: String, job := -1) -> Node3D:
	var best: Node3D = store_for(point)
	var best_d := _flat_distance(best.global_position, point) if best else INF
	if resource == "":
		return best
	for building in buildings:
		if not is_instance_valid(building) or building.is_queued_for_deletion() or not building.has_method("accepts"):
			continue
		if not building.accepts(resource):
			continue
		if building.has_method("takes_from") and not building.takes_from(job):
			continue  # A fishing hut takes only the fishers' catch.
		var d := _flat_distance(building.global_position, point)
		if d < best_d:
			best_d = d
			best = building
	return best


## Sends followers to beat out the fires in the village's own buildings:
## up to a few for each, the nearest first. Worshippers keep praying.
func fight_fires() -> void:
	var fire := FireSystem.current
	if fire == null or fire.burning_count() == 0:
		return
	for node in fire.burning_nodes():
		if node is Villager or node is TreeProp or not _is_ours(node):
			continue
		var fighting := 0
		for villager in villagers:
			if villager.fire_target == node and villager.is_fighting_fire():
				fighting += 1
		var want := Balance.FIREFIGHTERS_PER_FIRE - fighting
		if want <= 0:
			continue
		var candidates: Array[Villager] = []
		for villager in villagers:
			if villager.job in [Jobs.Job.WORSHIPPER, Jobs.Job.CELEBRANT] or villager.is_preacher() or villager.is_fighting_fire():
				continue
			if _flat_distance(villager.global_position, node.global_position) <= Balance.FIREFIGHT_RADIUS:
				candidates.append(villager)
		var at: Vector3 = node.global_position
		candidates.sort_custom(func(a: Villager, b: Villager) -> bool:
			return _flat_distance(a.global_position, at) < _flat_distance(b.global_position, at))
		for villager in candidates:
			if want <= 0:
				break
			if villager.fight_fire(node):
				want -= 1


## Where to fetch water for the fire on [param target], for someone at
## [param from]: the village's nearest well, or the nearest bit of shore,
## whichever is closer to the fire, if either is within reach of it.
## Vector3.INF if there is no water near enough.
func water_for(target: Node3D, from: Vector3) -> Vector3:
	var fire_at := target.global_position
	var best := Vector3.INF
	var best_d := Balance.WATER_REACH
	for well in wells():
		var d := _flat_distance(well.global_position, fire_at)
		if d < best_d:
			best_d = d
			best = well.draw_point(from)
	var shore := shore_near(target)
	if shore != Vector3.INF and _flat_distance(shore, fire_at) < best_d:
		best = shore
	return best


## The nearest dry spot at the water's edge within reach of
## [param target], remembered on it. Vector3.INF if there is none.
func shore_near(target: Node3D) -> Vector3:
	if target.has_meta(&"shore_point"):
		return target.get_meta(&"shore_point")
	var found := Vector3.INF
	if terrain:
		var at := target.global_position
		var best_d := INF
		for k: int in 32:
			var a := k * TAU / 32.0
			var dir := Vector3(cos(a), 0.0, sin(a))
			var last := at
			var d := 2.0
			while d <= Balance.WATER_REACH and d < best_d:
				var p := at + dir * d
				var h := terrain.height_at(p.x, p.z)
				if h < Terrain.SEA_LEVEL - 0.15:
					if d < best_d:
						best_d = d
						found = Vector3(last.x, terrain.height_at(last.x, last.z), last.z)
					break
				last = p
				d += 2.0
	target.set_meta(&"shore_point", found)
	return found


## Sends an idle follower to mend each damaged building that nobody is
## mending yet, the nearest first, while there is wood to mend it with.
func repair_buildings() -> void:
	var has_wood: bool = stock.get("wood", 0) >= Balance.REPAIR_WOOD
	var all: Array = buildings.duplicate()
	all.append_array(stores)
	for building in all:
		if not is_instance_valid(building) or building.is_queued_for_deletion():
			continue
		var structure := Structure.of(building)
		var mending := has_wood and structure != null and structure.needs_repair()
		# A tenement's new storey is paid for already, so it needs no wood.
		if not mending and not (building is Tenement and building.needs_raising()):
			continue
		var taken := false
		for villager in villagers:
			if villager.repair_target == building and villager.is_repairing():
				taken = true
				break
		if taken:
			continue
		var best: Villager = null
		var best_d := Balance.REPAIR_RADIUS
		for villager in villagers:
			if villager.state != Villager.State.IDLE or villager.is_child or villager.broken or villager.is_preacher() or villager.is_bedridden():
				continue
			var d := _flat_distance(villager.global_position, building.global_position)
			if d < best_d:
				best_d = d
				best = villager
		if best:
			best.repair(building)


## Pays for another storey on every tenement that is full and whole, while
## the store can afford it (design, "Population", Tenements). The work is
## done by an idle follower (repair_buildings).
func grow_tenements() -> void:
	for building in buildings:
		if not building is Tenement or not is_instance_valid(building):
			continue
		if not building.wants_storey():
			continue
		if stock.get("wood", 0) < Balance.TENEMENT_STOREY_WOOD or stock.get("stone", 0) < Balance.TENEMENT_STOREY_STONE:
			return
		take_resource("wood", Balance.TENEMENT_STOREY_WOOD)
		take_resource("stone", Balance.TENEMENT_STOREY_STONE)
		building.begin_storey()


## Sends idle followers to bury the bodies lying in the village's
## influence, one digger each, the nearest first.
func bury_the_dead() -> void:
	# A graveyard with a gravedigger takes the dead within its reach.
	var yards: Array[Graveyard] = []
	for node in get_tree().get_nodes_in_group("graveyards"):
		if owner_of(node) == self and (node as Graveyard).has_digger():
			yards.append(node as Graveyard)
	for node in get_tree().get_nodes_in_group("corpses"):
		var body := node as Villager
		if body == null or not body.can_be_buried() or not in_influence(body.global_position):
			continue
		var kept := false
		for yard in yards:
			if _flat_distance(yard.global_position, body.global_position) <= Balance.GRAVEYARD_REACH:
				kept = true
				break
		if kept:
			continue
		var best: Villager = null
		var best_d := Balance.BURY_RADIUS
		for villager in villagers:
			if not villager.is_alive() or villager.state != Villager.State.IDLE or villager.undead or villager.is_child or villager.broken or villager.is_preacher() or villager.is_bedridden():
				continue
			var d := _flat_distance(villager.global_position, body.global_position)
			if d < best_d:
				best_d = d
				best = villager
		if best:
			best.bury(body)


func _is_ours(node: Node) -> bool:
	if node is ConstructionSite:
		return (node as ConstructionSite).settlement == self
	return owner_of(node) == self


## A plain word for a building, for messages.
static func building_word(node: Node) -> String:
	if node is Nursery:
		return "nursery"
	if node is PestHouse:
		return "pest house"
	if node is Tenement:
		return "tenement"
	if node is Graveyard:
		return "graveyard"
	if node is House:
		return "house"
	if node is Field:
		return "field"
	if node is Storehouse:
		return "storehouse"
	if node is HuntingLodge:
		return "hunting lodge"
	if node is ConstructionSite:
		return "building site"
	if node is Barracks:
		return "barracks"
	if node is ArcheryRange:
		return "archery range"
	if node is Brazier:
		return "brazier"
	if node is Granary:
		return "granary"
	if node is Morgue:
		return "morgue"
	if node is Watchtower:
		return "watchtower"
	if node is Gibbet:
		return "gibbet"
	if node is FishingHut:
		return "fishing hut"
	if node is Shipyard:
		return "shipyard"
	if node is LandingCamp:
		return "landing camp"
	if node is TorturePit:
		return "torture pit"
	if node is Arena:
		return "arena"
	if node is Prison:
		return "prison"
	if node is Monument:
		return "monument"
	if node is Temple:
		return "temple"
	if node is Altar:
		return "altar"
	if node is Well:
		return "well"
	if node is Idol:
		return "idol"
	if node is LumberCamp:
		return "woodcutter's camp"
	if node is Quarry:
		return "quarry"
	if node is GoatPen:
		return "goat pen"
	return "building"


## The settlement that owns [param node] (a building or a site), or null
## for things that belong to nobody, such as trees.
static func owner_of(node: Node) -> Settlement:
	if node == null or not is_instance_valid(node) or not node.has_meta("settlement"):
		return null
	var owner_settlement = node.get_meta("settlement")
	return owner_settlement if is_instance_valid(owner_settlement) else null


func build_field(at: Vector3, size := Vector2(14.0, 10.0)) -> Field:
	var field := Field.new()
	field.size = size
	field.terrain = terrain
	add_child(field)
	field.global_position = at
	_register(field, BuildingDefs.footprint_rect(at, size, 0), false)
	return field


## A finished house, straight away (for the starting village and tests).
func build_house(at: Vector3, quarter := 0) -> House:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.HOUSE), quarter)
	var ground := _level_ground(at, rect)
	var house := House.new()
	add_child(house)
	house.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), Vector3(at.x, ground, at.z))
	_register(house, rect, true)
	return house


## A finished building of [param kind] at [param at], straight away (for
## tests, and anything else that skips the building site).
func build_now(kind: BuildingDefs.Kind, at: Vector3, quarter := 0) -> Node3D:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(kind), quarter)
	var ground := _level_ground(at, rect) if BuildingDefs.levels(kind) else _average_height(rect)
	var building := BuildingDefs.create(kind, terrain)
	add_child(building)
	building.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), Vector3(at.x, ground, at.z))
	_register(building, rect, BuildingDefs.blocks(kind))
	return building


## A finished well at [param at] (for the starting villages, and tests).
func build_well(at: Vector3) -> Well:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.WELL), 0)
	var ground := _level_ground(at, rect)
	var well := Well.new()
	add_child(well)
	well.global_position = Vector3(at.x, ground, at.z)
	_register(well, rect, true)
	return well


## A finished idol at [param at] (for tests).
func build_idol(at: Vector3) -> Idol:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.IDOL), 0)
	var ground := _level_ground(at, rect)
	var idol := Idol.new()
	add_child(idol)
	idol.global_position = Vector3(at.x, ground, at.z)
	_register(idol, rect, true)
	return idol


## The village's idols.
func idols() -> Array[Idol]:
	var out: Array[Idol] = []
	for building in buildings:
		if building is Idol and is_instance_valid(building) and not building.is_queued_for_deletion():
			out.append(building)
	return out


## The village's wells.
func granaries() -> Array[Granary]:
	var list: Array[Granary] = []
	for building in buildings:
		if building is Granary and is_instance_valid(building) and not building.is_queued_for_deletion():
			list.append(building)
	return list


func wells() -> Array[Well]:
	var list: Array[Well] = []
	for building in buildings:
		if building is Well and is_instance_valid(building) and not building.is_queued_for_deletion():
			list.append(building)
	return list


## A finished pest house at [param at] (for the good god, and tests).
func build_pest_house(at: Vector3, quarter := 0) -> PestHouse:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.PEST_HOUSE), quarter)
	var ground := _level_ground(at, rect)
	var pest_house := PestHouse.new()
	pest_house.whitewashed = good
	add_child(pest_house)
	pest_house.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), Vector3(at.x, ground, at.z))
	_register(pest_house, rect, false)
	return pest_house


## A finished nursery, straight away (for tests).
func build_nursery(at: Vector3, quarter := 0) -> Nursery:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.NURSERY), quarter)
	var ground := _level_ground(at, rect)
	var nursery := Nursery.new()
	add_child(nursery)
	nursery.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), Vector3(at.x, ground, at.z))
	_register(nursery, rect, true)
	return nursery


func build_altar(at: Vector3, quarter := 0) -> Altar:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.ALTAR), quarter)
	var ground := _level_ground(at, rect)
	var altar := Altar.new()
	add_child(altar)
	altar.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), Vector3(at.x, ground, at.z))
	_register(altar, rect, true)
	return altar


## A finished temple, straight away: the good god's if this village is
## good (for the rival village and tests).
func build_temple(at: Vector3, quarter := 0) -> Temple:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.TEMPLE), quarter)
	var ground := _level_ground(at, rect)
	var temple_node := Temple.new()
	temple_node.good = good
	add_child(temple_node)
	temple_node.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), Vector3(at.x, ground, at.z))
	_register(temple_node, rect, true)
	return temple_node


# --- Construction -------------------------------------------------------

## Why a [param kind] can't go at [param at] turned by [param quarter]
## quarter-turns, or "" if it can. [param anywhere] skips the influence
## rule (a landing on a far shore).
func can_place(kind: BuildingDefs.Kind, at: Vector3, quarter := 0, anywhere := false) -> String:
	if terrain == null:
		return "There is no land here."
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(kind), quarter)
	if BuildingDefs.unique(kind) and _has_kind(kind):
		return "You already have a %s." % BuildingDefs.display_name(kind).to_lower()
	var low := INF
	var high := -INF
	for u: float in [0.0, 0.5, 1.0]:
		for v: float in [0.0, 0.5, 1.0]:
			var p := rect.position + rect.size * Vector2(u, v)
			var h := terrain.height_at(p.x, p.y)
			low = minf(low, h)
			high = maxf(high, h)
	if low < 0.5:
		return "Your followers cannot build on water."
	if high - low > Balance.BUILD_MAX_RISE:
		return "Too steep to build on."
	if kind == BuildingDefs.Kind.FISHING_HUT and terrain.nearest_shore(at, Balance.FISHING_HUT_SHORE) == Vector3.INF:
		return "A fishing hut must stand by the water."
	if kind == BuildingDefs.Kind.SHIPYARD:
		if terrain.nearest_shore(at, Balance.SHIPYARD_SHORE) == Vector3.INF:
			return "A shipyard must stand by the water."
		if terrain.sea_grid().nearest_water(at) == Vector3.INF:
			return "The water here is too shallow for boats."
	if not anywhere and not stores.is_empty() and not in_influence(at):
		return "Outside your influence."
	var spaced := rect.grow(BUILDING_GAP)
	for other: Rect2 in all_footprints():
		if spaced.intersects(other):
			return "Something is already built there."
	var clear := rect.grow(0.5)
	for node in get_tree().get_nodes_in_group("trees"):
		var p := (node as Node3D).global_position
		if clear.has_point(Vector2(p.x, p.z)) and (node as TreeProp).is_grown():
			return "Trees are in the way. Remove them first."
	for node in get_tree().get_nodes_in_group("boulders"):
		var p := (node as Node3D).global_position
		if clear.has_point(Vector2(p.x, p.z)):
			return "Rocks are in the way. Remove them first."
	return ""


## Places a construction site, levels its ground and drafts idle villagers
## to build it. Returns null if it can't go there.
func place_site(kind: BuildingDefs.Kind, at: Vector3, quarter := 0) -> ConstructionSite:
	if can_place(kind, at, quarter) != "":
		return null
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(kind), quarter)
	for node in get_tree().get_nodes_in_group("trees"):
		var p := (node as Node3D).global_position
		if rect.grow(0.5).has_point(Vector2(p.x, p.z)):
			node.queue_free()  # Only saplings get this far: trampled.
	var ground := _level_ground(at, rect) if BuildingDefs.levels(kind) else _average_height(rect)
	var site := ConstructionSite.new()
	site.kind = kind
	site.quarter = quarter
	site.settlement = self
	site.terrain = terrain
	add_child(site)
	site.global_position = Vector3(at.x, ground, at.z)
	site.completed.connect(_on_site_completed)
	sites.append(site)
	_register(site, rect, false)
	for villager in villagers:
		if villager.job == Jobs.Job.BUILDER:
			villager.poke()
	var drafted := _draft_builders(site)
	say(Quips.site_placed(site.display_name(), drafted))
	Sound.play(&"place", at)
	return site


## Whether a finished building or a site of [param kind] exists.
func _has_kind(kind: BuildingDefs.Kind) -> bool:
	for site in sites:
		if is_instance_valid(site) and site.kind == kind:
			return true
	for building in buildings:
		if is_instance_valid(building) and BuildingDefs.is_kind(building, kind):
			return true
	return false


func builder_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.job == Jobs.Job.BUILDER:
			n += 1
	return n


func _draft_builders(site: ConstructionSite) -> int:
	var wanted := Balance.AUTO_BUILDERS - builder_count()
	var drafted := 0
	for villager in villagers:
		if drafted >= wanted:
			break
		if villager.job != Jobs.Job.NONE or villager.is_child or villager.broken or villager.health == Villager.Health.SICK:
			continue  # The sick have somewhere else to be.
		if villager.is_preacher():
			continue  # Off saving souls (or damning them), not building.
		if villager.is_alive() and not villager.is_held:
			villager.set_job(Jobs.Job.BUILDER, site.global_position, site)
			if villager.job == Jobs.Job.BUILDER:
				drafted += 1
	return drafted


func _on_site_completed(site: ConstructionSite, building: Node3D) -> void:
	sites.erase(site)
	_footprints.erase(site)
	add_child(building)
	building.global_transform = site.global_transform
	_register(building, site.footprint_rect(), BuildingDefs.blocks(site.kind))
	say(Quips.quarry_built((building as Quarry).richness()) if building is Quarry else Quips.built(site.display_name()))
	Sound.play(&"built", building.global_position)
	building_finished.emit(building)


## Records a building's footprint, and makes it solid to walkers if
## [param solid]. Footprints are forgotten when the building goes.
func _register(building: Node3D, rect: Rect2, solid: bool) -> void:
	if solid and terrain:
		# Every cell the walls overlap is blocked, so shrink the rectangle a
		# little: a wall that only grazes a cell shouldn't close it.
		terrain.nav().block_rect(building.get_instance_id(), rect.grow(-0.4))
	_take_building(building, rect)


## Makes [param building] (already placed and blocking) this village's.
func _take_building(building: Node3D, rect: Rect2) -> void:
	_footprints[building] = rect
	if terrain and not building is ConstructionSite:
		# Feet and carts wear the ground bare around anything built.
		terrain.add_wear(Vector3(rect.get_center().x, 0.0, rect.get_center().y), rect.size.length() * 0.5 + 1.0)
	building.set_meta("settlement", self)
	if building is Storehouse:
		var store := building as Storehouse
		store.settlement = self
		stores.append(store)
		if storehouse == null or not is_instance_valid(storehouse):
			storehouse = store
		influence_changed.emit()
	elif building is ConstructionSite:
		var site := building as ConstructionSite
		site.settlement = self
		if not sites.has(site):
			sites.append(site)
		if not site.completed.is_connected(_on_site_completed):
			site.completed.connect(_on_site_completed)
	else:
		buildings.append(building)
		influence_changed.emit()
	var callback := _on_building_gone.bind(building)
	_exit_callbacks[building] = callback
	building.tree_exiting.connect(callback)


## Lets go of [param building] without removing it (another village is
## taking it over).
func _release_building(building: Node3D) -> void:
	if _exit_callbacks.has(building):
		if building.tree_exiting.is_connected(_exit_callbacks[building]):
			building.tree_exiting.disconnect(_exit_callbacks[building])
		_exit_callbacks.erase(building)
	if building is ConstructionSite and building.completed.is_connected(_on_site_completed):
		building.completed.disconnect(_on_site_completed)
	_forget_building(building)


func _on_building_gone(building: Node3D) -> void:
	_exit_callbacks.erase(building)
	_forget_building(building)
	if terrain:
		terrain.nav().unblock(building.get_instance_id())


func _forget_building(building: Node3D) -> void:
	_footprints.erase(building)
	if building is ConstructionSite:
		sites.erase(building)
	if building is Storehouse:
		stores.erase(building)
		if storehouse == building:
			storehouse = stores[0] if not stores.is_empty() else null
		influence_changed.emit()
	if buildings.has(building):
		buildings.erase(building)
		influence_changed.emit()


## Every village's footprints: buildings and sites, the rivals' included.
func all_footprints() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var villages: Array = get_tree().get_nodes_in_group("settlements") if is_inside_tree() else [self]
	if not villages.has(self):
		villages.append(self)
	for village: Settlement in villages:
		if village.is_queued_for_deletion() or village.terrain != terrain:
			continue
		for other: Node in village._footprints:
			if is_instance_valid(other):
				out.append(village._footprints[other])
	return out


## Flattens the ground under [param rect] to its average height, and
## returns that height.
func _level_ground(at: Vector3, rect: Rect2) -> float:
	var ground := _average_height(rect)
	var reach := rect.size.length() * 0.5
	# Leave the ground under everything already built alone, out to the
	# next grid vertex so the slope between vertices doesn't tilt it either.
	var keep: Array[Rect2] = []
	for other: Rect2 in all_footprints():
		keep.append(other.grow(terrain.cell_size))
	terrain.flatten(Vector3(at.x, 0.0, at.z), reach, ground, 4.0, keep)
	_reseat(Vector3(at.x, 0.0, at.z), reach + 4.0)
	return ground


## The height a building of [param kind] at [param at] will stand at: its
## footprint's average, as [method place_site] levels it.
func ground_height(kind: BuildingDefs.Kind, at: Vector3, quarter := 0) -> float:
	if terrain == null:
		return at.y
	return _average_height(BuildingDefs.footprint_rect(at, BuildingDefs.size(kind), quarter))


func _average_height(rect: Rect2) -> float:
	var total := 0.0
	for u: float in [0.0, 0.5, 1.0]:
		for v: float in [0.0, 0.5, 1.0]:
			var p := rect.position + rect.size * Vector2(u, v)
			total += terrain.height_at(p.x, p.y)
	return total / 9.0


## Puts rooted trees and standing villagers back on the ground after it
## has been reshaped around [param center].
func _reseat(center: Vector3, radius: float) -> void:
	for node in get_tree().get_nodes_in_group("trees"):
		var tree_prop := node as TreeProp
		var p := tree_prop.global_position
		if tree_prop.rooted and _flat_distance(p, center) < radius:
			tree_prop.global_position.y = terrain.height_at(p.x, p.z) - 0.2
	for villager in villagers:
		var p := villager.global_position
		if villager.freeze and not villager.is_held and _flat_distance(p, center) < radius:
			villager.global_position.y = terrain.height_at(p.x, p.z)


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## [param female]: 1 a woman (or girl), 0 a man (or boy), -1 whichever the
## village is short of (a man when it's even).
func spawn_villager(at: Vector3, job: Jobs.Job, villager_name: String, child := false, female := -1) -> Villager:
	var villager := Villager.new()
	villager.villager_name = villager_name
	villager.is_child = child
	villager.female = female == 1 if female >= 0 else women_count(true) < living_count() - women_count(true)
	if job == Jobs.Job.SOLDIER:
		villager.female = false  # Armies are men only.
	villager.settlement = self
	villager.terrain = terrain
	villager.job = job
	villager.lifespan = Balance.ELDER_AGE + _rng.randf_range(Balance.OLD_AGE_MIN, Balance.OLD_AGE_MAX)
	if not child:
		villager.age = _rng.randf_range(Balance.CHILD_GROWTH_TIME, Balance.YOUNG_ADULT_AGE_MAX)
	villager.work_center = at
	if good and not is_converted:
		villager.hope = Balance.HOPE_GOOD_REST
	var ground := Vector3(at.x, terrain.height_at(at.x, at.z) if terrain else at.y, at.z)
	# Placed before it enters the tree: a frozen body moved afterwards, but
	# outside a physics step, is put back where the physics server first
	# saw it (the origin).
	villager.position = global_transform.affine_inverse() * ground if is_inside_tree() else ground
	add_child(villager)
	villager.global_position = ground
	_take_villager(villager)
	return villager


## Women (and with [param girls], girls too) among the living.
func women_count(girls := false) -> int:
	var n := 0
	for villager in villagers:
		if villager.female and villager.is_alive() and not villager.undead and (girls or not villager.is_child):
			n += 1
	return n


## Whether [param house] has a woman and a man to make a child with (the
## undead are past it).
static func has_parents(house: House) -> bool:
	var woman := false
	var man := false
	for resident in house.residents:
		if not is_instance_valid(resident) or resident.is_child or resident.undead or not resident.is_alive() or resident.is_elder():
			continue
		if resident.female:
			woman = true
		else:
			man = true
	return woman and man


func living_count() -> int:
	return villagers.size()


func _take_villager(villager: Villager) -> void:
	villager.settlement = self
	if villager.is_alive() and not villagers.has(villager):
		villagers.append(villager)
	villager.died.connect(_on_villager_died)
	villager.risen.connect(_on_villager_risen)
	var callback := _on_villager_gone.bind(villager)
	_exit_callbacks[villager] = callback
	villager.tree_exiting.connect(callback)


func _release_villager(villager: Villager) -> void:
	villagers.erase(villager)
	if villager.died.is_connected(_on_villager_died):
		villager.died.disconnect(_on_villager_died)
	if villager.risen.is_connected(_on_villager_risen):
		villager.risen.disconnect(_on_villager_risen)
	if _exit_callbacks.has(villager):
		if villager.tree_exiting.is_connected(_exit_callbacks[villager]):
			villager.tree_exiting.disconnect(_exit_callbacks[villager])
		_exit_callbacks.erase(villager)


## Takes [param villager] from whichever village they belonged to: a
## kidnapping, a defection or a conversion. Unless [param keep_job], they
## drop their old work and wait where they are; a home in their old
## village is given up.
func adopt(villager: Villager, keep_job := false) -> void:
	var old := villager.settlement
	if old == self:
		return
	if old and is_instance_valid(old):
		old._release_villager(villager)
	villager.settler = false  # Taken on the way: they settle where they are put.
	_take_villager(villager)
	if villager.has_home() and owner_of(villager.home) != self:
		villager.home.residents.erase(villager)
		villager.home = null
	if not keep_job:
		villager.set_job(Jobs.Job.NONE, villager.global_position)
	villager.refresh_look()


## Takes over everything [param other] has: its people, its buildings,
## its stores and the goods in them. [param other] is left an empty husk.
func absorb(other: Settlement) -> void:
	if other == self or other.is_converted:
		return
	other.is_converted = true
	# Buildings first, so that people keep their homes.
	for building: Node3D in other._footprints.keys():
		if not is_instance_valid(building):
			continue
		var rect: Rect2 = other._footprints[building]
		other._release_building(building)
		_take_building(building, rect)
		if building is Temple:
			(building as Temple).set_good(false)
		elif building is LandingCamp:
			(building as LandingCamp).recolour(good)
	# Its boats sail for the new owner, under the new owner's sails.
	if Fleet.current:
		for boat: Boat in Fleet.current.boats:
			if is_instance_valid(boat) and boat.village == other:
				boat.set_village(self)
	for villager in other.villagers.duplicate():
		adopt(villager, true)
	# The dead too, so that whoever raises them later gets them.
	for node in get_tree().get_nodes_in_group("corpses"):
		var body := node as Villager
		if body and body.settlement == other:
			other._release_villager(body)
			_take_villager(body)
	for kind: String in other.stock:
		add_resource(kind, other.stock[kind])
		other.stock[kind] = 0
	other.belief = 0.0
	other.set_physics_process(false)
	other.converted.emit(self)


func _on_villager_died(villager: Villager, cause: String) -> void:
	villagers.erase(villager)
	villager_died.emit(villager, cause)
	if villager.spectral:
		if not good:
			say(Quips.shade_gone(villager.villager_name, cause))
		return  # Nobody mourns a shade, or buries it.
	if good and cause == "plague" and not is_converted:
		# Their god let one of them die of it: faith wavers.
		devotion = maxf(devotion - Balance.PLAGUE_DEVOTION_LOSS, 0.0)
	if cause == "ritual":
		return  # The ritual announces itself, once for the whole ring.
	var altar := altar_at(get_tree(), villager.global_position)
	if altar:
		# Died on the slab: whatever the cause, the altar's god takes it.
		var taker := owner_of(altar)
		altar.receive(villager, taker if taker else self, cause != "sacrificed")
	else:
		if cause not in ["hanged", "tormented", "arena", "immured"]:
			say(Quips.death(villager.villager_name, cause))  # The gibbet, the pit and the arena tell of their own.
		_mourn(villager, cause)
	if villager.job in INHERITED_TRADES and not villager.undead:
		_vacancies.append({"job": villager.job, "center": villager.work_center, "home": villager.home, "dead": villager.villager_name})
		if _vacancies.size() > MAX_VACANCIES:
			_vacancies.pop_front()
		fill_vacancies()


## Trades that someone takes up when their worker dies.
const INHERITED_TRADES: Array[Jobs.Job] = [Jobs.Job.WOODCUTTER, Jobs.Job.QUARRIER, Jobs.Job.FARMER, Jobs.Job.FISHER, Jobs.Job.BUILDER, Jobs.Job.WORSHIPPER]
const MAX_VACANCIES := 12


## Gives the trades of the dead to idle adults: a housemate first, else
## whoever is nearest. A trade nobody can take waits for a child to grow up.
## Returns how many were taken up.
func fill_vacancies() -> int:
	var filled := 0
	for k: int in range(_vacancies.size() - 1, -1, -1):
		var vacancy: Dictionary = _vacancies[k]
		var heir := _heir_for(vacancy)
		if heir == null:
			continue
		heir.set_job(vacancy.job, vacancy.center)
		_vacancies.remove_at(k)
		filled += 1
		if not good:
			say(Quips.takes_up(heir.villager_name, vacancy.dead, vacancy.job))
	return filled


func _heir_for(vacancy: Dictionary) -> Villager:
	var best: Villager = null
	var best_score := INF
	for villager in villagers:
		if villager.job != Jobs.Job.NONE or villager.is_child or villager.undead or not villager.is_alive():
			continue
		if villager.is_preacher() or villager.broken or villager.is_held or not Jobs.can_take(villager, vacancy.job):
			continue
		var score := _flat_distance(villager.global_position, vacancy.center)
		if is_instance_valid(vacancy.home) and villager.home == vacancy.home:
			score -= 10000.0  # Family first.
		if score < best_score:
			best_score = score
			best = villager
	return best


## Gives a village's founders ages spread from young to old (a few already
## elders), so its generations overlap: they die, and free their beds for
## children, at different times rather than all at once.
static func mix_generations(people: Array[Villager], rng: RandomNumberGenerator) -> void:
	var order := range(people.size())
	for k: int in range(order.size() - 1, 0, -1):
		var swap := rng.randi_range(0, k)
		var held: int = order[k]
		order[k] = order[swap]
		order[swap] = held
	for k: int in people.size():
		var villager := people[order[k]]
		if villager.is_child:
			continue
		var share := (k + rng.randf()) / people.size()
		villager.age = minf(lerpf(Balance.CHILD_GROWTH_TIME, Balance.STARTING_AGE_MAX, share), villager.lifespan - Balance.OLD_AGE_MIN * 0.5)
		villager.refresh_look()


## What the despairing do (the player's village only; a good god keeps its
## people content): desert to a good village, riot against the god's
## buildings, or, broken, offer themselves at an altar. [param dt] is the
## seconds since the last look.
func despair_acts(dt: float) -> void:
	if good or not is_inside_tree():
		return
	_riot_check(dt)
	_desertions(dt)
	_volunteers(dt)


## In a cold snap, elders and the homeless may die of cold, unless
## something burning nearby keeps them warm. Returns how many died.
func freeze(dt: float) -> int:
	var w := Weather.current
	if w == null or not w.is_freezing():
		return 0
	var died := 0
	for villager: Villager in villagers.duplicate():
		if not villager.is_alive() or villager.undead or villager.is_held or villager.is_child:
			continue
		if not villager.is_elder() and villager.has_home():
			continue  # The young with a roof get by.
		if FireSystem.current and not FireSystem.current.burning_near(villager.global_position, Balance.COLD_WARMTH_RADIUS).is_empty():
			continue  # Something burning nearby keeps them warm.
		if _rng.randf() < Balance.COLD_DEATH_CHANCE * w.cold * dt:
			villager.die("cold")
			died += 1
	return died


func rioters() -> Array[Villager]:
	var out: Array[Villager] = []
	for villager in villagers:
		if villager.is_rioting():
			out.append(villager)
	return out


func _riot_check(dt: float) -> void:
	if not rioters().is_empty():
		return
	if _rioting:
		_rioting = false
		_riot_quiet = Balance.RIOT_COOLDOWN
		say(Quips.riot_over())
	_riot_quiet -= dt
	if _riot_quiet > 0.0:
		return
	var crowd: Array[Villager] = []
	for villager in villagers:
		if villager.despair >= Balance.RIOT_DESPAIR and not villager.broken and not villager.is_child and not villager.undead and not villager.is_devout() and not villager.confined() and not villager.is_marched():
			crowd.append(villager)
	if crowd.size() < Balance.RIOT_MIN_CROWD or crowd.size() < adult_count() * Balance.RIOT_SHARE:
		return
	# They blame the god: its temple first, then an altar, then the store.
	var target: Node3D = temple()
	if target == null and not altars().is_empty():
		target = altars()[0]
	if target == null:
		target = storehouse
	if target == null:
		return
	# A jailer takes the loudest of them first.
	var jail := prison_with_room()
	if jail:
		crowd.sort_custom(func(a: Villager, b: Villager) -> bool: return a.despair > b.despair)
		for i in mini(Balance.PRISON_RIOT_TAKEN, crowd.size() - Balance.RIOT_MIN_CROWD + 1):
			var ringleader: Villager = crowd.pop_front()
			if ringleader.march_to(jail):
				say(Quips.marched_in(ringleader.villager_name, "riot"))
	var joined := 0
	for villager in crowd:
		if villager.join_riot(target):
			joined += 1
	if joined > 0:
		_rioting = true
		say(Quips.riot(joined, building_word(target)))
		Sound.play(&"crowd_scream", target.global_position, -8.0)


## One of this village's prisons with a jailer at the gate and a cell free,
## or null.
func prison_with_room() -> Prison:
	for node in get_tree().get_nodes_in_group("prisons"):
		var jail := node as Prison
		if jail and owner_of(jail) == self and jail.has_jailer() and jail.has_room() and not jail.is_queued_for_deletion():
			return jail
	return null


func _desertions(dt: float) -> void:
	var refuge: Settlement = null
	var best := INF
	for node in get_tree().get_nodes_in_group("rivals"):
		var rival := node as Settlement
		if rival and rival.good and not rival.is_converted and rival.guardian and rival.storehouse:
			var d := _flat_distance(rival.storehouse.global_position, storehouse.global_position if storehouse else Vector3.ZERO)
			if d < best:
				best = d
				refuge = rival
	if refuge == null:
		return
	for villager in villagers.duplicate():
		if villager.despair < Balance.DESERT_DESPAIR or villager.broken or villager.is_child or villager.undead or villager.is_devout():
			continue
		if not villager.is_on_foot() or villager.is_rioting() or villager.state == Villager.State.RAIDING or villager.is_held or villager.confined() or villager.is_marched():
			continue
		var chance: float = Balance.DESERT_CHANCE * (villager.despair - Balance.DESERT_DESPAIR) / (1.0 - Balance.DESERT_DESPAIR)
		if _rng.randf() < chance * dt:
			# A village with a jailer catches its deserters at the edge of town.
			var jail := prison_with_room()
			if jail and villager.march_to(jail):
				say(Quips.marched_in(villager.villager_name, "desert"))
				continue
			say(Quips.deserted(villager.villager_name, refuge.village_name))
			refuge.guardian.defect(villager, false)


func _volunteers(dt: float) -> void:
	var all := altars()
	if all.is_empty():
		return
	for villager in villagers:
		if not villager.broken or villager.state != Villager.State.IDLE or _rng.randf() >= Balance.VOLUNTEER_CHANCE * dt:
			continue
		var nearest: Altar = null
		var best := Balance.VOLUNTEER_REACH
		for altar in all:
			var d := _flat_distance(altar.global_position, villager.global_position)
			if d < best:
				best = d
				nearest = altar
		if nearest:
			villager.volunteer(nearest)


## The dead's housemates and friends nearby go and kneel by the body.
func _mourn(body: Villager, cause: String) -> void:
	if body.undead or body.stranger or cause in ["decayed", "ritual", "sacrificed"]:
		return  # Nobody mourns a castaway (roadmap 73).
	var home: Node3D = body.home if body.home != null and is_instance_valid(body.home) else null
	var said := false
	for villager in villagers:
		if villager == body or not villager.is_alive():
			continue
		if (home == null or villager.home != home) and not villager.friends.has(body):
			continue
		if _flat_distance(villager.global_position, body.global_position) > Balance.MOURN_RADIUS:
			continue
		if villager.mourn(body) and not said:
			said = true
			if not good:
				say(Quips.mourning(villager.villager_name, body.villager_name))


## Now and then an idle mourner visits the grave of someone they lost.
func visit_graves() -> void:
	if not is_inside_tree():
		return
	# A graveyard's graves draw them more, and most of all at dusk.
	var dusk := DayNight.current != null and DayNight.current.is_night(1.5) and not DayNight.current.is_night()
	var boost := Balance.GRAVEYARD_DUSK_BOOST if dusk else Balance.GRAVEYARD_VISIT_BOOST
	for villager in villagers:
		if villager.bereaved.is_empty() or villager.state != Villager.State.IDLE or _rng.randf() > Balance.GRAVE_VISIT_CHANCE * boost:
			continue
		var found := false
		for node in get_tree().get_nodes_in_group("graves"):
			var grave := node as Grave
			if grave and villager.bereaved.has(grave.buried_name) and _flat_distance(grave.global_position, villager.global_position) < Balance.MOURN_RADIUS:
				if grave.plot >= 0 or _rng.randf() < 1.0 / boost:
					villager.visit_grave(grave)
				found = true
				break
		if not found:
			_forget_the_gone(villager)


## Lets go of those [param villager] mourns who lie nowhere now, neither
## unburied nor in a grave: the grave has sunk away, and so, slowly, has the
## grief. One far off, or not yet buried, is still mourned.
func _forget_the_gone(villager: Villager) -> void:
	var lying := {}
	for node in get_tree().get_nodes_in_group("graves"):
		var grave := node as Grave
		if grave and not grave.is_queued_for_deletion():
			lying[grave.buried_name] = true
	for node in get_tree().get_nodes_in_group("corpses"):
		var body := node as Villager
		if body and not body.is_queued_for_deletion():
			lying[body.villager_name] = true
	for k in range(villager.bereaved.size() - 1, -1, -1):
		if not lying.has(villager.bereaved[k]):
			villager.bereaved.remove_at(k)


## The altar of any village whose slab is under [param point], or null.
static func altar_at(scene_tree: SceneTree, point: Vector3) -> Altar:
	for node in scene_tree.get_nodes_in_group("altars"):
		var altar := node as Altar
		if altar.is_queued_for_deletion():
			continue
		if altar.is_on_slab(point) and absf(point.y - altar.global_position.y) < 4.0:
			return altar
	return null


func _on_villager_risen(villager: Villager) -> void:
	if good and player and is_instance_valid(player):
		# Raised by the evil god, they serve the evil god.
		player.adopt(villager, true)
		return
	if not villagers.has(villager):
		villagers.append(villager)


func _on_villager_gone(villager: Villager) -> void:
	villagers.erase(villager)
	_exit_callbacks.erase(villager)


# --- A good village's faith ---------------------------------------------

## Worship deepens devotion; awe fades. When awe overtakes devotion, or the
## village is empty, the player's village takes it over.
func _keep_faith(delta: float) -> void:
	if is_converted:
		return
	var praying := 0
	for villager in villagers:
		if villager.job == Jobs.Job.WORSHIPPER and villager.is_working():
			praying += 1
	devotion = minf(devotion + praying * Balance.DEVOTION_PER_WORSHIPPER * delta, maxf(devotion, Balance.DEVOTION_MAX))
	awe = maxf(awe - Balance.AWE_DECAY * delta, 0.0)
	_watch_hope()
	if player == null or not is_instance_valid(player) or player.is_converted:
		return
	if villagers.is_empty():
		Events.say(Quips.village_emptied(village_name))
		player.absorb(self)
	elif awe >= devotion and awe >= Balance.AWE_TO_CONVERT:
		if hope_broken():
			Events.say(Quips.village_converted(village_name))
			player.absorb(self)
		elif Time.get_ticks_msec() / 1000.0 - _hope_holds_said > 60.0:
			_hope_holds_said = Time.get_ticks_msec() / 1000.0
			Events.say(Quips.hope_holds_out(village_name))


## Tells of a good village's hope giving out, or coming back.
func _watch_hope() -> void:
	if villagers.is_empty():
		return
	var hope := average_hope()
	if _hope_broken == -1:
		_hope_broken = 1 if hope < Balance.HOPE_HOLDS else 0
	elif _hope_broken == 0 and hope < Balance.HOPE_HOLDS:
		_hope_broken = 1
		Events.say(Quips.hope_breaks(village_name))
		var shrine := temple()
		Sound.play(&"hope_breaks", shrine.global_position if shrine else (storehouse.global_position if storehouse else Vector3.ZERO))
	elif _hope_broken == 1 and hope >= Balance.HOPE_HOLDS + Balance.HOPE_RALLY:
		_hope_broken = 0
		Events.say(Quips.hope_returns(village_name))
