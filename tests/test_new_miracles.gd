extends TestCase
## Roadmap 81: five new miracles. The Tidal Wave, the Locust Swarm, the
## Plague of Rats, Night Terrors and the Call of the Wild.


## A flat island at 3 m; with [param sea], everything east of x = 0 is deep
## sea instead.
func _world(sea := false) -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	for j: int in 81:
		for i: int in 81:
			terrain.heights[j * 81 + i] = -10.0 if sea and i > 40 else 3.0
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-60, 3, -60))
	player.stock = {"wood": 200, "stone": 200, "food": 100}
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	add(wildlife)
	wildlife.set_physics_process(false)
	return {"terrain": terrain, "player": player, "wildlife": wildlife}


func _person(w: Dictionary, at: Vector3, person_name: String, child := false) -> Villager:
	var v: Villager = (w.player as Settlement).spawn_villager(at, Jobs.Job.NONE, person_name, child)
	v.hunger = -1000.0
	v._sleep_offset = 0.0
	v.set_physics_process(false)
	return v


func test_every_new_miracle_is_on_the_bar_with_a_key() -> void:
	for kind: MiracleDefs.Kind in [MiracleDefs.Kind.TIDAL_WAVE, MiracleDefs.Kind.LOCUST_SWARM, MiracleDefs.Kind.PLAGUE_OF_RATS, MiracleDefs.Kind.NIGHT_TERRORS, MiracleDefs.Kind.CALL_OF_THE_WILD]:
		var k := MiracleDefs.BAR.find(kind)
		check(k >= 0, "%s is on the bar" % MiracleDefs.display_name(kind))
		check(InputMap.has_action("miracle_%d" % (k + 1)), "and has a key (miracle_%d)" % (k + 1))
		check(MiracleIcons.icon(kind) != null, "and an icon")
	check(MiracleDefs.cast_style(MiracleDefs.Kind.TIDAL_WAVE) == MiracleDefs.Cast.DRAG, "the wave is dragged")


func test_locusts_strip_the_fields_under_them_and_the_rain_kills_them() -> void:
	var w := _world()
	var player: Settlement = w.player
	var near := player.build_field(Vector3(10, 3, 0))
	var far := player.build_field(Vector3(-50, 3, 40))
	var v := _person(w, Vector3(5, 3, 5), "Ama")
	await tree.process_frame
	var swarm := LocustSwarm.create(Vector3(0, 3, 0), w.terrain, 7)
	add(swarm)
	swarm.set_physics_process(false)
	var t := 0.0
	while t < Balance.LOCUST_EAT_TIME + 0.5:
		swarm.step(0.25)
		t += 0.25
	check(not near.can_be_worked() and near.fallow_time > Balance.LOCUST_FALLOW - 30.0, "the field under it is eaten bare")
	check(far.can_be_worked(), "a field out of its reach is not")
	check(swarm.eaten == 1, "one field eaten (%d)" % swarm.eaten)
	check(v.fear > 0.0 and v.is_alive(), "the people under it are frightened, not hurt")
	var weather := Weather.new()
	weather.natural = false
	add(weather)
	weather.set_physics_process(false)
	weather.spawn_cloud(Cloud.Kind.RAIN, swarm.global_position)
	swarm.step(0.25)
	check(swarm.dead and swarm.ended == "rain", "rain beats it out of the air (%s)" % swarm.ended)


func test_rats_eat_a_share_of_the_store_and_scatter_the_village() -> void:
	var w := _world()
	var player: Settlement = w.player
	var store: Storehouse = player.storehouse
	var child := _person(w, store.global_position + Vector3(4, 0, 0), "Kwesi", true)
	var plague := Pestilence.new()
	add(plague)
	plague.set_physics_process(false)
	check(RatPlague.refusal(tree, Vector3(40, 3, 40)) == "store", "they need a store or a granary to be laid on")
	check(RatPlague.refusal(tree, store.global_position) == "", "the store will do")
	var rats := RatPlague.create(RatPlague.target_at(tree, store.global_position), w.terrain, 3)
	rats.plague = true
	add(rats)
	rats.set_physics_process(false)
	await tree.process_frame
	rats.step(0.5)
	check(child.state == Villager.State.MOVING, "a child near the store runs from them")
	var t := 0.5
	while t < Balance.RATS_TIME + 1.0 and is_instance_valid(rats) and not rats.is_queued_for_deletion():
		rats.step(0.5)
		t += 0.5
	check(int(player.stock.food) == 60, "40%% of the food is gone (%d left)" % int(player.stock.food))
	check(rats.infected >= 1, "and these ones carried the plague in (%d)" % rats.infected)
	player.stock.food = 0
	check(RatPlague.refusal(tree, store.global_position) == "empty", "an empty store isn't worth it")


