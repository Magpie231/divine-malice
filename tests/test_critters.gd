extends TestCase
## Roadmap 78: rabbits in warrens hide, breed and nibble the harvest; foxes
## raid at night and run from people; wolf packs hunt the lone and howl;
## seals bask, flee to the sea and take a share of the catch; crabs pick
## beach bodies clean. Homes are placed, refilled and saved.


## A flat island at 5 m. With [param shore], the land east of x = 0 runs
## down to the sea: a beach about x = 10 to 14 and water past x = 15.
func _world(shore := false) -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	for j: int in 81:
		for i: int in 81:
			var x := i * 2.0 - 80.0
			var h := 5.0
			if shore and x > 0.0:
				h = maxf(5.0 - x * 11.0 / 30.0, -6.0)
			terrain.heights[j * 81 + i] = h
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-70, 5, -70))
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	# Homes and animals go here, so they are freed after the test.
	wildlife.props = add(Node3D.new())
	add(wildlife)
	wildlife.set_physics_process(false)
	return {"terrain": terrain, "player": player, "wildlife": wildlife}


func _sky(hour: float) -> DayNight:
	var sky := DayNight.new()
	sky.clock = hour / 24.0
	add(sky)
	sky.set_process(false)
	return sky


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _home(w: Dictionary, kind: CritterHome.Kind, at: Vector3, count: int) -> CritterHome:
	var wildlife: Wildlife = w.wildlife
	var home := wildlife.add_home(kind, at)
	for _k: int in count:
		wildlife.spawn_critter(home).set_physics_process(false)
	return home


func _run(animals: Array, seconds: float, until: Callable = Callable()) -> void:
	var t := 0.0
	while t < seconds:
		for c: Critter in animals:
			if is_instance_valid(c) and c.is_alive():
				c.tick(0.1)
		t += 0.1
		if until.is_valid() and until.call():
			return


func test_rabbits_hide_from_people_and_come_out_again() -> void:
	var w := _world()
	var warren := _home(w, CritterHome.Kind.WARREN, Vector3(20, 5, 20), 3)
	await tree.process_frame
	var rabbits := warren.living()
	check(rabbits.size() == 3, "three rabbits in the warren")
	_run(rabbits, 3.0)
	check(rabbits.all(func(r: Critter) -> bool: return r.is_on_foot() and not r.is_hidden()), "grazing about it")
	var walker := _person(w.player, Vector3(24, 5, 20), "Ama")
	_run(rabbits, 6.0, func() -> bool: return rabbits.all(func(r: Critter) -> bool: return r.is_hidden()))
	check(rabbits.all(func(r: Critter) -> bool: return r.is_hidden()), "someone comes near and they bolt underground")
	check(not rabbits[0].can_grab(), "where the hand can't reach them")
	walker.global_position = Vector3(-60, 5, -60)
	_run(rabbits, Balance.RABBIT_HIDE_TIME + 1.0)
	check(rabbits.all(func(r: Critter) -> bool: return not r.is_hidden()), "and come out once it's quiet")


func test_warrens_breed_and_fill_in_when_empty() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var warren := _home(w, CritterHome.Kind.WARREN, Vector3(20, 5, 20), 3)
	await tree.process_frame
	wildlife.step(Balance.RABBIT_BREED_TIME + 1.0)
	check(warren.count() == 4, "a kit a minute (%d)" % warren.count())
	for r in warren.living():
		r.die("caught")
	check(warren.count() == 0, "all eaten")
	wildlife.step(Balance.WARREN_FILL_TIME + 1.0)
	check(warren.count() == 2, "an empty warren fills in again (%d)" % warren.count())


func test_rabbits_nibble_the_harvest() -> void:
	var w := _world()
	var field_at := Vector3(10, 5, 10)
	check(is_equal_approx(Wildlife.nibble_at(field_at), 1.0), "no rabbits, the whole harvest")
	_home(w, CritterHome.Kind.WARREN, Vector3(14, 5, 10), 10)
	await tree.process_frame
	check(is_equal_approx(Wildlife.nibble_at(field_at), 0.9), "ten rabbits take a tenth (%.2f)" % Wildlife.nibble_at(field_at))
	_home(w, CritterHome.Kind.WARREN, Vector3(6, 5, 10), 40)
	await tree.process_frame
	check(is_equal_approx(Wildlife.nibble_at(field_at), 1.0 - Balance.RABBIT_NIBBLE_MAX), "but never more than the cap")
	check(is_equal_approx(Wildlife.nibble_at(Vector3(-60, 5, 60)), 1.0), "and fields far off are spared")


