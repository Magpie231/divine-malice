extends TestCase
## Roadmap 62: a monument to the god, raised in stages from stone, wood and
## lives. Each stage widens the influence and awes the good villages; the
## finished monument wins the island.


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
	rival.spawn_villager(Vector3(70, 5, 20), Jobs.Job.NONE, "Elder").set_physics_process(false)
	return {"terrain": terrain, "player": player, "rival": rival}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _monument(player: Settlement) -> Monument:
	var m := player.build_now(BuildingDefs.Kind.MONUMENT, Vector3(-60, 5, 30)) as Monument
	return m


func test_masons_raise_it_from_the_store() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var m := _monument(player)
	await tree.process_frame
	check(m != null and m.stage == 0 and not m.is_finished(), "the footings are laid")
	check(player.can_place(BuildingDefs.Kind.MONUMENT, Vector3(-30, 5, -40)) != "", "only one to a village")
	var mason := _person(player, Vector3(-60, 5, 40), "Kojo")
	player.stock["stone"] = 200
	player.stock["wood"] = 200
	var stone := int(player.stock.stone)
	for k: int in 120:
		m.labour(mason, 1.0)
	check(m.progress > 0.2 and m.stage == 0, "two minutes of one mason's work: a quarter of a stage (%.2f)" % m.progress)
	var used := stone - int(player.stock.stone)
	check(absi(used - roundi(Balance.MONUMENT_STAGE_STONE * 0.25)) <= 1, "drawing its share of stone (%d)" % used)
	player.stock["stone"] = 0
	var was := m.progress
	check(not m.labour(mason, 10.0) and m.progress == was, "with the store out of stone, nothing goes up")


func test_each_stage_widens_the_influence_and_awes_the_good() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var m := _monument(player)
	await tree.process_frame
	var reach := m.influence_radius()
	var awe := rival.awe
	m._advance(1.0)
	check(m.stage == 1, "a stage finished")
	check(m.influence_radius() > reach, "the influence reaches further (%.0f m)" % m.influence_radius())
	check(player.in_influence(m.global_position + Vector3(0, 0, m.influence_radius() - 1.0)), "and the village's with it")
	check(rival.awe > awe, "Olumbeni is awed (%.2f)" % rival.awe)
	check(m.top() > Monument.TOPS[0], "it stands taller")


func test_a_follower_set_down_on_it_is_walled_in_and_one_beside_it_works_it() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var m := _monument(player)
	await tree.process_frame
	var mason := _person(player, Vector3(-40, 5, 30), "Kojo")
	check(Jobs.assign_from_drop(mason, m.global_position + Vector3(8.0, 0, 0)) == Jobs.Job.MASON, "set down beside it: a mason")
	var offering := _person(player, Vector3(-40, 5, 20), "Ama")
	Jobs.assign_from_drop(offering, m.global_position + Vector3(1.0, 0, 0))
	check(not offering.is_alive() and offering.cause_of_death == "immured", "set down on it: walled into the stone")
	check(m.immured == 1, "counted")
	check(is_equal_approx(m.progress, Balance.MONUMENT_IMMURE_WORK / Balance.MONUMENT_STAGE_WORK), "and worth a quarter of a stage (%.2f)" % m.progress)


## Magpie's crash: walling in someone with a home freed them on the spot,
## and their house went on reading the freed villager every tick.
func test_one_walled_in_leaves_their_house_and_lingers_out_of_sight() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var m := _monument(player)
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-40, 5, 0)) as House
	await tree.process_frame
	var wife := _person(player, Vector3(-40, 5, 4), "Esi")
	wife.female = true
	var husband := _person(player, Vector3(-40, 5, 5), "Kwame")
	husband.female = false
	house.move_in(wife)
	house.move_in(husband)
	check(Settlement.has_parents(house), "a couple at home")
	husband.grab()
	check(Jobs.assign_from_drop(husband, m.global_position) == Jobs.Job.NONE, "set down on the stone")
	husband.drop_at(m.global_position)  # The hand lets go after, as in the game.
	check(not husband.is_alive() and husband.entombed and is_instance_valid(husband), "walled in, and not freed under anyone")
	check(not house.residents.has(husband) and husband.home == null, "gone from his house")
	check(not husband.visible and not husband.is_in_group("corpses") and husband.collision_layer == 0, "nothing left to see, bury or grab")
	check(not Settlement.has_parents(house) and house.has_room(), "the house knows she is alone")
	husband._on_corpse_expired(husband._corpse_id)
	await tree.process_frame
	await tree.process_frame
	check(not is_instance_valid(husband), "freed when his corpse time is up")
	check(not Settlement.has_parents(house) and house.residents == [wife], "and the house still reads cleanly")


func test_masons_fall_from_it() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var m := _monument(player)
	await tree.process_frame
	m._advance(3.0)
	var mason := _person(player, m.global_position + Vector3(7.2, 0, 0), "Kofi")
	m.fall(mason)
	check(mason.state == Villager.State.AIRBORNE, "a mason falls")
	check(mason.global_position.y > 15.0, "from the top (%.0f m)" % mason.global_position.y)
	check(m.fallen == 1, "counted")
	check(sqrt(2.0 * 9.8 * (Monument.TOPS[1] - 1.0)) < Balance.LETHAL_IMPACT_SPEED, "from the first stage they'd live")
	check(sqrt(2.0 * 9.8 * Monument.TOPS[3]) > Balance.LETHAL_IMPACT_SPEED, "from the third, not")


func test_the_finished_monument_wins_the_island() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var game := GameState.new()
	game.settlement = player
	game.set_process(false)
	add(game)
	_person(player, Vector3(-60, 5, 8), "Someone")
	var m := _monument(player)
	await tree.process_frame
	check(game.check() == GameState.Outcome.PLAYING, "not yet")
	m._advance(float(Monument.STAGES))
	check(m.is_finished() and not m.can_be_worked(), "finished: no more masons wanted")
	check(game.check() == GameState.Outcome.WON and game.won_by == "monument", "the finished monument wins the island")
	m.restore(2, 0.5, 3, 1)
	check(m.stage == 2 and m.immured == 3 and SaveGame._type_of(m) == "monument", "and it saves and loads")