func test_night_terrors_wake_the_sleepers_who_stay_up_all_night() -> void:
	var w := _world()
	var player: Settlement = w.player
	var sky := DayNight.new()
	add(sky)
	sky.set_process(false)
	sky.clock = 0.0  # Midnight.
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(10, 3, 10)) as House
	var v := _person(w, Vector3(14, 3, 14), "Esi")
	house.move_in(v)
	var t := 0.0
	while t < 30.0 and not v.is_asleep():
		v.tick(0.1)
		t += 0.1
	check(v.is_asleep() and v.indoors, "asleep at home (%.1f s)" % t)
	check(NightTerror.refusal(tree, Vector3(60, 3, 60)) == "nobody", "nobody asleep out there")
	var before := v.fear
	check(NightTerror.cast(player, house.global_position) == 1, "one sleeper woken")
	check(not v.indoors and not v.is_asleep(), "out of bed and out of doors")
	check(v.fear >= before + Balance.TERROR_FEAR - 0.01, "and more afraid")
	check(not v.wants_sleep() and not v.can_tryst(), "no sleep and no children for the rest of the night")
	sky.clock = 0.5  # Noon: the night that frightened them is over.
	v.wants_sleep()
	check(not v.sleepless, "by day it has passed")
	check(NightTerror.refusal(tree, house.global_position) == "day", "and it can't be cast by day")


func test_the_call_of_the_wild_brings_the_beasts_running_to_attack() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var lair := wildlife.add_home(CritterHome.Kind.LAIR, Vector3(60, 3, 60))
	var wolf := wildlife.spawn_critter(lair)
	wolf.set_physics_process(false)
	var cave := wildlife.add_cave(Vector3(-60, 3, 60), Vector3.BACK)
	var bear := wildlife.spawn_bear(cave)
	bear.set_physics_process(false)
	var v := _person(w, Vector3(0, 3, -4), "Yaw")
	await tree.process_frame
	check(WildCall.listeners(tree, Vector3(0, 3, 0)).size() == 2, "a wolf and a bear within earshot")
	check(WildCall.cast(w.player, Vector3(0, 3, 0)) == 2, "both answer")
	check(wolf.is_roused() and bear.is_roused(), "enraged")
	var t := 0.0
	var start_wolf := wolf.global_position.distance_to(Vector3.ZERO)
	while t < Balance.WILD_TIME and v.is_alive() and v.fear < 0.5:
		wolf.tick(0.1)
		bear.tick(0.1)
		t += 0.1
	check(wolf.global_position.distance_to(Vector3.ZERO) < start_wolf - 20.0, "the wolf came running")
	check(not v.is_alive() or v.state == Villager.State.AIRBORNE or v.fear >= 0.5, "and went for the one standing there (%.1f s)" % t)


func test_a_tidal_wave_comes_ashore_and_takes_what_it_reaches() -> void:
	var w := _world(true)
	var player: Settlement = w.player
	check(TidalWave.refusal(w.terrain, Vector3(-30, 3, 0), Vector3(-60, 3, 0)) == "dry", "it must start at sea")
	check(TidalWave.refusal(w.terrain, Vector3(40, 0, 0), Vector3(70, 0, 0)) == "shore", "and run at a shore")
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-16, 3, 0)) as House
	var field := player.build_field(Vector3(-34, 3, 14))
	var v := _person(w, Vector3(-8, 3, -6), "Kojo")
	var safe := _person(w, Vector3(-20, 3, 70), "Afua")
	await tree.process_frame
	var food := int(player.stock.food)
	var wave := TidalWave.create(Vector3(40, -10, 0), Vector3(-20, 3, 0), w.terrain, 11)
	check(absf(wave.width - Balance.TIDE_WIDTH_MAX) < 0.1 and absf(wave.run - Balance.TIDE_RUN_MAX) < 0.1, "a long drag makes a big wave")
	add(wave)
	wave.set_physics_process(false)
	var t := 0.0
	while t < 30.0 and not wave.done:
		wave.step(0.1)
		t += 0.1
	check(wave.done, "it ran its course (%.1f s)" % t)
	check(not v.is_alive() or v.state == Villager.State.AIRBORNE, "the one on the shore was carried off")
	check(safe.is_alive() and safe.state != Villager.State.AIRBORNE, "the one out of its way wasn't")
	check(not is_instance_valid(house) or house.is_queued_for_deletion() or wave.flattened >= 1, "the hut is knocked flat")
	check(not field.can_be_worked() and field.fallow_time > Balance.SEASON_LENGTH - 1.0, "the field is swamped for a season")
	check(int(player.stock.food) == food + Balance.TIDE_CATCH, "and it left a catch for the store (%d)" % int(player.stock.food))