func test_a_fox_steals_from_an_unwatched_store_at_night_and_runs_from_people() -> void:
	var w := _world()
	var player: Settlement = w.player
	player.stock["food"] = 20
	_sky(23.0)
	var den := _home(w, CritterHome.Kind.DEN, Vector3(-30, 5, -50), 1)
	await tree.process_frame
	var fox := den.living()[0]
	_run([fox], 120.0, func() -> bool: return player.stock.food < 20)
	check(player.stock.food == 20 - Balance.FOX_STEAL, "a fox takes food from the store (%d left)" % player.stock.food)
	check(fox.state == Critter.State.FLEE, "and runs off home")
	_run([fox], 60.0, func() -> bool: return fox.state == Critter.State.REST)
	check(fox.state == Critter.State.REST, "where it lies up")
	_run([fox], 120.0)
	check(player.stock.food == 20 - Balance.FOX_STEAL, "once a night")
	var walker := _person(player, fox.global_position + Vector3(6, 0, 0), "Kofi")
	_run([fox], 1.0)
	check(fox.state == Critter.State.FLEE and fox.global_position.distance_to(walker.global_position) > 6.0, "it runs from anyone who comes near")


func test_a_watched_store_is_safe() -> void:
	var w := _world()
	var player: Settlement = w.player
	player.stock["food"] = 20
	_sky(23.0)
	_person(player, Vector3(-66, 5, -70), "Guard")
	var den := _home(w, CritterHome.Kind.DEN, Vector3(-30, 5, -50), 1)
	await tree.process_frame
	_run(den.living(), 60.0)
	check(player.stock.food == 20, "nothing is taken with someone by the store")


func test_a_fox_set_down_in_a_pen_kills_a_goat() -> void:
	var w := _world()
	var player: Settlement = w.player
	var pen := player.build_now(BuildingDefs.Kind.PEN, Vector3(-40, 5, 30)) as GoatPen
	var goat := Goat.new()
	goat.terrain = w.terrain
	goat.position = pen.global_position + Vector3(1, 0, 0)
	goat.pen = pen
	add(goat)
	goat.set_physics_process(false)
	var den := _home(w, CritterHome.Kind.DEN, Vector3(30, 5, 30), 1)
	await tree.process_frame
	var fox := den.living()[0]
	fox.grab()
	check(fox.state == Critter.State.HELD, "lifted")
	fox.drop_at(pen.global_position)
	_run([fox], 1.0)
	check(not goat.is_alive() and goat.cause == "fox", "set down in the pen, it kills a goat (%s)" % goat.cause)
	check(fox.state == Critter.State.FLEE, "and bolts")


func test_wolves_take_the_lone_at_night_but_not_a_crowd() -> void:
	var w := _world()
	var lair := _home(w, CritterHome.Kind.LAIR, Vector3(40, 5, 40), 3)
	await tree.process_frame
	var wolf := lair.living()[0]
	var lone := _person(w.player, Vector3(30, 5, 20), "Ama")
	check(wolf.find_prey(lair.global_position, Balance.WOLF_HUNT_RANGE, false, false) == null, "by day they leave people be")
	check(wolf.find_prey(lair.global_position, Balance.WOLF_HUNT_RANGE, false, true) == lone, "at night someone walking alone is prey")
	var friend := _person(w.player, Vector3(31, 5, 20), "Kofi")
	check(wolf.find_prey(lair.global_position, Balance.WOLF_HUNT_RANGE, false, true) != null, "two together still are")
	_person(w.player, Vector3(30, 5, 21), "Kwame")
	check(wolf.find_prey(lair.global_position, Balance.WOLF_HUNT_RANGE, false, true) == null, "but not three")
	friend.global_position = Vector3(-60, 5, -60)
	check(wolf.find_prey(lair.global_position, Balance.WOLF_HUNT_RANGE * 2.0, false, true) != friend, "nor anyone inside a village")
	var goat := Goat.new()
	goat.terrain = w.terrain
	goat.position = Vector3(44, 5, 30)
	add(goat)
	goat.set_physics_process(false)
	await tree.process_frame
	check(wolf.find_prey(lair.global_position, Balance.WOLF_HUNT_RANGE) == goat, "a goat any time")
	wolf.hunger = 0.0
	_run(lair.living(), 40.0, func() -> bool: return not goat.is_alive())
	check(not goat.is_alive() and goat.cause == "mauled", "and the pack runs it down")


