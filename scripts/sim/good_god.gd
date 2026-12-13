class_name GoodGod
extends Node
## The rival good god, who looks after one [Settlement]: it heals the
## village's sick, rains on its fires, turns aside soldiers' blows, trains
## an army of defenders who stand guard and fight off raiders, sends the
## rest of its people running from them, sends raiding parties against the
## evil god's village, and now and then sends a missionary to talk the
## evil god's most miserable followers round. It
## pays for all of it with its village's belief. It stops once the village
## is converted.

var settlement: Settlement

var _heal_timer := 0.0
var _bless_timer := Balance.GOOD_BLESS_INTERVAL
var _last_bless_message := -INF
var _rain_timer := 0.0
var _mission_timer := Balance.MISSIONARY_INTERVAL
var _flee_timer := 0.0
var _train_timer := 0.0
var _idle_timer := 0.0
var _plan_timer := Balance.GOOD_PLAN_INTERVAL
var _providence_timer := Balance.GOOD_PROVIDENCE_INTERVAL
var _out_of_cures := false  # Said once, until it can pay again.
var _raid_timer := Balance.GOOD_RAID_FIRST
## What the evil god has done to the village lately (awe it struck, buildings
## it wrecked); at GOOD_GRIEVANCE_RAID the next raid is brought forward.
var grievance := 0.0
## Daughter villages (Magpie, 2026-12-13): main sets this to a Callable
## (mother: Settlement, spot: Vector3, people: Array) -> Settlement that
## founds one; unset, no village sends settlers out.
static var daughter_founder: Callable
## Daughter villages this one has founded.
var daughters := 0
## The settlers on their way to found one, and where they're going.
var settlers: Array[Villager] = []
var settler_spot := Vector3.INF
var _settler_age := 0.0
var _expand_timer := Balance.GOOD_EXPAND_CHECK
## Seconds before this village may send settlers out again.
var expand_cooldown := Balance.GOOD_EXPAND_COOLDOWN
var _seen_awe := -1.0
var _seen_buildings := -1
## Seconds until it will next send a party to break its people out of a prison.
var _rescue_timer := 20.0
var _prophet_timer := Balance.GOOD_PROPHET_CHECK
## Seconds before it will raise another prophet after losing one.
var _prophet_cooldown := 0.0
var _had_prophet := false
## Raiding parties sent so far: each is one stronger than the last.
var raids_sent := 0
## The highest threat level announced so far (see threat_level).
var _announced_threat := 0
var _alarm_quiet := INF
var _last_shield_message := -INF
var _last_providence_message := -INF
var _last_ally_message := -INF
var _rng := RandomNumberGenerator.new()

## The missionary out now, if any, and how their visit is going.
var missionary: Villager
var _preach_time := 0.0
var _converts := 0
var _arrived := false
var _going_home := false
var _mission_age := 0.0
## The missionary's own job, to go back to afterwards.
var _home_job := Jobs.Job.NONE
var _home_center := Vector3.ZERO
## The share of its defenders it hands bows rather than spears (later good
## gods field archers: Balance.SUCCESSOR_ARCHERS).
var archer_share := 0.0
## The god's own hand, which comes down to show where it works.
var hand: GoodHand


func _ready() -> void:
	_rng.seed = 9091
	if settlement:
		settlement.guardian = self
	hand = GoodHand.new()
	hand.name = "Hand"
	hand.god = self
	add_child(hand)


## Sends the god's hand down to [param point] to show it working there.
func reach(point: Vector3) -> void:
	if hand and is_instance_valid(hand):
		hand.touch(point)


func _physics_process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	if settlement == null or not is_instance_valid(settlement) or settlement.is_converted:
		_end_mission()
		if not settlers.is_empty():
			_call_settlers_back()
		return
	expand_cooldown = maxf(expand_cooldown - dt, 0.0)
	if settlers.is_empty():
		_expand_timer -= dt
		if _expand_timer <= 0.0:
			_expand_timer = Balance.GOOD_EXPAND_CHECK
			send_settlers()
	else:
		_tend_settlers(dt)
	_heal_timer -= dt
	if _heal_timer <= 0.0:
		_heal_timer = Balance.GOOD_HEAL_INTERVAL
		heal()
	_bless_timer -= dt
	if _bless_timer <= 0.0:
		# A village whose hope has given out is blessed twice as often.
		_bless_timer = Balance.GOOD_BLESS_INTERVAL * (0.5 if settlement.hope_broken() else 1.0)
		bless()
	_rain_timer -= dt
	if _rain_timer <= 0.0:
		_rain_timer = Balance.GOOD_RAIN_INTERVAL
		rain_on_fires()
	_train_timer -= dt
	if _train_timer <= 0.0:
		_train_timer = Balance.GOOD_TRAIN_INTERVAL / (1.0 + threat_level() * 0.5)
		train_defender()
	_notice_threat()
	_idle_timer -= dt
	if _idle_timer <= 0.0:
		_idle_timer = Balance.GOOD_IDLE_INTERVAL
		put_idle_to_work()
	_plan_timer -= dt
	if _plan_timer <= 0.0:
		_plan_timer = Balance.GOOD_PLAN_INTERVAL
		plan_growth()
	_providence_timer -= dt
	if _providence_timer <= 0.0:
		_providence_timer = Balance.GOOD_PROVIDENCE_INTERVAL
		provide()
	_nurse_grievance(dt)
	_raid_timer -= dt
	if _raid_timer <= 0.0:
		# If it can't go now (no army, no belief, no food), it tries again soon.
		_raid_timer = raid_interval() if not send_raid().is_empty() else 20.0
	_rescue_timer -= dt
	if _rescue_timer <= 0.0:
		_rescue_timer = Balance.GOOD_RESCUE_INTERVAL if not send_rescue().is_empty() else 20.0
	_alarm_quiet += dt
	_flee_timer -= dt
	if _flee_timer <= 0.0:
		_flee_timer = 0.5
		call_to_arms()
		plan_pest_house()
		man_towers()
		scatter_from_raiders()
		recall_soldiers()
	if _had_prophet and Prophet.of_village(settlement) == null:
		_had_prophet = false  # Lost: the wait starts now, not at the next check.
		_prophet_cooldown = Balance.GOOD_PROPHET_COOLDOWN
	_prophet_cooldown = maxf(_prophet_cooldown - dt, 0.0)
	_prophet_timer -= dt
	if _prophet_timer <= 0.0:
		_prophet_timer = Balance.GOOD_PROPHET_CHECK
		raise_prophet()
	if missionary:
		_tend_mission(dt)
	else:
		_mission_timer -= dt
		if _mission_timer <= 0.0:
			_mission_timer = Balance.MISSIONARY_INTERVAL
			send_missionary()


## How many the village keeps at prayer: GOOD_WORSHIPPERS, and one more
## for every GOOD_PEOPLE_PER_WORSHIPPER people.
func worshipper_limit() -> int:
	return maxi(Balance.GOOD_WORSHIPPERS, settlement.living_count() / Balance.GOOD_PEOPLE_PER_WORSHIPPER)


## Whether the village is ready to found a daughter village: big
## (GOOD_EXPAND_PEOPLE), well fed, with belief to spare, no daughter sent
## lately and fewer than GOOD_MAX_DAUGHTERS of them, no fighting at home,
## and fewer than GOOD_MAX_VILLAGES good villages standing on the island.
func can_expand() -> bool:
	if not daughter_founder.is_valid() or not settlers.is_empty() or expand_cooldown > 0.0:
		return false
	if daughters >= Balance.GOOD_MAX_DAUGHTERS or settlement.storehouse == null:
		return false
	var living := settlement.living_count()
	if living < Balance.GOOD_EXPAND_PEOPLE or settlement.belief < Balance.GOOD_EXPAND_BELIEF + Balance.GOOD_EXPAND_BELIEF_COST:
		return false
	if int(settlement.stock.get("food", 0)) < living * Balance.GOOD_FOOD_PER_HEAD + Balance.GOOD_EXPAND_FOOD_COST:
		return false
	if _alarm_quiet < 60.0:
		return false
	var standing := 0
	for node in settlement.get_tree().get_nodes_in_group("rivals"):
		var village := node as Settlement
		if village and not village.is_converted and not village.is_queued_for_deletion():
			standing += 1
	return standing < Balance.GOOD_MAX_VILLAGES


