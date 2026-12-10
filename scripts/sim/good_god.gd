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
var _rain_timer := 0.0
var _mission_timer := Balance.MISSIONARY_INTERVAL
var _flee_timer := 0.0
var _train_timer := 0.0
var _raid_timer := Balance.GOOD_RAID_FIRST
## Raiding parties sent so far: each is one stronger than the last.
var raids_sent := 0
var _alarm_quiet := INF
var _last_shield_message := -INF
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


func _ready() -> void:
	_rng.seed = 9091
	if settlement:
		settlement.guardian = self


func _physics_process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	if settlement == null or not is_instance_valid(settlement) or settlement.is_converted:
		_end_mission()
		return
	_heal_timer -= dt
	if _heal_timer <= 0.0:
		_heal_timer = Balance.GOOD_HEAL_INTERVAL
		heal()
	_rain_timer -= dt
	if _rain_timer <= 0.0:
		_rain_timer = Balance.GOOD_RAIN_INTERVAL
		rain_on_fires()
	_train_timer -= dt
	if _train_timer <= 0.0:
		_train_timer = Balance.GOOD_TRAIN_INTERVAL
		train_defender()
	_raid_timer -= dt
	if _raid_timer <= 0.0:
		# If it can't go now (no army, no belief, no food), it tries again soon.
		_raid_timer = Balance.GOOD_RAID_INTERVAL if not send_raid().is_empty() else 20.0
	_alarm_quiet += dt
	_flee_timer -= dt
	if _flee_timer <= 0.0:
		_flee_timer = 0.5
		call_to_arms()
		scatter_from_raiders()
		recall_soldiers()
	if missionary:
		_tend_mission(dt)
	else:
		_mission_timer -= dt
		if _mission_timer <= 0.0:
			_mission_timer = Balance.MISSIONARY_INTERVAL
			send_missionary()


## Cures the village's sick and those still incubating, as far as its
## belief goes. Returns how many were cured.
func heal() -> int:
	var cured := 0
	for villager in settlement.villagers:
		if villager.health != Villager.Health.SICK and villager.health != Villager.Health.INCUBATING:
			continue
		if not settlement.spend_belief(Balance.GOOD_HEAL_COST):
			break
		villager.health = Villager.Health.IMMUNE
		villager.on_recover()
		Effects.blessing(settlement, villager.global_position + Vector3.UP)
		cured += 1
	if cured > 0:
		Events.say(Quips.good_healed(cured, settlement.village_name))
	return cured


## Turns aside a killing blow at [param villager], if the village can pay.
func shield(villager: Villager) -> bool:
	if settlement == null or settlement.is_converted or villager.settlement != settlement:
		return false
	if not settlement.spend_belief(Balance.SHIELD_COST):
		return false
	Effects.blessing(settlement, villager.global_position + Vector3.UP)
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


## How many defenders the village wants: a share of its adults.
func army_target() -> int:
	return mini(Balance.GOOD_ARMY_MAX, roundi(settlement.adult_count() * Balance.GOOD_ARMY_SHARE))


## Turns one calm adult into a defender, if the village wants more, can pay
## and can feed them. Returns the new defender, or null.
func train_defender() -> Villager:
	if defenders().size() >= army_target() or settlement.stock.food < Balance.GOOD_TRAIN_MIN_FOOD:
		return null
	if settlement.belief < Balance.GOOD_TRAIN_COST:
		return null
	var chosen: Villager = null
	for villager in settlement.villagers:
		if villager.is_child or villager.undead or villager.is_held or villager.broken or villager.missionary or villager.female:
			continue
		if villager.job in [Jobs.Job.WORSHIPPER, Jobs.Job.SOLDIER] or not villager.is_on_foot() or villager.fear > 0.5:
			continue
		if villager.state in [Villager.State.FIREFIGHTING, Villager.State.BURYING, Villager.State.RAIDING] or villager.is_bedridden():
			continue
		chosen = villager
		if villager.job == Jobs.Job.NONE:
			break  # The idle first.
	if chosen == null:
		return null
	settlement.spend_belief(Balance.GOOD_TRAIN_COST)
	chosen.set_job(Jobs.Job.SOLDIER, guard_post(defenders().size()))
	Settlement.tell(settlement, Quips.good_recruit(chosen.villager_name))
	return chosen


## Where defender number [param k] stands guard: on a ring around the
## village's store.
func guard_post(k: int) -> Vector3:
	var store := settlement.storehouse
	var centre := store.global_position if store else settlement.global_position
	var a := k * TAU / 5.0 + 0.4
	return centre + Vector3(cos(a), 0.0, sin(a)) * Balance.GOOD_GUARD_RADIUS


## Sends every defender who isn't already fighting (or away raiding) after
## the armed intruders on the village's land. Returns how many were sent.
func call_to_arms() -> int:
	var intruders := settlement.armed_intruders()
	if intruders.is_empty():
		return 0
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
		if not v.is_raiding() and not v.is_held and v.is_on_foot():
			out.append(v)
	return out


## How many the next raiding party takes from [param at_home] defenders.
func raid_party_size(at_home: int) -> int:
	return mini(mini(Balance.GOOD_RAID_FIRST_PARTY + raids_sent, Balance.GOOD_RAID_MAX), at_home / 2)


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
	for v in at_home.slice(0, raid_party_size(at_home.size())):
		if v.raid(target, player):
			party.append(v)
	if party.is_empty():
		return party
	raids_sent += 1
	Events.say(Quips.good_raid(party.size(), settlement.village_name))
	return party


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
			return weather.spawn_cloud(Cloud.Kind.RAIN, p - Vector3(drift.x, 0.0, drift.y))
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
		if villager.is_child or villager.undead or villager.is_held or villager.broken:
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
		if villager.is_child or villager.undead or villager.is_held or not villager.is_alive():
			continue
		if villager.despair < Balance.DEFECT_DESPAIR or villager.is_offered():
			continue
		if _flat_distance(villager.global_position, missionary.global_position) > Balance.MISSIONARY_RADIUS:
			continue
		if _rng.randf() < villager.despair * Balance.DEFECT_CHANCE * dt:
			defect(villager)


## [param villager] leaves the player for this village, and takes up their
## trade there (a farmer if their trade was the evil god's business).
func defect(villager: Villager) -> void:
	var trade := villager.job
	if trade in [Jobs.Job.WORSHIPPER, Jobs.Job.CELEBRANT, Jobs.Job.SOLDIER, Jobs.Job.BUILDER, Jobs.Job.NONE]:
		trade = Jobs.Job.FARMER
	settlement.adopt(villager)
	_converts += 1
	var store := settlement.store_for(villager.global_position)
	if store:
		villager.set_job(trade, store.global_position)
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