func test_howls_frighten_villages_near_a_pack() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	_home(w, CritterHome.Kind.LAIR, Vector3(40, 5, 40), 3)
	await tree.process_frame
	var near := _person(w.player, Vector3(0, 5, 0), "Near")
	var far := _person(w.player, Vector3(-70, 5, -70), "Far")
	near.fear = 0.0
	far.fear = 0.0
	wildlife.howl_all(false)
	check(is_equal_approx(near.fear, Balance.WOLF_HOWL_FEAR), "a village within earshot is frightened (%.3f)" % near.fear)
	check(far.fear == 0.0, "one far off isn't")
	wildlife.howl_all(true)
	check(is_equal_approx(near.fear, Balance.WOLF_HOWL_FEAR + Balance.WOLF_HOWL_FEAR_BLOOD), "twice as much under a red moon")


func test_wolves_howl_at_dusk_and_midnight() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var sky := _sky(12.0)
	_home(w, CritterHome.Kind.LAIR, Vector3(40, 5, 40), 3)
	await tree.process_frame
	var near := _person(w.player, Vector3(0, 5, 0), "Near")
	near.fear = 0.0
	wildlife.step(0.1)
	check(near.fear == 0.0, "quiet by day")
	sky.clock = 22.0 / 24.0
	wildlife.step(0.1)
	check(near.fear > 0.0, "a howl as night falls")
	var after_dusk := near.fear
	wildlife.step(0.1)
	check(near.fear == after_dusk, "only once")
	sky.clock = 0.2 / 24.0
	wildlife.step(0.1)
	check(near.fear > after_dusk, "and again at midnight")


func test_a_wolf_set_down_rages_and_soldiers_kill_it_in_two_blows() -> void:
	var w := _world()
	var lair := _home(w, CritterHome.Kind.LAIR, Vector3(40, 5, 40), 1)
	await tree.process_frame
	var wolf := lair.living()[0]
	wolf.grab()
	wolf.drop_at(Vector3(0, 5, 0))
	_run([wolf], 0.6)
	check(wolf.is_roused(), "set down, it goes for anyone")
	var soldier := _person(w.player, wolf.global_position + Vector3(1, 0, 0), "Spear")
	soldier.set_job(Jobs.Job.SOLDIER, soldier.global_position)
	soldier.arm_with(Jobs.Arms.SPEAR)
	wolf.take_hit("speared", soldier)
	check(wolf.is_alive(), "one blow isn't enough")
	wolf.take_hit("speared", soldier)
	check(not wolf.is_alive(), "two are")


func test_a_blood_night_sends_the_packs_to_the_good_village() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var sky := _sky(23.0)
	var rival := Settlement.new()
	rival.terrain = w.terrain
	rival.good = true
	add(rival)
	rival.set_physics_process(false)
	rival.add_to_group("rivals")
	rival.build_storehouse(Vector3(60, 5, -60))
	var lair := _home(w, CritterHome.Kind.LAIR, Vector3(40, 5, 40), 3)
	await tree.process_frame
	(w.player as Settlement).blood_night = true
	wildlife.step(0.1)
	check(lair.living().all(func(c: Critter) -> bool: return c.raid_village == rival), "every wolf is sent at the good village")
	(w.player as Settlement).blood_night = false
	sky.clock = 10.0 / 24.0
	wildlife.step(0.1)
	check(lair.living().all(func(c: Critter) -> bool: return c.raid_village == null), "and called off at dawn")