## Where a daughter village would go: open, fairly flat ground
## GOOD_EXPAND_NEAR to GOOD_EXPAND_FAR from the store, on the same land,
## GOOD_EXPAND_CLEARANCE beyond everyone's influence, leaning towards the
## evil village. INF if there's nowhere.
func expansion_spot() -> Vector3:
	var terrain := settlement.terrain
	var store := settlement.storehouse
	if terrain == null or store == null:
		return Vector3.INF
	var home := store.global_position
	var land := terrain.landmass_at(home.x, home.z)
	var avoid: Array[Vector3] = []
	for node in settlement.get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village and not village.is_queued_for_deletion():
			avoid.append_array(village.influence_circles())
	var enemy := Vector3.INF
	var player := Settlement.player
	if player and is_instance_valid(player) and player != settlement and player.storehouse:
		enemy = player.storehouse.global_position
	var best := Vector3.INF
	var best_score := INF
	var ring := Balance.GOOD_EXPAND_NEAR
	while ring <= Balance.GOOD_EXPAND_FAR:
		for k: int in 16:
			var a := k * TAU / 16.0 + ring * 0.01
			var x := home.x + cos(a) * ring
			var z := home.z + sin(a) * ring
			var h := terrain.height_at(x, z)
			if h <= 2.5 or h >= 12.0 or terrain.landmass_at(x, z) != land:
				continue
			var clear := INF
			for c in avoid:
				clear = minf(clear, Vector2(x - c.x, z - c.y).length() - c.z)
			if clear < Balance.GOOD_EXPAND_CLEARANCE:
				continue
			var rough := 0.0
			for o: Vector2 in [Vector2(10, 0), Vector2(-10, 0), Vector2(0, 10), Vector2(0, -10), Vector2(16, 16), Vector2(-16, -16)]:
				var oh := terrain.height_at(x + o.x, z + o.y)
				rough += absf(oh - h) + (20.0 if oh < 1.0 else 0.0)
			var score := rough
			if enemy != Vector3.INF:
				score += Vector2(x - enemy.x, z - enemy.z).length() * Balance.GOOD_EXPAND_LEAN
			if score < best_score:
				best_score = score
				best = Vector3(x, h, z)
		ring += 20.0
	return best


## Sends GOOD_SETTLERS of the village's people, men and women alike, off to
## found a daughter village, if it can (can_expand) and there is ground for
## one. The village pays belief and food for it. Returns the settlers.
func send_settlers() -> Array[Villager]:
	var party: Array[Villager] = []
	if not can_expand():
		return party
	var spot := expansion_spot()
	if spot == Vector3.INF:
		return party
	var men: Array[Villager] = []
	var women: Array[Villager] = []
	for v in settlement.villagers:
		if not _can_be_moved(v) or v.is_elder() or v.spy_for:
			continue
		if v.job in [Jobs.Job.SOLDIER, Jobs.Job.WORSHIPPER, Jobs.Job.BUILDER]:
			continue
		(women if v.female else men).append(v)
	var by_spareness := func(a: Villager, b: Villager) -> bool: return _spareness(a) < _spareness(b)
	men.sort_custom(by_spareness)
	women.sort_custom(by_spareness)
	while party.size() < Balance.GOOD_SETTLERS and not (men.is_empty() and women.is_empty()):
		var from := women if (party.size() % 2 == 0 and not women.is_empty()) or men.is_empty() else men
		party.append(from.pop_front())
	if party.size() < Balance.GOOD_SETTLERS_MIN:
		party.clear()
		return party
	settlement.spend_belief(Balance.GOOD_EXPAND_BELIEF_COST)
	settlement.take_resource("food", Balance.GOOD_EXPAND_FOOD_COST)
	for v in party:
		if v.has_home():
			v.home.residents.erase(v)
			v.home = null
		v.settler = true
		v.hunger = 0.0  # They set out with full bellies and a bundle each.
		v.order_move(_settler_place(spot, party.find(v)))
	settlers = party
	settler_spot = spot
	_settler_age = 0.0
	reach(spot)
	Settlement.tell(settlement, Quips.good_settlers_out(settlement.village_name, party.size()))
	return party


## Where settler number [param k] waits at [param spot].
static func _settler_place(spot: Vector3, k: int) -> Vector3:
	var a := k * TAU / maxf(Balance.GOOD_SETTLERS, 1.0)
	return spot + Vector3(cos(a), 0.0, sin(a)) * 3.0


## Keeps the settlers going: the dead, the stolen and the held drop out,
## the strays are sent on again, and once all are there (or enough after
## GOOD_SETTLE_WAIT) the village is founded. Too few, or too long on the
## road (GOOD_SETTLE_GIVE_UP), and they come home. Returns the new village.
func _tend_settlers(dt: float) -> Settlement:
	_settler_age += dt
	var kept: Array[Villager] = []
	for v in settlers:
		if is_instance_valid(v) and v.is_alive() and v.settler and v.settlement == settlement:
			kept.append(v)
		elif is_instance_valid(v):
			v.settler = false  # Dead, or stolen away: off the road for good.
	settlers = kept
	if settlers.size() < Balance.GOOD_SETTLERS_KEEP or _settler_age > Balance.GOOD_SETTLE_GIVE_UP:
		_call_settlers_back(true)
		return null
	var there: Array[Villager] = []
	for k: int in settlers.size():
		var v := settlers[k]
		if _flat_distance(v.global_position, settler_spot) <= Balance.GOOD_SETTLE_RADIUS:
			there.append(v)
		elif v.state == Villager.State.IDLE and v.is_on_foot() and not v.is_held:
			v.order_move(_settler_place(settler_spot, k))
	if there.size() < settlers.size() and not (_settler_age > Balance.GOOD_SETTLE_WAIT and there.size() >= Balance.GOOD_SETTLERS_KEEP):
		return null
	return found_daughter(there)


## Founds the daughter village at the settlers' spot with [param people];
## anyone left on the road comes home. Returns it, or null if it couldn't be.
func found_daughter(people: Array[Villager]) -> Settlement:
	var daughter: Settlement = daughter_founder.call(settlement, settler_spot, people) if daughter_founder.is_valid() else null
	if daughter == null:
		_call_settlers_back(true)
		return null
	daughters += 1
	expand_cooldown = Balance.GOOD_EXPAND_COOLDOWN
	_call_settlers_back()
	Settlement.tell(daughter, Quips.good_daughter_founded(daughter.village_name, settlement.village_name))
	return daughter


## The settlers still on the road give it up and go back to ordinary life.
func _call_settlers_back(say := false) -> void:
	var any := false
	for v in settlers:
		if is_instance_valid(v) and v.settler:
			v.settler = false
			any = true
			if v.is_alive() and v.settlement == settlement:
				v.set_job(Jobs.Job.NONE, v.global_position)
	settlers.clear()
	settler_spot = Vector3.INF
	if say and any and settlement and is_instance_valid(settlement):
		Settlement.tell(settlement, Quips.good_settlers_gave_up(settlement.village_name))


## Keeps count of the village's wrongs: awe it took since the last look and
## buildings it lost, each GOOD_GRIEVANCE_PER_BUILDING. Grievance fades by
## GOOD_GRIEVANCE_FADE a second; once it reaches GOOD_GRIEVANCE_RAID the
## next raid sets out within GOOD_VENGEANCE_DELAY seconds, and it starts again.
## Returns whether a raid was brought forward.
func _nurse_grievance(dt: float) -> bool:
	var awe: float = settlement.awe
	var standing := 0
	for b in settlement.buildings:
		if is_instance_valid(b):
			standing += 1
	if _seen_awe >= 0.0 and awe > _seen_awe:
		grievance += awe - _seen_awe
	if _seen_buildings >= 0 and standing < _seen_buildings:
		grievance += (_seen_buildings - standing) * Balance.GOOD_GRIEVANCE_PER_BUILDING
	_seen_awe = awe
	_seen_buildings = standing
	grievance = maxf(grievance - Balance.GOOD_GRIEVANCE_FADE * dt, 0.0)
	if grievance < Balance.GOOD_GRIEVANCE_RAID:
		return false
	grievance = 0.0
	if _raid_timer <= Balance.GOOD_VENGEANCE_DELAY:
		return false
	_raid_timer = Balance.GOOD_VENGEANCE_DELAY
	Settlement.tell(settlement, Quips.good_vengeance(settlement.village_name))
	return true


