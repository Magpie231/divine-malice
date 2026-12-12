extends TestCase
## Roadmap 55: islands, the shipyard, and boats that carry walkers over the
## sea and plant a landing camp on the far shore.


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


func test_the_sea_divides_the_land() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	await tree.process_frame
	check(terrain.landmass_count() == 2, "two pieces of land (%d)" % terrain.landmass_count())
	var home := terrain.landmass_at(-60, 0)
	var far := terrain.landmass_at(60, 0)
	check(home >= 0 and far >= 0 and home != far, "the home island and the far one are told apart")
	check(terrain.landmass_at(5, 0) == -1, "the sea is no land")
	var route := terrain.sea_grid().find_path(Vector3(-12, 0, 0), Vector3(22, 0, 30))
	check(not route.is_empty(), "boats can chart a way across the channel")
	check(terrain.shore_of(far, Vector3(-20, 0, 0)).x > 20.0, "and find the far shore")
	# The big map grows islets offshore, clear of the home island.
	var big := Terrain.new()
	big.cells = 384
	big.cell_size = 2.0
	big.map_seed = 5
	var islets := big.islet_layout()
	check(islets.size() >= 3 and islets.size() <= 4, "three or four islets (%d)" % islets.size())
	for islet: Vector3 in islets:
		check(Vector2(islet.x, islet.y).length() - islet.z > Terrain.HOME_RADIUS * 1.1, "each well offshore")
		check(Vector2(islet.x, islet.y).length() + islet.z < 384.0, "and inside the map")
	big.free()


func test_a_shipyard_stands_on_the_shore_and_builds_boats() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.SHIPYARD), "the shipyard is in the build menu")
	check(BuildPlacer.menu_key(BuildingDefs.MENU.find(BuildingDefs.Kind.SHIPYARD)) == "Y", "on the Y key")
	check(InputMap.has_action("build_choice_%d" % BuildingDefs.MENU.size()), "with an action to match")
	check(not BuildingDefs.MENU.has(BuildingDefs.Kind.LANDING), "landing camps aren't built from the menu")
	check(player.can_place(BuildingDefs.Kind.SHIPYARD, Vector3(-60, 5, 25)) != "", "not inland")
	check(player.can_place(BuildingDefs.Kind.SHIPYARD, Vector3(-24, 1, 0), 1) == "", "but on the beach")
	var yard := _yard(player)
	await tree.process_frame
	check(Settlement.building_word(yard) == "shipyard" and SaveGame._type_of(yard) == "shipyard", "named for the feed and the save")
	check(yard.dock_point() != Vector3.INF and yard.dock_point().x > -15.0, "its dock is on open water")
	var wood: int = player.stock.get("wood", 0)
	var wright := _person(player, Vector3(-26, 1, 2), "Kofi")
	wright.job = Jobs.Job.BOATWRIGHT
	var t := 0.0
	while t < Balance.BOAT_WORK * Balance.SHIPYARD_BOATS + 2.0:
		yard.labour(wright, 0.5)
		t += 0.5
	check(fleet.boats_of(yard).size() == Balance.SHIPYARD_BOATS, "its boatwright builds boats up to its limit (%d)" % fleet.boats_of(yard).size())
	check(player.stock.get("wood", 0) <= wood - Balance.BOAT_WOOD * Balance.SHIPYARD_BOATS, "from the village's wood")
	check(fleet.war_canoes_of(yard).is_empty(), "then starts a war canoe, which wants stone")
	check(fleet.boats_of(yard).size() == Balance.SHIPYARD_BOATS, "and no more crossing boats")