func test_seals_flop_into_the_sea_and_haul_out_again() -> void:
	var w := _world(true)
	_sky(12.0)
	var colony := _home(w, CritterHome.Kind.COLONY, Vector3(11, 1, 0), 4)
	await tree.process_frame
	var seals := colony.living()
	var terrain: Terrain = w.terrain
	check(seals.all(func(s: Critter) -> bool: return terrain.height_at(s.global_position.x, s.global_position.z) > -0.4), "basking on the beach")
	var walker := _person(w.player, Vector3(-2, 5, 0), "Ama")
	_run(seals, 20.0, func() -> bool: return seals.all(func(s: Critter) -> bool: return s.state == Critter.State.SWIM))
	check(seals.all(func(s: Critter) -> bool: return s.state == Critter.State.SWIM), "someone comes near and they take to the water")
	walker.global_position = Vector3(-70, 5, 60)
	_run(seals, Balance.SEAL_QUIET_TIME + 40.0, func() -> bool: return seals.all(func(s: Critter) -> bool: return s.state == Critter.State.REST))
	check(seals.all(func(s: Critter) -> bool: return s.state == Critter.State.REST), "and haul out once it's quiet")


func test_a_seal_thrown_inland_dies() -> void:
	var w := _world(true)
	var colony := _home(w, CritterHome.Kind.COLONY, Vector3(11, 1, 0), 1)
	await tree.process_frame
	var seal := colony.living()[0]
	seal.grab()
	seal.drop_at(Vector3(-50, 5, 0))
	_run([seal], 1.0)
	check(seal.stranded > 0.0, "it can't get back to the sea")
	_run([seal], Balance.SEAL_STRANDED_TIME + 1.0)
	check(not seal.is_alive(), "and dies there")


func test_seals_take_a_share_of_the_catch() -> void:
	var w := _world(true)
	check(is_equal_approx(Wildlife.seal_share_at(Vector3(5, 3, 0)), 1.0), "no seals, the whole catch")
	_home(w, CritterHome.Kind.COLONY, Vector3(11, 1, 0), 4)
	await tree.process_frame
	check(is_equal_approx(Wildlife.seal_share_at(Vector3(5, 3, 0)), 1.0 - Balance.SEAL_THIEF_SHARE), "a colony nearby takes its share")
	check(is_equal_approx(Wildlife.seal_share_at(Vector3(5, 3, 70)), 1.0), "one far off doesn't")


func test_crabs_hide_and_pick_a_body_clean() -> void:
	var w := _world(true)
	var wildlife: Wildlife = w.wildlife
	_sky(23.0)
	var beach := wildlife.add_crab_beach(Vector3(12, 1, 0), 30)
	beach.set_physics_process(false)
	await tree.process_frame
	check(beach.count() > 10, "a crowd of crabs on the beach (%d)" % beach.count())
	beach.step(2.0)
	check(beach.out_count() == beach.count(), "all out at night")
	var drowned := _person(w.player, Vector3(12, 1, 1), "Ama")
	drowned.die("drowned")
	beach.step(2.0)
	check(drowned.can_rise(), "a fresh body could still be raised")
	for _k: int in ceili(Balance.CRAB_PICK_TIME / 2.0) + 1:
		beach.step(2.0)
	check(drowned.picked_clean, "the crabs pick it clean")
	check(not drowned.can_rise(), "and nothing is left to raise")
	var walker := _person(w.player, Vector3(12, 1, -2), "Kofi")
	beach.step(1.0)
	check(beach.out_count() < beach.count(), "they dig in when someone comes near")
	walker.global_position = Vector3(-70, 5, 60)
	beach.step(2.0)
	check(beach.out_count() == beach.count(), "and come out again")


func test_fire_kills_and_flings_wild_things() -> void:
	var w := _world()
	var warren := _home(w, CritterHome.Kind.WARREN, Vector3(20, 5, 20), 3)
	var lair := _home(w, CritterHome.Kind.LAIR, Vector3(-20, 5, 20), 1)
	await tree.process_frame
	var near := warren.living()
	Critter.blast(tree, Vector3(20, 5, 20), 6.0, 15.0, 8.0, "burned")
	check(near.all(func(c: Critter) -> bool: return not c.is_alive()), "a fireball kills those in the blast")
	check(lair.living().size() == 1, "and spares those far off")


