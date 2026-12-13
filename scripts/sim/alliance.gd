class_name Alliance
extends Node
## The good gods stand together (roadmap 75; design, "Rival good gods").
## Every standing good village is a sister to every other: they never strike
## each other's people, and every ALLY_CHECK seconds each one helps a sister
## in trouble, one kind of help at a time: spears for a sister with armed
## intruders on its land, a porter with food for a hungry one. (Healing and
## shields for sisters are the good god's own, in [GoodGod].) When a sister
## goes over to the evil god, or is emptied, the rest lose heart.

static var current: Alliance

var _timer := Balance.ALLY_CHECK
var _watch := 0.0
## The good villages standing at the last look, to notice one falling.
var _standing: Array[Settlement] = []
## Each village's porter on the road, if any (village → Villager).
var porters := {}


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step(delta)


## Whether [param a] and [param b] are sister villages: two different good
## villages, neither gone over to the evil god.
static func allied(a: Settlement, b: Settlement) -> bool:
	if a == null or b == null or a == b or not is_instance_valid(a) or not is_instance_valid(b):
		return false
	return a.good and b.good and not a.is_converted and not b.is_converted


## Every sister of [param village] still standing.
static func sisters(village: Settlement) -> Array[Settlement]:
	var out: Array[Settlement] = []
	if village == null or not is_instance_valid(village) or not village.is_inside_tree():
		return out
	for node in village.get_tree().get_nodes_in_group("rivals"):
		var other := node as Settlement
		if allied(village, other) and not other.is_queued_for_deletion():
			out.append(other)
	return out


## A porter has put their load into a sister's store.
static func delivered(porter: Villager, sister: Settlement, kind: String, amount: int) -> void:
	if kind == "food" and porter.settlement:
		Events.say(Quips.ally_food_arrived(porter.villager_name, porter.settlement.village_name, sister.village_name, amount))


func step(dt: float) -> void:
	_watch -= dt
	if _watch <= 0.0:
		_watch = 1.0
		_notice_fallen()
	_timer -= dt
	if _timer > 0.0:
		return
	_timer = Balance.ALLY_CHECK
	for village in _good_villages():
		help(village)


## [param village] helps one sister in trouble, if it can: spears first,
## then food. Returns what it sent (a party, or a one-porter list).
func help(village: Settlement) -> Array[Villager]:
	var sent: Array[Villager] = []
	var besieged: Settlement = null
	var hungry: Settlement = null
	for sister in sisters(village):
		if besieged == null and not sister.armed_intruders().is_empty():
			besieged = sister
		if hungry == null and _hungry(sister):
			hungry = sister
	if besieged and not _relief_out(village):
		sent = send_relief(village, besieged)
		if not sent.is_empty():
			return sent
	if hungry and not _porter_out(village):
		var porter := send_porter(village, hungry)
		if porter:
			sent.append(porter)
	return sent


## Sends half of [param from]'s defenders at home to fight the armed
## intruders on [param to]'s land. Returns the party (empty if none went).
func send_relief(from: Settlement, to: Settlement) -> Array[Villager]:
	var party: Array[Villager] = []
	var god = from.guardian
	if god == null or not is_instance_valid(god) or not from.armed_intruders().is_empty():
		return party
	var at_home: Array[Villager] = god.defenders_at_home()
	if at_home.size() < Balance.ALLY_RELIEF_HOME:
		return party
	var intruders := to.armed_intruders()
	if intruders.is_empty() or not from.spend_belief(Balance.ALLY_RELIEF_COST):
		return party
	var store := to.storehouse
	var target := store.global_position if store else intruders[0].global_position
	# The nearest go: they are the ones facing the sister.
	at_home.sort_custom(func(a: Villager, b: Villager) -> bool:
		return a.global_position.distance_squared_to(target) < b.global_position.distance_squared_to(target))
	var size := clampi(floori(at_home.size() / 2.0), Balance.ALLY_RELIEF_MIN, Balance.ALLY_RELIEF_MAX)
	for v in at_home.slice(0, size):
		if v.relieve(to, target):
			party.append(v)
	if party.is_empty():
		return party
	Events.say(Quips.ally_relief(party.size(), from.village_name, to.village_name))
	Sound.play(&"good_horn")
	return party


## Sends a calm adult of [param from] with ALLY_FOOD food to [param to]'s
## store, if [param from] can spare it. Returns the porter, or null.
func send_porter(from: Settlement, to: Settlement) -> Villager:
	var store := to.storehouse
	if store == null or not is_instance_valid(store):
		return null
	var keep := from.living_count() * Balance.FOOD_PER_MEAL * Balance.ALLY_SPARE_MEALS
	if int(from.stock.get("food", 0)) - Balance.ALLY_FOOD < keep:
		return null
	var porter: Villager = null
	for v in from.villagers:
		if v.is_child or v.undead or v.is_held or v.broken or v.prophet or v.missionary or v.spy_for or v.stranger or v.settler:
			continue
		if v.job in [Jobs.Job.WORSHIPPER, Jobs.Job.SOLDIER] or v.fear > 0.5 or v.health == Villager.Health.SICK:
			continue
		if not v.is_on_foot() or v.carrying != "" or v.is_raiding() or not v.is_alive():
			continue
		porter = v
		break
	if porter == null or not porter.carry_to(store, "food", Balance.ALLY_FOOD):
		return null
	from.stock.food = int(from.stock.food) - Balance.ALLY_FOOD
	porters[from] = porter
	Events.say(Quips.ally_food_sent(porter.villager_name, from.village_name, to.village_name))
	return porter


## Whether [param village]'s store is down to its last meals.
static func _hungry(village: Settlement) -> bool:
	return float(village.stock.get("food", 0)) < village.living_count() * Balance.FOOD_PER_MEAL * Balance.ALLY_HUNGRY_MEALS


func _relief_out(village: Settlement) -> bool:
	for v in village.villagers:
		if v.relieving != null and v.is_raiding():
			return true
	return false


func _porter_out(village: Settlement) -> bool:
	var porter = porters.get(village)
	if porter == null or not is_instance_valid(porter):
		porters.erase(village)
		return false
	var p := porter as Villager
	if not p.is_alive() or p.settlement != village or p.deliver_to == null:
		porters.erase(village)
		return false
	return true


func _good_villages() -> Array[Settlement]:
	var out: Array[Settlement] = []
	for node in get_tree().get_nodes_in_group("rivals"):
		var village := node as Settlement
		if village and village.good and not village.is_converted and not village.is_queued_for_deletion() and village.living_count() > 0:
			out.append(village)
	return out


## When a good village that stood at the last look no longer does, its
## sisters lose heart.
func _notice_fallen() -> void:
	var now := _good_villages()
	for village in _standing:
		if village in now:
			continue
		var name := village.village_name if is_instance_valid(village) else ""
		for sister in now:
			mourn(sister, name)
	_standing = now


## [param village] hears that its sister [param fallen] has gone.
func mourn(village: Settlement, fallen: String) -> void:
	for v in village.villagers:
		if v.is_alive() and not v.undead:
			v.add_hope(-Balance.ALLY_LOSS_HOPE)
	var store := village.storehouse
	var centre := store.global_position if store else village.global_position
	village.terrify(centre, Balance.ALLY_LOSS_FEAR, 10000.0)
	if fallen != "":
		Events.say(Quips.ally_lost(fallen, village.village_name))