## Providence: while the village's building sites want more wood than its
## store holds, the good god pays GOOD_PROVIDENCE_COST belief to set
## GOOD_PROVIDENCE_WOOD wood at its store, its hand coming down there.
## Returns the wood given.
func provide() -> int:
	var store := settlement.storehouse
	if store == null or not is_instance_valid(store):
		return 0
	if int(shortfall().wood) <= int(settlement.stock.get("wood", 0)):
		return 0
	if not settlement.spend_belief(Balance.GOOD_PROVIDENCE_COST):
		return 0
	settlement.add_resource("wood", Balance.GOOD_PROVIDENCE_WOOD)
	reach(store.global_position + Vector3.UP * 2.0)
	if Time.get_ticks_msec() * 0.001 - _last_providence_message > Balance.GOOD_PROVIDENCE_QUIET:
		_last_providence_message = Time.get_ticks_msec() * 0.001
		Settlement.tell(settlement, Quips.good_providence(settlement.village_name))
	return Balance.GOOD_PROVIDENCE_WOOD


## Answers the player's prophet with one of its own: once the player has
## a prophet, the good god anoints its most hopeful villager (for
## GOOD_PROPHET_COST belief), unless it has one already or lost one less
## than GOOD_PROPHET_COOLDOWN seconds ago. Returns the new prophet, if any.
func raise_prophet() -> Prophet:
	var mine := Prophet.of_village(settlement)
	if mine:
		_had_prophet = true
		return null
	if _had_prophet:
		_had_prophet = false
		_prophet_cooldown = Balance.GOOD_PROPHET_COOLDOWN
	if _prophet_cooldown > 0.0:
		return null
	var player := Settlement.player
	if player == null or not is_instance_valid(player) or Prophet.of_village(player) == null:
		return null
	if settlement.belief < Balance.GOOD_PROPHET_COST:
		return null
	var chosen := Prophet.candidate(settlement)
	if chosen == null:
		return null
	settlement.spend_belief(Balance.GOOD_PROPHET_COST)
	_had_prophet = true
	reach(chosen.global_position)
	return Prophet.anoint(chosen, true)


## Cures the village's sick and those still incubating, as far as its
## belief goes. Returns how many were cured.
## A good god only sees suffering: those still carrying it unknowing are
## left alone until it shows. It tends them one at a time (GOOD_HEALS_PER_ROUND),
## the nearest to death first, so a big enough outbreak outruns it.
func heal() -> int:
	var patients: Array[Villager] = []
	for villager in settlement.villagers:
		if villager.health == Villager.Health.SICK and villager.is_alive():
			patients.append(villager)
	patients.sort_custom(func(a: Villager, b: Villager) -> bool: return a.health_time < b.health_time)
	var cured := 0
	var unpaid := 0
	for villager in patients:
		if cured >= Balance.GOOD_HEALS_PER_ROUND:
			break
		if not settlement.spend_belief(Balance.GOOD_HEAL_COST):
			unpaid += 1
			break
		villager.health = Villager.Health.IMMUNE
		villager.on_recover()
		Effects.blessing(settlement, villager.global_position + Vector3.UP)
		reach(villager.global_position)
		settlement.hearten(villager, Balance.HOPE_BLESSING)
		cured += 1
	if cured > 0:
		Events.say(Quips.good_healed(cured, settlement.village_name))
	if unpaid > 0 and not _out_of_cures:
		Events.say(Quips.good_out_of_cures(settlement.village_name))
	_out_of_cures = unpaid > 0
	if patients.is_empty():
		heal_sister()
	return cured


## A god with nobody sick at home cures one of a sister village's sick
## (roadmap 75), at ALLY_HEAL_SHARE of the usual price, its own hand coming
## down there. Returns who was cured, or null.
func heal_sister() -> Villager:
	var chosen: Villager = null
	for sister in Alliance.sisters(settlement):
		for villager in sister.villagers:
			if villager.health == Villager.Health.SICK and villager.is_alive():
				if chosen == null or villager.health_time < chosen.health_time:
					chosen = villager
	if chosen == null or not settlement.spend_belief(Balance.GOOD_HEAL_COST * Balance.ALLY_HEAL_SHARE):
		return null
	chosen.health = Villager.Health.IMMUNE
	chosen.on_recover()
	Effects.blessing(chosen.settlement, chosen.global_position + Vector3.UP)
	reach(chosen.global_position)
	chosen.settlement.hearten(chosen, Balance.HOPE_BLESSING)
	_tell_ally(Quips.ally_healed(settlement.village_name, chosen.settlement.village_name))
	return chosen


## Turns aside a blow at a sister village's [param villager] its own god
## couldn't pay for (roadmap 75). Returns whether it did.
func cover(villager: Villager) -> bool:
	if settlement == null or settlement.is_converted or not Alliance.allied(settlement, villager.settlement):
		return false
	if not settlement.spend_belief(Balance.SHIELD_COST):
		return false
	Effects.blessing(villager.settlement, villager.global_position + Vector3.UP)
	reach(villager.global_position)
	villager.settlement.hearten(villager, Balance.HOPE_BLESSING * 0.6)
	_tell_ally(Quips.ally_shielded(settlement.village_name, villager.villager_name))
	return true