func test_an_empty_lair_takes_in_a_new_pack() -> void:
	var w := _world()
	var wildlife: Wildlife = w.wildlife
	var lair := _home(w, CritterHome.Kind.LAIR, Vector3(40, 5, 40), 2)
	await tree.process_frame
	for c in lair.living():
		c.die("speared")
	wildlife.step(Balance.WOLF_RETURN_TIME - 1.0)
	check(lair.count() == 0, "it stands empty a while")
	wildlife.step(2.0)
	check(lair.count() >= Balance.WOLF_PACK_SIZE.x, "then a new pack comes (%d)" % lair.count())


func test_homes_are_saved() -> void:
	var w := _world(true)
	var wildlife: Wildlife = w.wildlife
	_home(w, CritterHome.Kind.WARREN, Vector3(-20, 5, 20), 5)
	_home(w, CritterHome.Kind.LAIR, Vector3(-40, 5, 40), 3)
	var colony := _home(w, CritterHome.Kind.COLONY, Vector3(11, 1, 0), 0)
	colony.vacant_for = 50.0
	await tree.process_frame
	var data := wildlife.capture()
	wildlife.restore(data)
	await tree.process_frame
	var kinds := {}
	for home in wildlife.homes:
		kinds[home.kind] = home
	check(wildlife.homes.size() == 3, "every home comes back")
	check((kinds[CritterHome.Kind.WARREN] as CritterHome).count() == 5, "the warren with its rabbits")
	check((kinds[CritterHome.Kind.LAIR] as CritterHome).count() == 3, "the lair with its pack")
	check(is_equal_approx((kinds[CritterHome.Kind.COLONY] as CritterHome).vacant_for, 50.0), "an empty colony still empty")


func test_populate_places_every_kind() -> void:
	var terrain := Terrain.new()
	terrain.cells = 120
	terrain.cell_size = 2.0
	terrain.verts_per_side = 121
	terrain.half_extent = 120.0
	terrain.heights.resize(121 * 121)
	for j: int in 121:
		for i: int in 121:
			# Hills to the west, grass in the middle, a beach and the sea east.
			var x := i * 2.0 - 120.0
			var h := 5.0
			if x < -30.0:
				h = minf(5.0 + (-30.0 - x) * 0.45, 45.0)
			elif x > 40.0:
				h = maxf(5.0 - (x - 40.0) * 0.5, -8.0)
			terrain.heights[j * 121 + i] = h
	add(terrain)
	terrain.build()
	# A wood in the middle for the foxes.
	for k: int in 30:
		var t := Node3D.new()
		t.position = Vector3(-10 + (k % 6) * 4.0, 5, -60 + (k / 6) * 4.0)
		t.add_to_group("trees")
		add(t)
	var wildlife := Wildlife.new()
	wildlife.terrain = terrain
	# Homes and animals go here, so they are freed after the test.
	wildlife.props = add(Node3D.new())
	add(wildlife)
	wildlife.set_physics_process(false)
	var made := wildlife.populate_critters([])
	var counts := {}
	for home in wildlife.homes:
		counts[home.kind] = int(counts.get(home.kind, 0)) + 1
	check(made == wildlife.homes.size() and made > 0, "homes placed (%d)" % made)
	for kind: CritterHome.Kind in [CritterHome.Kind.WARREN, CritterHome.Kind.DEN, CritterHome.Kind.LAIR, CritterHome.Kind.COLONY]:
		check(int(counts.get(kind, 0)) >= 1, "at least one of kind %d" % kind)
	for home in wildlife.homes:
		var h := terrain.height_at(home.global_position.x, home.global_position.z)
		match home.kind:
			CritterHome.Kind.LAIR:
				check(h >= 12.0, "a lair up in the hills (%.0f m)" % h)
			CritterHome.Kind.COLONY:
				check(h < 2.0, "a colony on the shore (%.1f m)" % h)
		check(home.count() > 0, "each with its animals")
	wildlife.spawn_scenery()
	check(not wildlife.beaches.is_empty(), "and crabs on the beaches")
