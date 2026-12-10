class_name GoodGod
extends Node
## The rival good god, who looks after one [Settlement]: it heals the
## village's sick, rains on its fires, and now and then sends a missionary
## to talk the evil god's most miserable followers round. It pays for all
## of it with its village's belief. It stops once the village is converted.

var settlement: Settlement

var _heal_timer := 0.0
var _rain_timer := 0.0
var _mission_timer := Balance.MISSIONARY_INTERVAL
var _rng := RandomNumberGenerator.new()

## The missionary out now, if any, and how their visit is going.
var missionary: Villager
var _preach_time := 0.0
var _converts := 0
var _arrived := false
var _going_home := false


func _ready() -> void:
	_rng.seed = 9091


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


## Sends a rain cloud over a fire in the village, if there is one, no rain
## is falling on it yet and the village can pay. Returns the cloud.
func rain_on_fires() -> Cloud:
	var fires := FireSystem.current
	var weather := Weather.current
	if fires == null or weather == null:
		return null
	for circle in settlement.influence_circles():
		var center := Vector3(circle.x, 0.0, circle.y)
		for p in fires.burning_near(center, Balance.INFLUENCE_RADIUS):
			if weather.rain_at(p) > 0.2:
				continue
			if not settlement.spend_belief(Balance.GOOD_RAIN_COST):
				return null
			Events.say(Quips.good_rain(settlement.village_name))
			return weather.spawn_cloud(Cloud.Kind.RAIN, p)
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
		if villager.job == Jobs.Job.WORSHIPPER or villager.is_offered():
			continue
		chosen = villager
		break
	if chosen == null:
		return null
	settlement.spend_belief(Balance.MISSIONARY_COST)
	missionary = chosen
	missionary.missionary = true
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
	if missionary.is_held:
		return
	if _going_home:
		var store := settlement.store_for(missionary.global_position)
		if store == null or _flat_distance(missionary.global_position, store.global_position) < 12.0:
			_end_mission()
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


## [param villager] leaves the player for this village.
func defect(villager: Villager) -> void:
	settlement.adopt(villager)
	_converts += 1
	var store := settlement.store_for(villager.global_position)
	if store:
		villager.order_move(store.deposit_point(villager.global_position))
	Events.say(Quips.defected(villager.villager_name, settlement.village_name))


func _go_home() -> void:
	_going_home = true
	var store := settlement.store_for(missionary.global_position)
	if store:
		missionary.order_move(store.deposit_point(missionary.global_position))
	if _arrived:
		Events.say(Quips.missionary_left(missionary.villager_name))


func _end_mission() -> void:
	if missionary and is_instance_valid(missionary):
		missionary.missionary = false
	missionary = null


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
