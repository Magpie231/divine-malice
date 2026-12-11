extends TestCase
## Roadmap 63: spies and saboteurs. A devoted follower set down in a good
## village lives among its people, whispers their hope away, poisons wells,
## starts fires and leaves the gate open, until the village finds them out.


## Flat land at 5 m: your village round (-60, 0), Olumbeni round (60, 0).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 100
	terrain.cell_size = 2.0
	terrain.verts_per_side = 101
	terrain.half_extent = 100.0
	terrain.heights.resize(101 * 101)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	var pestilence := Pestilence.new()
	pestilence.set_physics_process(false)
	add(pestilence)
	var spies := Spies.new()
	spies.set_physics_process(false)
	add(spies)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-60, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(60, 5, 0))
	rival.spawn_villager(Vector3(60, 5, -30), Jobs.Job.NONE, "Elder").set_physics_process(false)
	var god := GoodGod.new()
	god.settlement = rival
	god.set_physics_process(false)
	add(god)
	return {"terrain": terrain, "player": player, "rival": rival, "spies": spies, "god": god}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, 0)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _devoted(player: Settlement, villager_name: String) -> Villager:
	var v := _person(player, Vector3(-60, 5, 12), villager_name)
	v.devotion = 0.8
	v.zealot = true
	return v


## Sets [param v] down at [param at], as the hand would.
func _drop(v: Villager, at: Vector3) -> void:
	v.global_position = at
	Jobs.assign_from_drop(v, at)


func test_a_devoted_follower_set_down_among_the_good_lives_there_as_a_spy() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var timid := _person(player, Vector3(-60, 5, 14), "Ama")
	_drop(timid, Vector3(62, 5, 10))
	check(timid.settlement == player and timid.spy_for == null, "a follower who isn't devoted won't stay")
	var spy := _devoted(player, "Kofi")
	_drop(spy, Vector3(62, 5, 10))
	check(spy.settlement == rival and spy.spy_for == player, "a devoted one lives among them, as one of them")
	(w.spies as Spies).step(Balance.SPY_CHECK)
	await tree.process_frame
	check(Spies.has_mark(spy), "marked, for your eyes only")
	check(spy.describe().contains("your spy"), "and the inspector says so")
	_drop(spy, Vector3(-58, 5, 6))
	check(spy.settlement == player and spy.spy_for == null, "lifted out and set down at home: called home")


func test_a_spy_whispers_the_village_hope_away() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	await tree.process_frame
	var spy := _devoted(w.player, "Kofi")
	_drop(spy, Vector3(62, 5, 10))
	var near := _person(rival, Vector3(66, 5, 10), "Near")
	var far := _person(rival, Vector3(60, 5, -40), "Far")
	near.hope = 0.6
	far.hope = 0.6
	var spies: Spies = w.spies
	spies._rested[spy] = INF  # Whispering only.
	for k: int in 12:
		spies.step(Balance.SPY_CHECK)
	check(near.hope < 0.6 - 0.1, "those near them lose hope (%.2f)" % near.hope)
	check(is_equal_approx(far.hope, 0.6), "those out of earshot don't")
	check(spy.suspicion > 0.0 and spy.suspicion < 0.1, "and the village wonders, a little (%.3f)" % spy.suspicion)


func test_a_spy_poisons_the_well_and_starts_fires() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	await tree.process_frame
	var well := rival.build_now(BuildingDefs.Kind.WELL, Vector3(70, 5, 14))
	var house := rival.build_now(BuildingDefs.Kind.HOUSE, Vector3(50, 5, 20))
	await tree.process_frame
	var spy := _devoted(w.player, "Kofi")
	_drop(spy, Vector3(62, 5, 10))
	var drinkers: Array[Villager] = []
	for k: int in 4:
		drinkers.append(_person(rival, Vector3(72 + k, 5, 16), "Drinker%d" % k))
	var spies: Spies = w.spies
	check(spies.sabotage(spy, Spies.Deed.POISON), "the spy poisons the well")
	var sick := drinkers.filter(func(v: Villager) -> bool: return v.health != Villager.Health.WELL).size()
	check(sick == Balance.SPY_POISON_VICTIMS, "and the people nearest it catch the plague (%d)" % sick)
	check(spy.health == Villager.Health.WELL, "but not the spy")
	_person(rival, spy.global_position + Vector3(3, 0, 0), "Nosy")
	var was := spy.suspicion
	check(spies.sabotage(spy, Spies.Deed.FIRE), "the spy starts a fire")
	check(FireSystem.current.is_burning(house) or FireSystem.current.is_burning(well) or FireSystem.current.is_burning(rival.storehouse), "something of theirs burns")
	check(spy.suspicion > was + Balance.SPY_DEED_SUSPICION, "seen at it, they're suspected all the more (%.2f)" % spy.suspicion)


