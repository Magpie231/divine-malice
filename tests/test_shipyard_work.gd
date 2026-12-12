extends TestCase
## Roadmap 79, the third part: boatwrights building hulls in stages on the
## slipway, war canoes, blood on the bow, storms, and boats running up onto
## the beach.


## Two islands across a 40 m channel: the home island to x = -15 (a beach
## at 1 m from x = -32), the sea, then an island from x = 25 (a beach to
## x = 35). The store at (-60, 0).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 100
	terrain.cell_size = 2.0
	terrain.verts_per_side = 101
	terrain.half_extent = 100.0
	terrain.heights.resize(101 * 101)
	for j: int in 101:
		for i: int in 101:
			var x := i * 2.0 - 100.0
			var h := -5.0
			if x < -32.0:
				h = 5.0
			elif x < -15.0:
				h = 1.0
			elif x > 35.0:
				h = 4.0
			elif x > 25.0:
				h = 1.0
			terrain.heights[j * 101 + i] = h
	add(terrain)
	terrain.build()
	var fleet := Fleet.new()
	add(fleet)
	fleet.set_physics_process(false)
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-60, 5, 0))
	player.add_resource("wood", 200)
	return {"terrain": terrain, "player": player, "fleet": fleet}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _yard(player: Settlement) -> Shipyard:
	var yard := player.build_now(BuildingDefs.Kind.SHIPYARD, Vector3(-24, 1, 0), 1) as Shipyard
	yard.set_physics_process(false)
	return yard


func _wright(w: Dictionary, yard: Shipyard) -> Villager:
	var v := _person(w.player, Vector3(-26, 1, 2), "Kofi")
	v.job = Jobs.Job.BOATWRIGHT
	v.work_target = yard
	return v


