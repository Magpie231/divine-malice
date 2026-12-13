extends TestCase
## Roadmap 75: the good gods stand together. The next good god comes while
## the last still stands; sister villages never fight each other, send
## spears to a besieged sister and food to a hungry one, heal each other's
## sick, pay for each other's shields, and lose heart when one falls.

# Loaded at runtime: these use autoloads, which -s scripts compile without.
var AllianceScript: GDScript = load("res://scripts/sim/alliance.gd")


func _start_game() -> Node:
	IslandRules.reset()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	add(main)
	return main


func _rivals(main: Node) -> Array:
	return main.get_tree().get_nodes_in_group("rivals")


## A game with Olumbeni and a second good village standing side by side,
## with the alliance and the succession stepped by hand.
func _two_sisters() -> Dictionary:
	var main := _start_game()
	await physics_frames(5)
	var succession: Node = main.get_node("Succession")
	succession.set_physics_process(false)
	var alliance: Node = main.get_node("Alliance")
	alliance.set_physics_process(false)
	succession.land()
	var rivals := _rivals(main)
	return {"main": main, "alliance": alliance, "succession": succession, "olumbeni": rivals[0], "ademora": rivals[-1]}


func _soldier(village: Settlement, at: Vector3, name: String) -> Villager:
	var v := village.spawn_villager(at, Jobs.Job.NONE, name)
	v.set_job(Jobs.Job.SOLDIER, at)
	return v


func _near(village: Settlement, d := 4.0) -> Vector3:
	var store := village.storehouse
	return store.global_position + Vector3(d, 0.0, d)


func test_the_next_good_god_comes_while_the_last_still_stands() -> void:
	var main := _start_game()
	await physics_frames(5)
	var succession: Node = main.get_node("Succession")
	succession.set_physics_process(false)
	check(IslandRules.together(), "the good gods come together on a new island")
	succession.step(Balance.SUCCESSION_OVERLAP - Balance.SUCCESSION_LULL - 5.0)
	check(not succession.waiting(), "not while Olumbeni is young")
	succession.step(6.0)
	check(succession.waiting(), "word crosses the sea while Olumbeni still stands")
	succession.step(Balance.SUCCESSION_LULL + 1.0)
	var standing := 0
	for r: Settlement in _rivals(main):
		if not r.is_converted:
			standing += 1
	check(standing == 2, "and a second good village stands beside it (%d)" % standing)
	check(succession.since < 1.0, "the clock starts again at the landing")
	var kept: Dictionary = succession.capture()
	succession.since = 0.0
	succession.restore(kept)
	check(is_equal_approx(succession.since, float(kept.since)), "the clock is saved")
	main.free()
	await physics_frames(2)

	IslandRules.arrival = IslandRules.Arrival.ONE_BY_ONE
	var old: Node = load("res://scenes/main.tscn").instantiate()
	old.set("hide_os_cursor", false)
	add(old)
	await physics_frames(5)
	var patient: Node = old.get_node("Succession")
	patient.set_physics_process(false)
	patient.step(Balance.SUCCESSION_OVERLAP * 3.0)
	check(not patient.waiting(), "one by one, the next waits for the last to fall")
	IslandRules.reset()


func test_sisters_never_count_each_other_as_foes() -> void:
	var w: Dictionary = await _two_sisters()
	var olumbeni: Settlement = w.olumbeni
	var ademora: Settlement = w.ademora
	var player: Settlement = w.main.settlement
	check(AllianceScript.allied(olumbeni, ademora), "two good villages are sisters")
	check(not AllianceScript.allied(olumbeni, player) and not AllianceScript.allied(olumbeni, olumbeni), "the evil god's village and itself are not")
	var visitor := _soldier(ademora, _near(olumbeni), "Visitor")
	check(not visitor.is_armed_intruder_in(olumbeni), "a sister's spear on its land is no intruder")
	check(not olumbeni.armed_intruders().has(visitor), "and isn't called to arms against")
	var guard := _soldier(olumbeni, _near(olumbeni, 6.0), "Guard")
	check(not guard._foe_valid(visitor) and not visitor._foe_valid(guard), "neither would strike the other")
	player.absorb(olumbeni)
	check(not AllianceScript.allied(olumbeni, ademora), "a village gone over is nobody's sister")