func test_the_gate_is_left_open_for_a_raid() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	var defender := _person(rival, Vector3(58, 5, -6), "Guard")
	defender.set_job(Jobs.Job.SOLDIER, defender.global_position)
	defender.set_recruit(false)
	var raider := _person(player, Vector3(62, 5, -14), "Raider")
	raider.set_job(Jobs.Job.SOLDIER, raider.global_position)
	raider.set_recruit(false)
	check(not rival.armed_intruders().is_empty(), "a soldier of yours is on their land")
	var spy := _devoted(player, "Kofi")
	_drop(spy, Vector3(62, 5, 10))
	check(god.call_to_arms() == 0 and not defender.is_defending(), "with the gate left open, nobody turns out")
	check(spy.suspicion >= Balance.SPY_GATE_SUSPICION, "but someone will remember who opened it")
	check((w.spies as Spies).gate_open(rival), "the watch keeps quiet")
	(w.spies as Spies).step(Balance.SPY_GATE_TIME + 1.0)
	check(god.call_to_arms() >= 1, "a while later they wake up to it")


func test_found_out_a_spy_is_hanged_by_the_broken_and_sent_home_by_the_hopeful() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var crowd := _person(rival, Vector3(56, 5, 6), "Ekua")
	for v in rival.villagers:
		v.hope = 0.1
	var spy := _devoted(player, "Kofi")
	_drop(spy, Vector3(62, 5, 10))
	spy.suspicion = 1.0
	(w.spies as Spies).step(Balance.SPY_CHECK)
	await tree.process_frame
	check(not spy.is_alive() and spy.cause_of_death == "hanged", "a village without hope hangs them")
	var gibbets := rival.buildings.filter(func(b: Node3D) -> bool: return b is Gibbet)
	check(gibbets.size() == 1 and (gibbets[0] as Gibbet).body == spy, "on a gibbet put up for the occasion")
	for v in rival.villagers:
		v.hope = 0.9
	var second := _devoted(player, "Yaw")
	_drop(second, Vector3(62, 5, 10))
	second.hope = 0.0
	second.suspicion = 1.0
	(w.spies as Spies).step(Balance.SPY_CHECK)
	check(second.is_alive() and second.settlement == player and second.spy_for == null, "a hopeful village sends them home")
	check(second.hope >= Balance.SPY_CHANGED_HOPE - 0.01 and second.devotion == 0.0 and not second.zealot, "changed")


func test_a_spy_who_comes_to_hope_stops_reporting_and_spies_save() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var spy := _devoted(player, "Kofi")
	_drop(spy, Vector3(62, 5, 10))
	spy.add_hope(0.5)
	check(spy.hope < 0.5, "the devout are slow to hope (%.2f)" % spy.hope)
	var keeper := _devoted(player, "Abena")
	_drop(keeper, Vector3(56, 5, -10))
	keeper.suspicion = 0.4
	spy.hope = Balance.SPY_TURN_HOPE
	var spies: Spies = w.spies
	spies._rested[spy] = INF
	spies.step(Balance.SPY_CHECK)
	check(spy.spy_for == null and spy.settlement == rival, "too hopeful: they've gone over to them")
	var people: Array = SaveGame._capture_people(rival, [player, rival], func(n: Object) -> int: return n.get_instance_id() if n else -1)
	var saved: Array = people.filter(func(p: Dictionary) -> bool: return p.name == "Abena")
	check(saved.size() == 1 and saved[0].has("spy") and int(saved[0].spy["for"]) == 0 and absf(float(saved[0].spy.suspicion) - 0.4) < 0.05, "a spy is saved with whom they spy for")
