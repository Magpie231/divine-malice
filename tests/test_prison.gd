extends TestCase
## The prison (roadmap 59): someone set down in it is locked up. Captives
## from a good village lose hope until they turn, drain their own village's
## hope while held and can be broken out; the village's own serve a sentence.
## With a jailer at the gate the prisoners break stone and nobody gets out;
## without one they slip away. A village with a jailer marches its deserters
## and riot ringleaders in.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, 0))
	var jail := player.build_now(BuildingDefs.Kind.PRISON, Vector3(-20, 5, -20)) as Prison
	jail.set_physics_process(false)
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(40, 5, 0))
	_person(rival, Vector3(44, 5, 6), "Keeper")  # An empty village would be taken over.
	return {"terrain": terrain, "player": player, "rival": rival, "jail": jail}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	v.idle_for = 5.0
	return v


func _set_down(v: Villager, point: Vector3) -> void:
	Jobs.assign_from_drop(v, point)
	v.drop_at(point)
	for k: int in 20:
		v.tick(0.1)


## A jailer posted at [param jail] and walked to the gate.
func _jailer(player: Settlement, jail: Prison) -> Villager:
	var j := _person(player, jail.gate_point() + Vector3(3, 0, 3), "Jailer")
	j.set_job(Jobs.Job.JAILER, jail.global_position, jail)
	for k: int in 200:
		j.tick(0.1)
		if j.state == Villager.State.WORKING:
			break
	return j


func test_the_prison_is_built_from_the_menu() -> void:
	var w := _world()
	await tree.process_frame
	var at := BuildingDefs.MENU.find(BuildingDefs.Kind.PRISON)
	check(at >= 0 and BuildingDefs.MENU_KEYS[at] == "J", "the prison is in the build menu on J")
	check(InputMap.has_action("build_choice_%d" % (at + 1)), "with an action to match")
	check(Settlement.building_word(w.jail) == "prison" and SaveGame._type_of(w.jail) == "prison", "named for the feed and the save")
	check(SfxSynth.NAMES.has(&"prison_gate") and Sound.MIX.has(&"prison_gate"), "the gate has a sound slot")
	check(Jobs.job_for(w.jail, w.jail.global_position, false, w.terrain) == Jobs.Job.JAILER and Jobs.NAMES.has(Jobs.Job.JAILER), "its worker is a jailer")


func test_a_captive_is_locked_up_and_turned_when_hope_runs_out() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var captive := _person(rival, jail.global_position + Vector3(6, 0, 6), "Captive")
	captive.hope = 0.2
	check(Jobs.nearest_pen(captive, jail.global_position) == jail, "the hand over the prison puts them in it")
	_set_down(captive, jail.global_position)
	check(captive.state == Villager.State.IMPRISONED and captive.pen == jail and jail.holds(captive), "set down in the yard, they're locked up")
	check(not jail.is_own(captive) and captive.settlement == rival, "still the good village's")
	check(captive.fear >= 0.6, "and afraid")
	var keeper: Villager = rival.villagers[0]
	keeper.hope = 0.8
	jail.step(1.1)
	check(keeper.hope < 0.8, "their village frets over the hostage")
	_jailer(player, jail)  # So they don't slip out while we wait.
	var t := 0.0
	while jail.holds(captive) and t < Balance.PRISON_TURN_TIME * 3.0:
		jail.step(1.0)
		t += 1.0
	check(captive.is_alive() and captive.settlement == player, "their hope gone, they're turned and ours")
	check(jail.time_held(captive) < 0.0 and t >= Balance.PRISON_TURN_TIME - 2.0, "after a while inside (%.0f s)" % t)
	check(not captive.confined(), "and let out")


func test_a_jailer_puts_the_prisoners_to_work_and_keeps_them_in() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var a := _person(rival, jail.global_position + Vector3(6, 0, 6), "Ama")
	a.hope = 1.0
	_set_down(a, jail.global_position)
	var b := _person(rival, jail.global_position + Vector3(-6, 0, 6), "Badu")
	b.hope = 1.0
	_set_down(b, jail.global_position)
	check(jail.count() == 2, "two locked up")
	var j := _jailer(player, jail)
	check(j.state == Villager.State.WORKING and jail.has_jailer(), "a jailer stands at the gate")
	var stone: int = player.stock.get("stone", 0)
	for k: int in int(Balance.PRISON_LABOUR_TIME * 3.0):
		jail.step(1.0)
	check(int(player.stock.get("stone", 0)) >= stone + 4 * Balance.PRISON_LABOUR_STONE, "they break stone for the village (%d)" % (int(player.stock.get("stone", 0)) - stone))
	check(a.labouring and b.labouring, "and are seen labouring")
	check(jail.count() == 2, "and nobody gets out while he watches")
	j.set_job(Jobs.Job.NONE, j.global_position)
	check(not jail.has_jailer(), "the jailer goes")
	var t := 0.0
	while jail.count() > 0 and t < 6000.0:
		# Their hope held up, so a slow escape can't end in them being turned.
		a.hope = 1.0
		b.hope = 1.0
		jail.step(1.0)
		t += 1.0
	check(jail.count() == 0, "and in time they slip out of the gate")
	check(a.settlement == rival and not a.confined() and not a.labouring, "still the good village's, and free")