func test_a_besieged_sister_gets_spears() -> void:
	var w: Dictionary = await _two_sisters()
	var olumbeni: Settlement = w.olumbeni
	var ademora: Settlement = w.ademora
	var player: Settlement = w.main.settlement
	var alliance: Node = w.alliance
	for k in 4:
		_soldier(ademora, _near(ademora, 5.0 + k), "Spear%d" % k)
	ademora.belief = 100.0
	var intruder := _soldier(player, _near(olumbeni, 3.0), "Brute")
	check(olumbeni.armed_intruders().has(intruder), "Olumbeni is besieged")
	var at_home: int = ademora.guardian.defenders_at_home().size()
	var sent: Array = alliance.help(ademora)
	check(sent.size() >= Balance.ALLY_RELIEF_MIN and sent.size() <= at_home / 2 + 1, "a relief party marches: %d of %d" % [sent.size(), at_home])
	check(ademora.belief <= 100.0 - Balance.ALLY_RELIEF_COST + 0.01, "and its god pays for it")
	var v: Villager = sent[0]
	check(v.relieving == olumbeni and v.is_defending(), "to defend its sister")
	check(v._pick_foe() == intruder or v.global_position.distance_to(intruder.global_position) > Balance.RAID_CHASE, "they go for the intruder on the sister's land")
	v.global_position = intruder.global_position + Vector3(2, 0, 0)
	check(v._pick_foe() == intruder, "and fight him there")
	check(alliance.help(ademora).is_empty(), "one party at a time")
	v._end_raid()
	check(v.relieving == null and v.job == Jobs.Job.SOLDIER, "when it is over they go home, still defenders")


func test_a_hungry_sister_gets_a_porter_and_the_hand_can_take_the_food() -> void:
	var w: Dictionary = await _two_sisters()
	var olumbeni: Settlement = w.olumbeni
	var ademora: Settlement = w.ademora
	var player: Settlement = w.main.settlement
	var alliance: Node = w.alliance
	olumbeni.stock.food = 0
	ademora.stock.food = 10
	check(alliance.help(ademora).is_empty(), "a village with nothing to spare sends nothing")
	ademora.stock.food = 1000
	var sent: Array = alliance.help(ademora)
	check(sent.size() == 1, "a hungry sister gets a porter")
	var porter: Villager = sent[0]
	check(ademora.stock.food == 1000 - Balance.ALLY_FOOD, "the food leaves the store")
	check(porter.carrying == "food" and porter.deliver_to == olumbeni.storehouse, "carried to the sister's store")
	check(porter.state == Villager.State.TO_STORE, "on foot")
	check(alliance.help(ademora).is_empty(), "one porter at a time")
	porter.global_position = olumbeni.storehouse.deposit_point(porter.global_position)
	porter._drop_off()
	check(olumbeni.stock.food >= Balance.ALLY_FOOD, "it goes into the sister's store (%d)" % olumbeni.stock.food)
	check(porter.deliver_to == null and porter.carrying == "", "and the porter is done")

	var second: Villager = alliance.send_porter(ademora, olumbeni)
	check(second != null, "another can be sent")
	player.adopt(second)
	second._go_to_store()
	check(second.deliver_to == null, "a kidnapped porter's load is the evil god's now")


func test_the_gods_heal_and_shield_each_others_people() -> void:
	var w: Dictionary = await _two_sisters()
	var olumbeni: Settlement = w.olumbeni
	var ademora: Settlement = w.ademora
	for v in ademora.villagers:
		v.health = Villager.Health.WELL
	var patient: Villager = olumbeni.villagers[0]
	patient.health = Villager.Health.SICK
	patient.health_time = 1.0
	olumbeni.belief = 0.0
	ademora.belief = 100.0
	ademora.guardian.heal()
	check(patient.health == Villager.Health.IMMUNE, "a god with nobody sick cures its sister's")
	check(is_equal_approx(ademora.belief, 100.0 - Balance.GOOD_HEAL_COST * Balance.ALLY_HEAL_SHARE), "at half as much again")
	var guarded: Villager = olumbeni.villagers[1]
	check(olumbeni.guardian.shield(guarded), "a blow its own broke god can't turn, a sister's turns")
	check(is_equal_approx(ademora.belief, 100.0 - Balance.GOOD_HEAL_COST * Balance.ALLY_HEAL_SHARE - Balance.SHIELD_COST), "and pays for it")
	ademora.belief = 0.0
	check(not olumbeni.guardian.shield(guarded), "with nobody to pay, the blow lands")


func test_a_fallen_sister_disheartens_the_rest() -> void:
	var w: Dictionary = await _two_sisters()
	var olumbeni: Settlement = w.olumbeni
	var ademora: Settlement = w.ademora
	var player: Settlement = w.main.settlement
	var alliance: Node = w.alliance
	alliance._notice_fallen()
	var hope := ademora.average_hope()
	var fear := ademora.average_fear()
	player.absorb(olumbeni)
	alliance._notice_fallen()
	check(ademora.average_hope() < hope - Balance.ALLY_LOSS_HOPE * 0.5, "its sisters lose hope (%.2f to %.2f)" % [hope, ademora.average_hope()])
	check(ademora.average_fear() > fear, "and are frightened")
	hope = ademora.average_hope()
	alliance._notice_fallen()
	check(is_equal_approx(ademora.average_hope(), hope), "once")