func test_a_boat_carries_walkers_over_and_they_make_camp() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	var terrain: Terrain = w.terrain
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	var boat := fleet.launch(yard)
	var people: Array[Villager] = []
	for k: int in 3:
		var v := _person(player, Vector3(-40, 5, -4 + k * 4), "Walker%d" % k)
		v._dest = Vector3(60, 4, 10 + k)
		v.state = Villager.State.MOVING
		people.append(v)
	check(not player.in_influence(Vector3(60, 4, 10)), "the far island starts beyond the god's reach")
	var boarded := false
	var landed := false
	var t := 0.0
	while t < 160.0 and not landed:
		for v in people:
			v.tick(0.1)
		fleet.step(0.1)
		boarded = boarded or people[0].aboard == boat
		landed = true
		for v in people:
			landed = landed and v.aboard == null and terrain.landmass_at(v.global_position.x, v.global_position.z) == terrain.landmass_at(60, 0)
		t += 0.1
	check(boarded, "they board the boat")
	check(landed, "and all come ashore on the far island (after %.0f s)" % t)
	var camps := tree.get_nodes_in_group("landing_camps")
	check(camps.size() == 1, "a landing camp is planted where they came ashore (%d)" % camps.size())
	if camps.size() == 1:
		var camp := camps[0] as LandingCamp
		check(camp.get_parent() == player and camp.global_position.x > 25.0, "the village's own, on the far shore")
		check(player.in_influence(camp.global_position + Vector3(Balance.LANDING_RADIUS * 0.8, 0, 0)), "and the god's reach goes with it")
		check(player.can_place(BuildingDefs.Kind.HOUSE, camp.global_position + Vector3(14, 0, 0)) == "", "so the god can build there")
	var closest := INF
	var went_home := false
	for k: int in 300:
		for v in people:
			v.tick(0.1)
		fleet.step(0.1)
		closest = minf(closest, people[0].global_position.distance_to(Vector3(60, 4, 10)))
		went_home = went_home or boat.state in [Boat.State.RETURNING, Boat.State.MOORED]
	check(closest < 3.0, "and they walk on to where they were going (%.1f m)" % closest)
	check(went_home, "the boat goes home")


func test_no_boats_no_crossing() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var v := _person(player, Vector3(-40, 5, 0), "Ade")
	check(fleet.crossing(v, v.global_position, Vector3(60, 4, 0)) == Vector3.INF, "with no boats there's nowhere to wait")
	check(fleet.requests.is_empty(), "and nothing is asked for")
	var yard := _yard(player)
	await tree.process_frame
	fleet.launch(yard)
	var pickup := fleet.crossing(v, v.global_position, Vector3(60, 4, 0))
	check(pickup != Vector3.INF and pickup.x > -32.0 and pickup.x < -15.0, "with a boat they wait on the home shore")
	check(fleet.crossing(v, v.global_position, Vector3(-70, 5, 0)) == Vector3.INF, "and a walk on dry land needs no boat")
	check(fleet.requests.is_empty(), "which takes back the crossing")


func test_a_sunk_boat_drowns_its_passengers() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	var terrain: Terrain = w.terrain
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	var boat := fleet.launch(yard)
	boat.global_position = Vector3(5, 0, 0)
	var v := _person(player, Vector3(-40, 5, 0), "Femi")
	boat.passengers.append(v)
	v.aboard = boat
	boat.state = Boat.State.SAILING
	v.tick(0.1)
	check(v.global_position.distance_to(boat.global_position) < 4.0, "a passenger rides in the boat")
	Boat.blast(tree, Vector3(6, 0, 1), 3.0)
	check(boat.state == Boat.State.SUNK, "a blast sinks the boat")
	check(not v.is_alive() and v.cause_of_death == "drowned", "and its passenger drowns")
	check(terrain.height_at(v.global_position.x, v.global_position.z) > 0.0, "washing up on the shore")
	for k: int in 40:
		fleet.step(0.1)
	await tree.process_frame
	check(fleet.boats_of(yard).is_empty(), "the wreck is gone")


func test_a_fireball_sinks_a_boat_before_it_burns_the_crew() -> void:
	var w := _world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := _yard(player)
	await tree.process_frame
	var boat := fleet.launch(yard)
	boat.global_position = Vector3(5, 0, 0)
	var v := _person(player, Vector3(-40, 5, 0), "Kofi")
	boat.passengers.append(v)
	v.aboard = boat
	boat.state = Boat.State.SAILING
	v.tick(0.1)
	MiracleEffects.fireball_blast(w.terrain.get_parent(), boat.global_position + Vector3(0, 0.3, 0))
	check(boat.state == Boat.State.SUNK, "the fireball sinks the boat")
	check(not v.is_alive() and v.cause_of_death == "drowned", "and its crew goes down with it, not burned on deck (%s)" % v.cause_of_death)