## A line about helping a sister, now and then at most.
func _tell_ally(text: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_ally_message > Balance.ALLY_NEWS_GAP:
		_last_ally_message = now
		Events.say(text)


## Blesses the least hopeful adult in the village, if any is below
## HOPE_BLESS_BELOW and the god can pay: their hope lifts, and a little
## of everyone's around them. Returns who was blessed, or null.
func bless() -> Villager:
	var chosen: Villager
	for villager in settlement.villagers:
		if villager.is_child or villager.undead or villager.is_held or not villager.is_alive() or villager.missionary:
			continue
		if villager.hope >= Balance.HOPE_BLESS_BELOW:
			continue
		if chosen == null or villager.hope < chosen.hope:
			chosen = villager
	if chosen == null or not settlement.spend_belief(Balance.GOOD_BLESS_COST):
		return null
	Effects.blessing(settlement, chosen.global_position + Vector3.UP)
	reach(chosen.global_position)
	settlement.hearten(chosen, Balance.HOPE_BLESSING)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_bless_message > 45.0:
		_last_bless_message = now
		Events.say(Quips.blessed(chosen.villager_name, settlement.village_name))
	return chosen


## Turns aside a killing blow at [param villager], if the village can pay.
func shield(villager: Villager) -> bool:
	if settlement == null or settlement.is_converted or villager.settlement != settlement:
		return false
	if not settlement.spend_belief(Balance.SHIELD_COST):
		# A sister god pays, if one can (roadmap 75).
		for sister in Alliance.sisters(settlement):
			if sister.guardian and is_instance_valid(sister.guardian) and sister.guardian.cover(villager):
				return true
		return false
	Effects.blessing(settlement, villager.global_position + Vector3.UP)
	reach(villager.global_position)
	settlement.hearten(villager, Balance.HOPE_BLESSING * 0.6)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_shield_message > 20.0:
		_last_shield_message = now
		Events.say(Quips.shielded(villager.villager_name))
	return true


## The village's defenders: its soldiers.
func defenders() -> Array[Villager]:
	var list: Array[Villager] = []
	for villager in settlement.villagers:
		if villager.job == Jobs.Job.SOLDIER and villager.is_alive():
			list.append(villager)
	return list


## What the next defender is handed: a bow while fewer than
## [member archer_share] of the defenders have one, otherwise a spear.
func next_arms() -> Jobs.Arms:
	var all := defenders()
	var bows := 0
	for v in all:
		if v.arms == Jobs.Arms.BOW:
			bows += 1
	return Jobs.Arms.BOW if bows < roundi(archer_share * all.size()) else Jobs.Arms.SPEAR


## How many defenders the village wants: a share of its adults.
func army_target() -> int:
	var most := Balance.GOOD_ARMY_MAX + Balance.THREAT_ARMY * floori(threat_level())
	return mini(most, roundi(settlement.adult_count() * Balance.GOOD_ARMY_SHARE))


## How dangerous the evil god's village looks: its adults, with soldiers
## counting extra.
func threat() -> float:
	var player := Settlement.player
	if player == null or not is_instance_valid(player) or player == settlement or player.is_converted:
		return 0.0
	var total := 0.0
	for v in player.villagers:
		if v.is_alive() and not v.is_child:
			total += Balance.THREAT_PER_SOLDIER if v.job == Jobs.Job.SOLDIER else 1.0
	return total


## The threat as a level from 0 (a small, harmless village) to
## THREAT_MAX_LEVEL; it scales the army and the raids. Fractional.
func threat_level() -> float:
	return clampf((threat() - Balance.THREAT_BASE) / Balance.THREAT_STEP, 0.0, Balance.THREAT_MAX_LEVEL)


## Seconds until the next raid after one sets out.
func raid_interval() -> float:
	return Balance.GOOD_RAID_INTERVAL / (1.0 + threat_level() * Balance.THREAT_HASTE) * IslandRules.raid_delay()


## Turns one calm adult into a defender, if the village wants more, can pay
## and can feed them. Returns the new defender, or null.
func train_defender() -> Villager:
	if defenders().size() >= army_target() or settlement.stock.food < Balance.GOOD_TRAIN_MIN_FOOD:
		return null
	if settlement.belief < Balance.GOOD_TRAIN_COST:
		return null
	var chosen: Villager = null
	var short := shortfall()
	var waiting := {
		Jobs.Job.WOODCUTTER: int(short.wood) > int(settlement.stock.get("wood", 0)),
		Jobs.Job.QUARRIER: int(short.stone) > int(settlement.stock.get("stone", 0)),
	}
	for villager in settlement.villagers:
		if villager.is_child or villager.undead or villager.is_held or villager.broken or villager.is_preacher() or villager.female or villager.is_elder() or villager.spy_for or villager.settler:
			continue
		if waiting.get(villager.job, false):
			continue  # A building is waiting on what they fetch.
		if villager.job == Jobs.Job.BUILDER and settlement.builder_count() <= _open_sites():
			continue  # Every site keeps its builder.
		if villager.job in [Jobs.Job.WORSHIPPER, Jobs.Job.SOLDIER] or not villager.is_on_foot() or villager.fear > 0.5:
			continue
		if villager.state in [Villager.State.FIREFIGHTING, Villager.State.BURYING, Villager.State.RAIDING] or villager.is_bedridden():
			continue
		if chosen == null or _spareness(villager) < _spareness(chosen):
			chosen = villager  # The idle first, the food-gatherers last.
	if chosen == null:
		return null
	settlement.spend_belief(Balance.GOOD_TRAIN_COST)
	var trade := chosen.job
	var trade_center := chosen.work_center
	chosen.set_job(Jobs.Job.SOLDIER, guard_post(defenders().size()))
	chosen.arm_with(next_arms())
	if trade in [Jobs.Job.FARMER, Jobs.Job.FISHER]:
		_hand_over(trade, trade_center)
	Settlement.tell(settlement, Quips.good_recruit(chosen.villager_name))
	return chosen


## Idle hands in the good village go where they're needed: to an unbuilt
## building if nobody is building it, to the woods or the rocks while a
## building waits for wood or stone (GOOD_GATHERERS of each at most), to
## the shrine when the store is full of food (GOOD_WORSHIPPERS at most),
## otherwise to the fields while they have room, and otherwise to the
## shore to fish. Returns how many were put to work.
func put_idle_to_work() -> int:
	var fields: Array[Node3D] = []
	for child in settlement.get_children():
		if child is Field:
			fields.append(child)
	var count := {}
	for villager in settlement.villagers:
		if villager.is_alive():
			count[villager.job] = count.get(villager.job, 0) + 1
	var short := shortfall()
	var home := settlement.storehouse.global_position if settlement.storehouse else Vector3.ZERO
	_lay_off_surplus(count)
	var shrine := settlement.temple()
	var fed: bool = settlement.stock.get("food", 0) >= settlement.living_count() * Balance.GOOD_FOOD_PER_HEAD
	var unbuilt: ConstructionSite = null
	for site in settlement.sites:
		if is_instance_valid(site):
			unbuilt = site
			break
	var open_sites := _open_sites()
	var yard: Node3D = null
	var slipway: Shipyard = null
	for building in settlement.buildings:
		if is_instance_valid(building) and building is Graveyard and yard == null:
			yard = building
		if is_instance_valid(building) and building is Shipyard and slipway == null and (building as Shipyard).can_be_worked():
			slipway = building
	var put := 0
	for villager in settlement.villagers:
		if villager.job != Jobs.Job.NONE or villager.is_child or villager.undead or not villager.is_alive():
			continue
		if villager.is_preacher() or villager.broken or villager.is_held or not villager.is_on_foot() or villager.settler:
			continue
		var trade := Jobs.Job.FISHER
		var center := Vector3.INF
		if unbuilt and count.get(Jobs.Job.BUILDER, 0) < open_sites:
			villager.set_job(Jobs.Job.BUILDER, unbuilt.global_position, unbuilt)
			count[Jobs.Job.BUILDER] = count.get(Jobs.Job.BUILDER, 0) + 1
			put += 1
			continue
		if yard and count.get(Jobs.Job.GRAVEDIGGER, 0) == 0:
			villager.set_job(Jobs.Job.GRAVEDIGGER, yard.global_position, yard)
			count[Jobs.Job.GRAVEDIGGER] = 1
			put += 1
			continue
		if slipway and count.get(Jobs.Job.BOATWRIGHT, 0) == 0:
			villager.set_job(Jobs.Job.BOATWRIGHT, slipway.global_position, slipway)
			count[Jobs.Job.BOATWRIGHT] = 1
			put += 1
			continue
		# Wood and stone a site waits on, the idle shared between them.
		var cutters: int = count.get(Jobs.Job.WOODCUTTER, 0)
		var quarriers: int = count.get(Jobs.Job.QUARRIER, 0)
		var want_wood: bool = short.wood > settlement.stock.get("wood", 0) and cutters < Balance.GOOD_GATHERERS
		var want_stone: bool = short.stone > settlement.stock.get("stone", 0) and quarriers < Balance.GOOD_GATHERERS
		if want_wood and (not want_stone or cutters <= quarriers):
			trade = Jobs.Job.WOODCUTTER
			center = home
		elif want_stone:
			trade = Jobs.Job.QUARRIER
			center = home
		elif shrine and fed and count.get(Jobs.Job.WORSHIPPER, 0) < worshipper_limit():
			trade = Jobs.Job.WORSHIPPER
			center = shrine.global_position
		elif not fields.is_empty() and count.get(Jobs.Job.FARMER, 0) < fields.size() * Balance.FIELD_WORKERS:
			trade = Jobs.Job.FARMER
			center = fields[count.get(Jobs.Job.FARMER, 0) % fields.size()].global_position
		if center == Vector3.INF:
			center = settlement.shore_near(villager)
		villager.set_job(trade, center)
		count[trade] = count.get(trade, 0) + 1
		put += 1
	if unbuilt and int(count.get(Jobs.Job.BUILDER, 0)) == 0 and _take_up_building(unbuilt, count, short):
		put += 1
	return put + _gather_for_sites(count, short, home)


## A site with nobody building it and nobody idle to send takes someone
## from other work: a gatherer of what nobody waits for, a fisher, a
## worshipper, a gatherer, then a farmer (while another stays in the
## fields). Returns whether anyone was found. [param count] is kept.
func _take_up_building(site: ConstructionSite, count: Dictionary, short: Dictionary) -> bool:
	var order := [Jobs.Job.FISHER, Jobs.Job.WORSHIPPER, Jobs.Job.WOODCUTTER, Jobs.Job.QUARRIER, Jobs.Job.FARMER]
	if int(short.stone) <= int(settlement.stock.get("stone", 0)):
		order.erase(Jobs.Job.QUARRIER)
		order.push_front(Jobs.Job.QUARRIER)
	if int(short.wood) <= int(settlement.stock.get("wood", 0)):
		order.erase(Jobs.Job.WOODCUTTER)
		order.push_front(Jobs.Job.WOODCUTTER)
	for trade: int in order:
		if trade == Jobs.Job.FARMER and int(count.get(trade, 0)) < 2:
			continue
		for v in settlement.villagers:
			if v.job == trade and _can_be_moved(v):
				count[trade] = int(count.get(trade, 1)) - 1
				v.set_job(Jobs.Job.BUILDER, site.global_position, site)
				count[Jobs.Job.BUILDER] = int(count.get(Jobs.Job.BUILDER, 0)) + 1
				return true
	return false


## What the village's building sites still want brought, beyond what its
## store already holds: {"wood": n, "stone": n}.
func shortfall() -> Dictionary:
	var short := {"wood": 0, "stone": 0}
	for site in settlement.sites:
		if is_instance_valid(site):
			for kind: String in short:
				short[kind] += site.missing(kind)
	return short


## A building waiting on wood or stone that nobody fetches gets its
## gatherers anyway: someone gathering what nobody is waiting for, or a
## fisher (while the village is fed), a worshipper or a builder beyond the
## first, puts down what they were doing, up to GOOD_GATHERERS of each
## trade.
## Returns how many were moved. [param count] (jobs to heads) is kept.
func _gather_for_sites(count: Dictionary, short: Dictionary, home: Vector3) -> int:
	var moved := 0
	var fed: bool = settlement.stock.get("food", 0) >= settlement.living_count() * Balance.GOOD_FOOD_PER_HEAD
	var wanting := {}
	for pair: Array in [[Jobs.Job.WOODCUTTER, "wood"], [Jobs.Job.QUARRIER, "stone"]]:
		wanting[pair[0]] = int(short[pair[1]]) > int(settlement.stock.get(pair[1], 0))
	for pair: Array in [[Jobs.Job.WOODCUTTER, "wood"], [Jobs.Job.QUARRIER, "stone"]]:
		if not wanting[pair[0]]:
			continue
		while int(count.get(pair[0], 0)) < Balance.GOOD_GATHERERS:
			# A gatherer of what nobody is waiting for first, then a fisher
			# or a worshipper.
			var spare: Villager = null
			for v in settlement.villagers:
				if not _can_be_moved(v) or v.job == pair[0]:
					continue
				if wanting.has(v.job) and not wanting[v.job]:
					spare = v
					break
				if spare == null and ((v.job == Jobs.Job.WORSHIPPER and int(count.get(Jobs.Job.WORSHIPPER, 0)) > 1) or (v.job == Jobs.Job.FISHER and fed)
						or (v.job == Jobs.Job.BUILDER and int(count.get(Jobs.Job.BUILDER, 0)) > 1)):
					spare = v  # A builder with nothing to build with fetches it.
			if spare == null:
				break
			count[spare.job] = int(count.get(spare.job, 1)) - 1
			spare.set_job(pair[0], home)
			count[pair[0]] = int(count.get(pair[0], 0)) + 1
			moved += 1
	return moved


## Whether [param v] is an adult at liberty to be given other work.
func _can_be_moved(v: Villager) -> bool:
	return v.is_alive() and not v.is_child and not v.undead and not v.is_preacher() and not v.broken \
		and not v.is_held and v.is_on_foot() and not v.settler and v.carrying == "" and not v.prophet \
		and v.health != Villager.Health.SICK and not v.is_raiding()


## Woodcutters and quarriers whose store is already full (GOOD_STOCK_ENOUGH)
## put down their tools, one of each per round, so the next round can send
## them where they're needed. [param count] (jobs to heads) is kept up to date.
func _lay_off_surplus(count: Dictionary) -> void:
	for pair: Array in [[Jobs.Job.WOODCUTTER, "wood"], [Jobs.Job.QUARRIER, "stone"]]:
		if settlement.stock.get(pair[1], 0) < Balance.GOOD_STOCK_ENOUGH:
			continue
		for villager in settlement.villagers:
			if villager.job == pair[0] and villager.is_alive() and villager.carrying == "":
				villager.set_job(Jobs.Job.NONE, villager.global_position)
				count[pair[0]] = count.get(pair[0], 1) - 1
				break


## How readily a man can be spared for a spear: the idle (0), then
## woodcutters, quarriers and builders (1), then those who bring in food (2).
static func _spareness(villager: Villager) -> int:
	match villager.job:
		Jobs.Job.NONE:
			return 0
		Jobs.Job.FARMER, Jobs.Job.FISHER:
			return 2
	return 1


## A man who brought in food has gone for a soldier: a woman who isn't
## gathering food or praying takes up his [param trade] at [param center].
func _hand_over(trade: Jobs.Job, center: Vector3) -> Villager:
	var best: Villager = null
	for villager in settlement.villagers:
		if not villager.is_woman() or villager.undead or villager.is_preacher() or villager.is_held or not villager.is_alive():
			continue
		if villager.job in [Jobs.Job.WORSHIPPER, Jobs.Job.FARMER, Jobs.Job.FISHER]:
			continue
		if best == null or _spareness(villager) < _spareness(best):
			best = villager
	if best:
		best.set_job(trade, center)
	return best


## Where defender number [param k] stands guard: on a ring around the
## village's store, five to a ring, each ring further out than the last.
func guard_post(k: int) -> Vector3:
	var store := settlement.storehouse
	var centre := store.global_position if store else settlement.global_position
	var ring := floori(k / 5.0)
	var a := (k % 5) * TAU / 5.0 + 0.4 + ring * TAU / 10.0
	return centre + Vector3(cos(a), 0.0, sin(a)) * (Balance.GOOD_GUARD_RADIUS + ring * Balance.GOOD_GUARD_RING_STEP)


## Sends every defender who isn't already fighting (or away raiding) after
## the armed intruders on the village's land. Returns how many were sent.
func call_to_arms() -> int:
	var intruders := settlement.armed_intruders()
	if intruders.is_empty():
		return 0
	if Spies.current and Spies.current.hold_gate(settlement):
		return 0  # The god's spy left the gate open: nobody turns out yet.
	var sent := settlement.call_to_arms(intruders)
	if sent > 0 and _alarm_quiet > 30.0:
		Settlement.tell(settlement, Quips.good_call_to_arms(settlement.village_name))
	_alarm_quiet = 0.0
	return sent


## The village's people run from any raider near them (its defenders stand
## their ground). Returns how many ran.
func scatter_from_raiders() -> int:
	return settlement.scatter_from_raiders()


## Defenders the village could send raiding now: at home, on their feet,
## not fighting.
func defenders_at_home() -> Array[Villager]:
	var out: Array[Villager] = []
	for v in defenders():
		if not v.is_raiding() and not v.is_held and v.is_on_foot() and not v.work_target is Watchtower:
			out.append(v)  # A watchman stays up his tower.
	return out


## How many the next raiding party takes from [param at_home] defenders.
## The bigger the threat, the bigger the party and the more of the guard
## it takes.
func raid_party_size(at_home: int) -> int:
	var level := threat_level()
	var wanted := maxi(Balance.GOOD_RAID_FIRST_PARTY + raids_sent + roundi(level * Balance.THREAT_PARTY) + IslandRules.raid_party(), 1)
	var share := 0.5 + level * Balance.THREAT_SHARE
	return mini(mini(wanted, IslandRules.raid_max()), floori(at_home * share))


## Sends a party of defenders to raid the evil god's village, if the
## village can spare them, pay and feed them, and isn't under attack
## itself. Returns the party (empty if none went).
func send_raid() -> Array[Villager]:
	var party: Array[Villager] = []
	var player := Settlement.player
	if player == null or not is_instance_valid(player) or player.is_converted or player.storehouse == null:
		return party
	if not settlement.armed_intruders().is_empty():
		return party  # Busy at home.
	var at_home := defenders_at_home()
	if at_home.size() < Balance.GOOD_RAID_MIN_ARMY or settlement.stock.food < Balance.GOOD_TRAIN_MIN_FOOD:
		return party
	if not settlement.spend_belief(Balance.GOOD_RAID_COST):
		return party
	var target := player.storehouse.global_position
	# Those on the side facing the evil village go.
	at_home.sort_custom(func(a: Villager, b: Villager) -> bool:
		return _flat_distance(a.global_position, target) < _flat_distance(b.global_position, target))
	var level := threat_level()
	for v in at_home.slice(0, raid_party_size(at_home.size())):
		if v.raid(target, player):
			v.raid_quota = maxi(Balance.GOOD_RAID_KILLS + roundi(level) + IslandRules.raid_souls(), 1)
			v.raid_time_limit = (Balance.GOOD_RAID_TIME + level * Balance.THREAT_RAID_TIME) * IslandRules.raid_time()
			party.append(v)
	if party.is_empty():
		return party
	raids_sent += 1
	Events.say(Quips.good_raid(party.size(), settlement.village_name))
	Sound.play(&"good_horn")
	return party


## Sends defenders to break this village's people out of an enemy prison,
## if any are held and it has the men to spare. Returns the party.
func send_rescue() -> Array[Villager]:
	var party: Array[Villager] = []
	if settlement.is_converted or not settlement.armed_intruders().is_empty():
		return party
	var jail: Prison = null
	var held := 0
	for node in get_tree().get_nodes_in_group("prisons"):
		var p := node as Prison
		if p == null or Settlement.owner_of(p) == settlement:
			continue
		var n := p.captives_of(settlement).size()
		if n > held:
			held = n
			jail = p
	if jail == null:
		return party
	var keeper := Settlement.owner_of(jail)
	var at_home := defenders_at_home()
	if at_home.size() < 2:
		return party
	var target := jail.gate_point()
	at_home.sort_custom(func(a: Villager, b: Villager) -> bool:
		return _flat_distance(a.global_position, target) < _flat_distance(b.global_position, target))
	for v in at_home.slice(0, clampi(held + 1, 2, 5)):
		if v.raid(target, keeper):
			v.raid_quota = 1
			v.raid_time_limit = Balance.GOOD_RAID_TIME
			party.append(v)
	if party.is_empty():
		return party
	Events.say(Quips.good_rescue(party.size(), settlement.village_name))
	Sound.play(&"good_horn")
	return party


## Says so when the evil village has grown into a new threat level.
func _notice_threat() -> void:
	var level := floori(threat_level())
	if level <= _announced_threat:
		return
	Settlement.tell(settlement, Quips.good_threat(level))
	while _announced_threat < level:
		_announced_threat += 1
		reinforce()  # A house and its volunteers for every level, even a leap.


## The village grows to meet the threat: the good god raises a new house
## by its store and volunteers (men, ready for a spear) walk in to fill it.
## Returns the volunteers.
func reinforce() -> Array[Villager]:
	var arrived: Array[Villager] = []
	var store := settlement.storehouse
	if store == null:
		return arrived
	var house: House = null
	var spot := _free_spot(BuildingDefs.Kind.HOUSE, store.global_position, [13.0, 17.0, 21.0, 25.0, 29.0])
	if spot != Vector3.INF:
		house = settlement.build_house(spot)
	var door := house.door_point() if house else store.global_position
	for k: int in Balance.THREAT_VOLUNTEERS:
		var v := settlement.spawn_villager(door + Vector3(k * 1.2, 0.0, 1.5), Jobs.Job.NONE, Names.pick(_rng), false, 0)
		arrived.append(v)
	if house:
		Effects.blessing(settlement, house.global_position + Vector3.UP * 3.0)
		reach(house.global_position + Vector3.UP * 3.0)
	settlement.assign_homes()
	Settlement.tell(settlement, Quips.good_volunteers(arrived.size()))
	return arrived


## The first free spot for a [param kind] on rings of [param rings] metres
## around [param centre], or Vector3.INF.
func _free_spot(kind: BuildingDefs.Kind, centre: Vector3, rings: Array) -> Vector3:
	for ring: float in rings:
		for k: int in 12:
			var a := k * TAU / 12.0 + ring * 0.37
			var p := centre + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = settlement.terrain.height_at(p.x, p.z)
			if settlement.can_place(kind, p) == "":
				return p
	return Vector3.INF


## The first time the plague shows itself in the village, its people start
## building a pest house, at a polite distance from the homes. Returns the
## site, or null if there's no plague, one is built or being built already,
## or there's no room.
func plan_pest_house() -> ConstructionSite:
	var store := settlement.storehouse
	if store == null or not settlement.pest_houses().is_empty():
		return null
	for site in settlement.sites:
		if is_instance_valid(site) and site.kind == BuildingDefs.Kind.PEST_HOUSE:
			return null
	if not settlement.villagers.any(func(v: Villager) -> bool: return v.health == Villager.Health.SICK):
		return null
	var spot := _free_spot(BuildingDefs.Kind.PEST_HOUSE, store.global_position, [26.0, 31.0, 36.0, 42.0, 48.0])
	if spot == Vector3.INF:
		return null
	var site := settlement.place_site(BuildingDefs.Kind.PEST_HOUSE, spot)
	if site == null:
		return null
	_draft_builder(site)
	site.completed.connect(func(_s: ConstructionSite, _b: Node3D) -> void: Settlement.tell(settlement, Quips.good_pest_house_built()))
	Settlement.tell(settlement, Quips.good_pest_house())
	return site


## The good village plans its own growth, one building at a time: a field
## when its food runs short and its fields are fully worked, a house when
## its beds run out, a well if it has none, and a nursery once it has
## children underfoot; then, as it grows, the work buildings you build (a
## woodcutter's camp, a fishing hut, a quarry), and an archery range and
## watchtowers as the evil village grows dangerous (roadmap step 50).
## It works on several at once as it grows ([method site_limit]), never
## two of a kind. The first of its wants that has room somewhere is begun.
## Returns the site begun, or null.
func plan_growth() -> ConstructionSite:
	var store := settlement.storehouse
	if store == null:
		return null
	var building := {}
	for site in settlement.sites:
		if is_instance_valid(site) and site.kind != BuildingDefs.Kind.PEST_HOUSE:
			building[site.kind] = true  # A pest house doesn't wait its turn.
	if building.size() >= site_limit():
		return null
	for kind: int in projects():
		if building.has(kind):
			continue  # One of those at a time.
		var spot := _spot_for(kind, store.global_position)
		if spot == Vector3.INF:
			continue  # No room for it (or no shore, no woods): the next want.
		var site := settlement.place_site(kind, spot)
		if site == null:
			continue
		_draft_builder(site)
		if kind == BuildingDefs.Kind.WATCHTOWER:
			site.completed.connect(func(_s: ConstructionSite, _b: Node3D) -> void: man_towers())
		if kind != BuildingDefs.Kind.FIELD:
			Settlement.tell(settlement, Quips.good_builds(site.display_name().to_lower()))
		return site
	return null


## How many buildings the village raises at once: one, and another for
## every GOOD_PEOPLE_PER_SITE people, up to GOOD_MAX_SITES.
func site_limit() -> int:
	return clampi(1 + settlement.living_count() / Balance.GOOD_PEOPLE_PER_SITE, 1, Balance.GOOD_MAX_SITES)


## How many houses the village will have: GOOD_MAX_HOUSES, and one more
## for every GOOD_PEOPLE_PER_HOUSE people, up to GOOD_HOUSE_CAP.
func house_limit() -> int:
	return mini(Balance.GOOD_MAX_HOUSES + settlement.living_count() / Balance.GOOD_PEOPLE_PER_HOUSE, Balance.GOOD_HOUSE_CAP)


## How many fields: GOOD_MAX_FIELDS, and one more for every
## GOOD_PEOPLE_PER_FIELD people, up to GOOD_FIELD_CAP.
func field_limit() -> int:
	return mini(Balance.GOOD_MAX_FIELDS + settlement.living_count() / Balance.GOOD_PEOPLE_PER_FIELD, Balance.GOOD_FIELD_CAP)


## Where the village puts a [param kind]: work buildings where the work is
## (a camp by the most trees, a quarry on the stoniest ground, a fishing
## hut on the nearest shore), a watchtower on the side facing the evil
## village, the rest on rings round the store. Vector3.INF if nowhere.
func _spot_for(kind: int, centre: Vector3) -> Vector3:
	var rings: Array = GROWTH_RINGS[kind]
	match kind:
		BuildingDefs.Kind.CAMP:
			return _best_spot(kind, centre, rings, func(p: Vector3) -> float:
				var n := _trees_near(p, Balance.GOOD_CAMP_WOODS_REACH)
				return float(n) if n >= Balance.GOOD_CAMP_MIN_TREES else -INF)
		BuildingDefs.Kind.QUARRY:
			return _best_spot(kind, centre, rings, func(p: Vector3) -> float:
				return Quarry.richness_at(get_tree(), settlement.terrain, p))
		BuildingDefs.Kind.WATCHTOWER:
			var player := Settlement.player
			if player == null or not is_instance_valid(player) or player.storehouse == null:
				return _free_spot(kind, centre, rings)
			var enemy := player.storehouse.global_position
			return _best_spot(kind, centre, rings, func(p: Vector3) -> float:
				return -_flat_distance(p, enemy))
	return _free_spot(kind, centre, rings)


## The placeable spot on [param rings] round [param centre] that [param score]
## likes best (a score of -INF rules a spot out), or Vector3.INF.
func _best_spot(kind: int, centre: Vector3, rings: Array, score: Callable) -> Vector3:
	var best := Vector3.INF
	var best_score := -INF
	for ring: float in rings:
		for k: int in 12:
			var a := k * TAU / 12.0 + ring * 0.37
			var p := centre + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = settlement.terrain.height_at(p.x, p.z)
			if settlement.can_place(kind, p) != "":
				continue
			var s: float = score.call(p)
			if s > -INF and s > best_score:
				best_score = s
				best = p
	return best


func _trees_near(p: Vector3, radius: float) -> int:
	var n := 0
	for node in get_tree().get_nodes_in_group("trees"):
		var t := node as TreeProp
		if t and t.is_grown() and _flat_distance(t.global_position, p) <= radius:
			n += 1
	return n


## Every watchtower of the village with nobody up it gets an archer: a
## defender at home, who takes a bow at its foot if he hasn't one.
## Returns how many were posted.
func man_towers() -> int:
	var posted := 0
	for building in settlement.buildings:
		var tower := building as Watchtower
		if tower == null or not is_instance_valid(tower) or tower.is_queued_for_deletion():
			continue
		if tower.work_slots.count() > 0:
			continue  # Up there, or on his way.
		var best: Villager = null
		for v in defenders_at_home():
			if v.is_held or not v.is_on_foot():
				continue
			if best == null or (v.arms == Jobs.Arms.BOW and best.arms != Jobs.Arms.BOW) \
					or (v.arms == best.arms and _flat_distance(v.global_position, tower.global_position) < _flat_distance(best.global_position, tower.global_position)):
				best = v
		if best == null:
			continue
		best.set_job(Jobs.Job.SOLDIER, tower.global_position, tower)
		posted += 1
	return posted


## Where each kind of building goes: rings (metres) around the store.
const GROWTH_RINGS := {
	BuildingDefs.Kind.HOUSE: [13.0, 17.0, 21.0, 25.0, 29.0, 33.0, 37.0, 41.0, 45.0],
	BuildingDefs.Kind.FIELD: [22.0, 28.0, 34.0, 40.0, 46.0, 52.0],
	BuildingDefs.Kind.WELL: [9.0, 11.0, 14.0, 18.0, 22.0],
	BuildingDefs.Kind.NURSERY: [18.0, 23.0, 28.0, 34.0],
	BuildingDefs.Kind.CAMP: [22.0, 28.0, 34.0, 40.0, 46.0, 52.0, 58.0],
	BuildingDefs.Kind.FISHING_HUT: [12.0, 18.0, 24.0, 30.0, 36.0, 42.0],
	BuildingDefs.Kind.QUARRY: [24.0, 30.0, 36.0, 42.0],
	BuildingDefs.Kind.RANGE: [20.0, 25.0, 30.0, 35.0],
	BuildingDefs.Kind.WATCHTOWER: [28.0, 33.0, 38.0],
	BuildingDefs.Kind.GRAVEYARD: [30.0, 36.0, 42.0],
	BuildingDefs.Kind.GRANARY: [16.0, 20.0, 24.0, 28.0, 32.0],
}


## What the village wants built, most pressing first: its next need (see
## [method next_project]), then the work and war buildings it lacks for
## its size and the danger it is in.
func projects() -> Array[int]:
	var wants: Array[int] = needs()
	var living := settlement.living_count()
	var level := threat_level()
	var has := {}
	for building in settlement.buildings:
		if not is_instance_valid(building):
			continue
		for kind: int in [BuildingDefs.Kind.CAMP, BuildingDefs.Kind.FISHING_HUT, BuildingDefs.Kind.QUARRY, BuildingDefs.Kind.RANGE, BuildingDefs.Kind.WATCHTOWER, BuildingDefs.Kind.GRAVEYARD, BuildingDefs.Kind.GRANARY]:
			if BuildingDefs.is_kind(building, kind):
				has[kind] = int(has.get(kind, 0)) + 1
	if living >= Balance.GOOD_CAMP_PEOPLE and not has.has(BuildingDefs.Kind.CAMP):
		wants.append(BuildingDefs.Kind.CAMP)
	if living >= Balance.GOOD_FISHING_PEOPLE and not has.has(BuildingDefs.Kind.FISHING_HUT):
		wants.append(BuildingDefs.Kind.FISHING_HUT)
	if living >= Balance.GOOD_QUARRY_PEOPLE and not has.has(BuildingDefs.Kind.QUARRY) \
			and int(settlement.stock.get("stone", 0)) < Balance.GOOD_STOCK_ENOUGH / 2:
		wants.append(BuildingDefs.Kind.QUARRY)
	if living >= Balance.GOOD_GRAVEYARD_PEOPLE and not has.has(BuildingDefs.Kind.GRAVEYARD):
		wants.append(BuildingDefs.Kind.GRAVEYARD)
	if living >= Balance.GOOD_GRANARY_PEOPLE and not has.has(BuildingDefs.Kind.GRANARY):
		wants.append(BuildingDefs.Kind.GRANARY)
	if archer_share > 0.0 and level >= Balance.GOOD_RANGE_THREAT and not has.has(BuildingDefs.Kind.RANGE):
		wants.append(BuildingDefs.Kind.RANGE)
	var towers := mini(floori(level / Balance.GOOD_TOWER_THREAT), Balance.GOOD_MAX_TOWERS)
	if int(has.get(BuildingDefs.Kind.WATCHTOWER, 0)) < towers:
		wants.append(BuildingDefs.Kind.WATCHTOWER)
	return wants


## What the village needs most, or -1 if it wants for nothing: food first,
## then beds, then water, then somewhere to put the children.
func next_project() -> int:
	var all := needs()
	return all[0] if not all.is_empty() else -1


## Everything the village needs, most pressing first (see
## [method next_project]).
func needs() -> Array[int]:
	var wants: Array[int] = []
	var living := settlement.living_count()
	var fields := 0
	for child in settlement.get_children():
		if child is Field:
			fields += 1
	var farmers := 0
	for v in settlement.villagers:
		if v.is_alive() and v.job == Jobs.Job.FARMER:
			farmers += 1
	var food: int = settlement.stock.get("food", 0)
	if fields < field_limit() and farmers >= fields * Balance.FIELD_WORKERS \
			and food < living * Balance.GOOD_FOOD_PER_HEAD:
		wants.append(BuildingDefs.Kind.FIELD)
	if settlement.houses().size() < house_limit() \
			and settlement.housing_capacity() - settlement.housed_count() < Balance.GOOD_SPARE_BEDS:
		wants.append(BuildingDefs.Kind.HOUSE)
	if settlement.wells().is_empty():
		wants.append(BuildingDefs.Kind.WELL)
	if settlement.nurseries().is_empty() and settlement.child_count() >= Balance.GOOD_NURSERY_CHILDREN:
		wants.append(BuildingDefs.Kind.NURSERY)
	return wants

## If the village has no builder, someone idle or at prayer puts down
## their hands and goes to [param site].
func _draft_builder(site: ConstructionSite) -> void:
	if settlement.builder_count() >= _open_sites():
		return
	for v in settlement.villagers:
		if v.is_alive() and not v.is_child and not v.is_preacher() and not v.settler and v.health != Villager.Health.SICK and v.job in [Jobs.Job.NONE, Jobs.Job.WORSHIPPER]:
			v.set_job(Jobs.Job.BUILDER, site.global_position, site)
			return

## How many of the village's building sites are open.
func _open_sites() -> int:
	var n := 0
	for site in settlement.sites:
		if is_instance_valid(site):
			n += 1
	return n


## Defenders standing about away from their posts (a raid over, or a
## fight won) walk back to them.
func recall_soldiers() -> void:
	for v in defenders():
		if v.state == Villager.State.IDLE and _flat_distance(v.global_position, v.work_center) > 8.0:
			v.return_to_post()


## Sends a rain cloud over a fire in the village, if there is one, no rain
## is falling on it yet and the village can pay. Returns the cloud.
func rain_on_fires() -> Cloud:
	var fires := FireSystem.current
	var weather := Weather.current
	if fires == null or weather == null:
		return null
	for circle in settlement.influence_circles():
		var center := Vector3(circle.x, 0.0, circle.y)
		for p in fires.burning_near(center, circle.z):
			if weather.rain_at(p) > 0.2:
				continue
			if not settlement.spend_belief(Balance.GOOD_RAIN_COST):
				return null
			Events.say(Quips.good_rain(settlement.village_name))
			# Upwind of the fire, so the wind carries the rain over it.
			var drift := weather.wind * 4.0
			var cloud := weather.spawn_cloud(Cloud.Kind.RAIN, p - Vector3(drift.x, 0.0, drift.y))
			# The hand wrings the cloud out over the fire.
			if cloud:
				reach(cloud.global_position)
			return cloud
	return null


## Picks a calm adult and walks them to the player's store to preach.
## Returns the missionary, or null if there is nobody to send or nothing
## to pay with.
func send_missionary() -> Villager:
	var player := Settlement.player
	if player == null or not is_instance_valid(player) or player.storehouse == null:
		return null
	if settlement.belief < Balance.MISSIONARY_COST:
		return null
	var chosen: Villager = null
	for villager in settlement.villagers:
		if villager.is_child or villager.undead or villager.is_held or villager.broken or villager.prophet or villager.spy_for:
			continue
		if villager.job in [Jobs.Job.WORSHIPPER, Jobs.Job.SOLDIER] or villager.is_offered() or villager.fear > 0.5:
			continue
		if not villager.is_on_foot() or villager.state == Villager.State.RAIDING:
			continue
		chosen = villager
		break
	if chosen == null:
		return null
	settlement.spend_belief(Balance.MISSIONARY_COST)
	missionary = chosen
	missionary.missionary = true
	_home_job = chosen.job
	_home_center = chosen.work_center
	_mission_age = 0.0
	_preach_time = Balance.MISSIONARY_PREACH_TIME
	_converts = 0
	_arrived = false
	_going_home = false
	var target := player.storehouse.deposit_point(missionary.global_position)
	missionary.order_move(target)
	return missionary


func _tend_mission(dt: float) -> void:
	if not is_instance_valid(missionary) or not missionary.is_alive() or missionary.settlement != settlement:
		_end_mission()  # Killed, or kidnapped.
		return
	_mission_age += dt
	if _mission_age > Balance.MISSIONARY_TIMEOUT or missionary.job != Jobs.Job.NONE:
		_end_mission()  # Lost, stuck, or set to some other work by the hand.
		return
	if missionary.is_held:
		return
	if _going_home:
		var store := settlement.store_for(missionary.global_position)
		if store == null or _flat_distance(missionary.global_position, store.global_position) < 12.0:
			_end_mission()
		elif missionary.state == Villager.State.IDLE:
			missionary.order_move(store.deposit_point(missionary.global_position))
		return
	var player := Settlement.player
	if player == null or not is_instance_valid(player) or player.storehouse == null:
		_go_home()
		return
	if not _arrived:
		if _flat_distance(missionary.global_position, player.storehouse.global_position) < 15.0:
			_arrived = true
			Events.say(Quips.missionary_arrived(missionary.villager_name, settlement.village_name))
		elif missionary.state == Villager.State.IDLE:
			missionary.order_move(player.storehouse.deposit_point(missionary.global_position))
		return
	_preach_time -= dt
	preach(dt)
	if _preach_time <= 0.0 or _converts >= Balance.MISSIONARY_MAX_CONVERTS:
		_go_home()


## The missionary talks to the miserable among the player's followers
## nearby; some of them leave for the good god's village.
func preach(dt: float) -> void:
	var player := Settlement.player
	for villager in player.villagers.duplicate():
		if _converts >= Balance.MISSIONARY_MAX_CONVERTS:
			return
		if villager.undead or villager.is_held or not villager.is_alive():
			continue
		if _flat_distance(villager.global_position, missionary.global_position) > Balance.MISSIONARY_RADIUS:
			continue
		villager.add_hope(Balance.HOPE_PREACH * dt)  # Talk of a kinder god.
		if villager.is_child or villager.is_offered() or not _can_be_turned(villager):
			continue
		var heard: bool = villager.hope >= Balance.HOPE_DEFECT and villager.despair >= Balance.HOPE_DEFECT_DESPAIR
		if villager.despair < Balance.DEFECT_DESPAIR and not heard:
			continue
		if _rng.randf() < maxf(villager.despair, villager.hope) * Balance.DEFECT_CHANCE * dt:
			defect(villager)


## Whether [param villager] is free to walk off with a missionary: not the
## devout, the confined (prison, pit, arena) or marched in, a celebrant at
## a ceremony or the ring, the champion, a raider or anyone off their feet
## (the same people who never desert, Settlement._desertions).
static func _can_be_turned(villager: Villager) -> bool:
	if villager.is_devout() or villager.champion or villager.confined() or villager.is_marched():
		return false
	if villager.state in [Villager.State.CEREMONY, Villager.State.RAIDING] or villager.job == Jobs.Job.CELEBRANT:
		return false
	return villager.is_on_foot()


## [param villager] leaves the player for this village, and takes up their
## trade there (a farmer if their trade was the evil god's business).
func defect(villager: Villager, announce := true) -> void:
	var trade := villager.job
	# The evil god's business, or a trade the good village has no building
	# for (no morgue, prison or monument there): they farm.
	if trade in [Jobs.Job.WORSHIPPER, Jobs.Job.CELEBRANT, Jobs.Job.SOLDIER, Jobs.Job.BUILDER, Jobs.Job.NONE,
			Jobs.Job.MASON, Jobs.Job.JAILER, Jobs.Job.MORTICIAN, Jobs.Job.GRAVEDIGGER, Jobs.Job.BOATWRIGHT, Jobs.Job.HUNTER, Jobs.Job.HEALER]:
		trade = Jobs.Job.FARMER
	settlement.adopt(villager)
	_converts += 1
	var store := settlement.store_for(villager.global_position)
	if store:
		villager.set_job(trade, store.global_position)
	if announce:
		Events.say(Quips.defected(villager.villager_name, settlement.village_name))


func _go_home() -> void:
	_going_home = true
	var store := settlement.store_for(missionary.global_position)
	if store:
		missionary.order_move(store.deposit_point(missionary.global_position))
	if _arrived:
		Events.say(Quips.missionary_left(missionary.villager_name, settlement.village_name))


func _end_mission() -> void:
	if missionary and is_instance_valid(missionary):
		missionary.missionary = false
		if missionary.is_alive() and missionary.settlement == settlement and missionary.job == Jobs.Job.NONE:
			missionary.set_job(_home_job, _home_center)  # Back to work.
	missionary = null


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