func test_prisoners_eat_from_the_store() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	await tree.process_frame
	var own := _person(player, jail.global_position + Vector3(6, 0, 6), "Kofi")
	_set_down(own, jail.global_position)
	check(jail.is_own(own), "one of our own serves a sentence")
	player.stock["food"] = 10
	own.hunger = Balance.PRISON_FEED_AT
	own.rations = 0
	jail.step(0.1)
	check(own.rations == 1 and player.stock.food == 10 - Balance.FOOD_PER_MEAL, "fed a meal from the store")


func test_one_of_our_own_serves_a_sentence_and_comes_out_cowed() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	await tree.process_frame
	_jailer(player, jail)
	var own := _person(player, jail.global_position + Vector3(6, 0, 6), "Kofi")
	own.despair = 0.9
	_set_down(own, jail.global_position)
	var t := 0.0
	while jail.holds(own) and t < Balance.PRISON_SENTENCE * 2.0:
		jail.step(1.0)
		t += 1.0
	check(t >= Balance.PRISON_SENTENCE - 1.0 and not own.confined(), "let out when the sentence is served (%.0f s)" % t)
	check(own.despair < 0.9 - Balance.PRISON_CALM * 100.0, "less despairing than when he went in")
	check(own.settlement == player, "still ours")


func test_rescuers_at_the_gate_break_their_people_out() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	_jailer(player, jail)
	var captive := _person(rival, jail.global_position + Vector3(6, 0, 6), "Captive")
	_set_down(captive, jail.global_position)
	check(jail.holds(captive), "held")
	var guardian := GoodGod.new()
	guardian.settlement = rival
	rival.add_child(guardian)
	guardian.set_physics_process(false)
	var spear := _person(rival, Vector3(42, 5, -4), "Spear")
	spear.set_job(Jobs.Job.SOLDIER, Vector3(42, 5, -4))
	spear.set_recruit(false)
	var spear2 := _person(rival, Vector3(42, 5, 4), "Spear2")
	spear2.set_job(Jobs.Job.SOLDIER, Vector3(42, 5, 4))
	spear2.set_recruit(false)
	var party := guardian.send_rescue()
	check(not party.is_empty(), "the good god sends a rescue party (%d)" % party.size())
	spear.global_position = jail.gate_point()
	jail.step(1.1)
	check(not jail.holds(captive) and not captive.confined(), "an armed defender at the gate breaks them out")


func test_a_jailer_marches_deserters_and_ringleaders_in() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var guardian := GoodGod.new()
	guardian.settlement = rival
	rival.add_child(guardian)
	guardian.set_physics_process(false)
	rival.guardian = guardian
	check(player.prison_with_room() == null, "no jailer, no prison to march them to")
	_jailer(player, jail)
	check(player.prison_with_room() == jail, "with a jailer at the gate there is")
	var runaway := _person(player, Vector3(-30, 5, 10), "Runaway")
	runaway.despair = 1.0
	runaway.idle_for = 0.0
	for k: int in 4000:
		player._desertions(1.0)
		if runaway.is_marched():
			break
	check(runaway.settlement == player and runaway.is_marched(), "a deserter is caught and marched off")
	for k: int in 600:
		runaway.tick(0.1)
		if runaway.confined():
			break
	check(jail.holds(runaway) and jail.is_own(runaway), "and locked up at the end of it")


func test_prisoners_are_saved_and_loaded() -> void:
	var w := _world()
	var jail: Prison = w.jail
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var captive := _person(rival, jail.global_position + Vector3(6, 0, 6), "Captive")
	_set_down(captive, jail.global_position)
	jail.step(30.0)
	var ids := {}
	var id := func(n: Object) -> int:
		if n == null or not is_instance_valid(n):
			return -1
		if not ids.has(n):
			ids[n] = ids.size()
		return ids[n]
	var people := SaveGame._capture_people(rival, [player, rival], id)
	var entry: Dictionary = {}
	for e: Dictionary in people:
		if e.name == "Captive":
			entry = e
	check(entry.has("jailed") and int(entry.jailed.in) == id.call(jail) and not entry.jailed.own, "saved as held in the prison")
	check(absf(float(entry.jailed.time) - 30.0) < 1.0, "with the time served")
	jail.let_out()
	check(not captive.confined(), "let out")
	var nodes := {int(entry.jailed.in): jail}
	SaveGame._join_person(captive, entry, nodes)
	check(jail.holds(captive) and absf(jail.time_held(captive) - 30.0) < 1.0, "and put back in on loading")