## [param seconds] of a boatwright's work on [param yard].
func _work(yard: Shipyard, v: Villager, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		yard.labour(v, 0.5)
		t += 0.5


func test_boatwrights_build_hulls_in_stages() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	for k: int in 200:
		yard.step(1.0)
	check(fleet.boats_of(yard).is_empty(), "nobody works it: no boats")
	check(Jobs.job_for(yard, yard.global_position, false, w.terrain) == Jobs.Job.BOATWRIGHT, "dropping someone on it makes a boatwright")
	check(Jobs.job_name(Jobs.Job.BOATWRIGHT) == "Boatwright", "named")
	var v := _wright(w, yard)
	var wood: int = player.stock.wood
	_work(yard, v, Balance.BOAT_WORK * 0.3)
	check(yard.hull_stage() == 1, "a hull grows on the slipway (stage %d)" % yard.hull_stage())
	check(player.stock.wood < wood and player.stock.wood > wood - Balance.BOAT_WOOD, "paid for as it goes (%d)" % player.stock.wood)
	_work(yard, v, Balance.BOAT_WORK * 0.7 + 1.0)
	check(fleet.boats_of(yard).size() == 1 and not fleet.boats_of(yard)[0] is WarCanoe, "a boat is launched")
	check(player.stock.wood == wood - Balance.BOAT_WOOD, "for its wood (%d)" % player.stock.wood)
	check(yard.hull < 2.0, "and the next hull is begun afresh (%.1f s in)" % yard.hull)
	player.stock.wood = 0
	check(not yard.labour(v, 1.0), "no wood, no work")


func test_after_its_boats_a_yard_builds_a_war_canoe() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	player.add_resource("stone", 100)
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	for k: int in Balance.SHIPYARD_BOATS:
		fleet.launch(yard)
	check(yard.next_build() == Shipyard.Build.WAR_CANOE, "two crossing boats: a war canoe next")
	var v := _wright(w, yard)
	var stone: int = player.stock.stone
	_work(yard, v, Balance.WAR_CANOE_WORK + 1.0)
	var war := fleet.war_canoes_of(yard)
	check(war.size() == 1, "a war canoe is launched")
	check(player.stock.stone == stone - Balance.WAR_CANOE_STONE, "for stone as well as wood")
	check(war.size() == 1 and war[0].seats() == Balance.WAR_CANOE_SEATS, "seating twelve")
	check(yard.next_build() == Shipyard.Build.NONE and not yard.can_be_worked(), "then the yard rests")


func test_a_war_canoe_takes_two_hits_and_is_mended() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	for k: int in Balance.SHIPYARD_BOATS:
		fleet.launch(yard)
	var war := fleet.launch(yard, true) as WarCanoe
	Boat.blast(tree, war.global_position, 3.0)
	check(war.state != Boat.State.SUNK and war.holes == 1, "one hit holes it")
	check(war.speed() < Balance.BOAT_SPEED, "and slows it")
	check(yard.can_be_worked(), "its boatwrights have mending to do")
	var v := _wright(w, yard)
	_work(yard, v, Balance.MEND_WORK + 0.5)
	check(war.holes == 0, "mended at the dock")
	Boat.blast(tree, war.global_position, 3.0)
	Boat.blast(tree, war.global_position, 3.0)
	check(war.state == Boat.State.SUNK, "two hits sink it")


func test_war_canoes_carry_the_raiders_and_boats_the_rest() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	var boat := fleet.launch(yard)
	var war := fleet.launch(yard, true)
	var soldier := _person(player, Vector3(-40, 5, 0), "Sipho")
	soldier.job = Jobs.Job.SOLDIER
	soldier.arms = Jobs.Arms.SPEAR
	var walker := _person(player, Vector3(-40, 5, 4), "Ama")
	fleet.crossing(soldier, soldier.global_position, Vector3(60, 4, 0))
	fleet.crossing(walker, walker.global_position, Vector3(60, 4, 4))
	check(fleet.next_request(war).get("who") == soldier, "the war canoe goes for the soldier")
	check(fleet.next_request(boat).get("who") == walker, "the boat for everyone else")


func test_archers_shoot_from_a_war_canoe() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	var war := fleet.launch(yard, true) as WarCanoe
	war.global_position = Vector3(18, 0, 0)
	var archer := _person(player, Vector3(-40, 5, 0), "Tunde")
	archer.job = Jobs.Job.SOLDIER
	archer.arms = Jobs.Arms.BOW
	war.passengers.append(archer)
	archer.aboard = war
	war.state = Boat.State.SAILING
	var enemy := Settlement.new()
	enemy.terrain = w.terrain
	enemy.good = true
	add(enemy)
	enemy.set_physics_process(false)
	var foe := _person(enemy, Vector3(30, 1, 0), "Grace")
	check(archer.boat_foe(war.global_position, Balance.WAR_CANOE_SHOOT_RANGE) == foe, "an enemy on the shore is in range")
	var before := tree.get_nodes_in_group("arrows").size()
	war._shoot(10.0)
	await tree.process_frame
	check(tree.get_nodes_in_group("arrows").size() > before, "an arrow flies from the water")


func test_blood_on_the_bow() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	var v := _wright(w, yard)
	_work(yard, v, Balance.BOAT_WORK * 0.4)
	var victim := _person(player, Vector3(-40, 5, 0), "Bisi")
	Jobs.assign_from_drop(victim, yard.hull_point())
	check(victim.is_alive(), "not before the hull is nearly done")
	_work(yard, v, Balance.BOAT_WORK * 0.4)
	check(yard.hull_stage() == 3, "rigged")
	Jobs.assign_from_drop(victim, yard.hull_point())
	check(not victim.is_alive(), "dropped on the hull: blood on the bow")
	_work(yard, v, Balance.BOAT_WORK * 0.3)
	var boats := fleet.boats_of(yard)
	check(boats.size() == 1 and boats[0].blessed, "the boat launched is blessed")
	if boats.size() == 1:
		var plain := fleet.launch(yard)
		check(is_equal_approx(boats[0].speed(), plain.speed() * Balance.BLOOD_BOW_SPEED), "it sails faster")
		check(boats[0].pennant_shown(), "under a red pennant")
		check(not boats[0].roll_storm(0.0), "and no storm rolls it over")
		check(plain.roll_storm(0.0) and plain.state == Boat.State.SUNK, "where a plain one goes down")


func test_boats_run_up_onto_the_sand() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	var terrain: Terrain = w.terrain
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	var boat := fleet.launch(yard)
	var v := _person(player, Vector3(-40, 5, 0), "Ngozi")
	boat.passengers.append(v)
	v.aboard = boat
	boat.global_position = Vector3(18, 0, 0)
	boat.drop = Vector3(28, 1, 0)
	boat.state = Boat.State.UNLOADING
	var deepest := 0.0
	for k: int in 80:
		fleet.step(0.1)
		if boat.state == Boat.State.RUN_UP or boat.state == Boat.State.UNLOADING:
			deepest = terrain.height_at(boat.global_position.x, boat.global_position.z)
	check(deepest > -1.0, "the boat comes in over the shallows (%.1f m)" % deepest)
	check(v.aboard == null and terrain.height_at(v.global_position.x, v.global_position.z) > 0.0, "and its passenger steps ashore")


func test_hulls_and_war_canoes_are_saved() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	var v := _wright(w, yard)
	_work(yard, v, Balance.BOAT_WORK * 0.5)
	var war := fleet.launch(yard, true) as WarCanoe
	war.blessed = true
	var entry := yard.capture()
	check(is_equal_approx(float(entry.get("hull", 0.0)), yard.hull), "the hull's progress is saved")
	check(int(entry.get("war", 0)) == 1 and int(entry.get("blessed_war", 0)) == 1, "and its war canoe, with its blessing")
	war.queue_free()
	fleet.forget(war)
	yard.hull = 0.0
	yard.apply(entry)
	check(is_equal_approx(yard.hull, float(entry.hull)), "the hull comes back on a load")
	var back := fleet.war_canoes_of(yard)
	check(back.size() == 1 and back[0].blessed, "and the war canoe, still blessed")
