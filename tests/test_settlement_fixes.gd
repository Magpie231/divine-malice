extends TestCase
## Regression tests for fixes to buildings, villages and the good gods: the
## prison burns, mending fades char and keeps the corruption stain, a
## converted shrine keeps its fallen roof, an absorbed village's boats work
## for their new owner, spies keep their faith, a broken village's hope
## stays broken until it rallies, and the shore gives up on a boat that is
## gone.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(40, 5, 0))
	_person(rival, Vector3(44, 5, -6), "Keeper")  # An empty village would be taken over.
	var god := GoodGod.new()
	god.settlement = rival
	god.set_physics_process(false)
	add(god)
	return {"terrain": terrain, "player": player, "rival": rival, "fire": fire, "god": god}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, 0)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _gone(node: Node) -> bool:
	return not is_instance_valid(node) or node.is_queued_for_deletion()


func test_the_prison_burns_and_lets_its_prisoners_out() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var fire: FireSystem = w.fire
	var jail := player.build_now(BuildingDefs.Kind.PRISON, Vector3(-10, 5, -20)) as Prison
	jail.set_physics_process(false)
	await tree.process_frame
	var captive := _person(rival, jail.drop_point(), "Captive")
	check(jail.accept(captive), "a captive is locked up")
	check(jail.flammability() > 0.0 and jail.burn_duration() > 0.0 and jail.fire_extent().x > 0.0, "the stockade can burn")
	check(fire.ignite(jail), "a torch sets it alight")
	for k: int in roundi(jail.burn_duration()) + 5:
		fire.step(1.0)
		if _gone(jail):
			break
	check(_gone(jail), "it burns down")
	check(captive.state != Villager.State.IMPRISONED, "and its prisoner walks out")


func test_mending_fades_the_char_of_a_building_hit_before_it_burned() -> void:
	var w := _world()
	var player: Settlement = w.player
	var house := player.build_house(Vector3(0, 5, 20))
	await tree.process_frame
	var structure := Structure.of(house)
	structure.hit(Vector3(-4, 7, 20), Vector3(25, 0, 0), 300.0)
	check(structure.integrity < 0.8, "the house is badly hit (%.2f)" % structure.integrity)
	structure.set_burn(0.2, false)
	var charred := structure.charred
	check(charred > 0.3, "then scorched (%.2f)" % charred)
	structure.repair(0.05)
	check(structure.charred > 0.0 and structure.charred < charred, "a little mending fades the char a little (%.2f of %.2f)" % [structure.charred, charred])


func test_a_full_repair_leaves_the_corruption_stain() -> void:
	var w := _world()
	var player: Settlement = w.player
	var house := player.build_house(Vector3(0, 5, 20))
	await tree.process_frame
	var structure := Structure.of(house)
	structure.set_corruption(0.6)
	structure.hit(Vector3(-4, 7, 20), Vector3(25, 0, 0), 300.0)
	structure.repair(1.0)
	check(structure.integrity >= 1.0 and structure.holes.is_empty(), "the house is mended whole")
	check(not structure._shader_materials.is_empty(), "but the stain stays on its walls")
	var shown := 0.0
	if not structure._shader_materials.is_empty():
		shown = structure._shader_materials[0].get_shader_parameter("corruption")
	check_near(shown, 0.6, 0.01, "as rotten as the ground")


func test_a_converted_shrine_keeps_its_fallen_roof() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var shrine := rival.build_temple(Vector3(30, 5, 30))
	await tree.process_frame
	var structure := Structure.of(shrine)
	structure.drop_roof(false)
	check(not structure.has_roof(), "the shrine's roof has fallen in")
	player.absorb(rival)
	await tree.process_frame
	check(not shrine.good, "the shrine is the god's temple now")
	check(structure.wall_color == Structure.WALL, "with the temple's own walls")
	var visible := false
	for part in structure.roof_parts():
		visible = visible or part.is_visible_in_tree()
	check(not structure.has_roof() and not visible, "and no roof appears on it")


func test_the_monument_is_hurt_where_its_stone_stands() -> void:
	var w := _world()
	var player: Settlement = w.player
	var monument := player.build_now(BuildingDefs.Kind.MONUMENT, Vector3(0, 5, -30)) as Monument
	monument.set_physics_process(false)
	await tree.process_frame
	var structure := Structure.of(monument)
	monument.restore(3, 0.0, 0, 0)
	check_near(structure._box.size.y, float(Monument.TOPS[3]), 0.01, "the damage box rises with the stone")
	structure.hit(monument.global_position + Vector3(-8, 10, 0), Vector3(30, 0, 0), 2000.0)
	check(not structure._shader_materials.is_empty(), "a blow shows")
	monument.restore(4, 0.0, 0, 0)
	await tree.process_frame
	var shaded := false
	for mi in structure._meshes():
		shaded = shaded or mi.material_override is ShaderMaterial or (mi.mesh and mi.mesh.get_surface_count() > 0 and mi.get_surface_override_material(0) is ShaderMaterial)
	check(shaded, "and still shows on the next stage")


func test_loading_a_roofless_house_says_nothing() -> void:
	var w := _world()
	var player: Settlement = w.player
	var house := player.build_house(Vector3(0, 5, 20))
	var other := player.build_house(Vector3(20, 5, 20))
	await tree.process_frame
	Structure.of(house).drop_roof(false)
	var data := Structure.of(house).capture()
	var said: Array[String] = []
	var listen := func(text: String) -> void: said.append(text)
	Events.message.connect(listen)
	Structure.of(other).restore(data)
	await tree.process_frame
	Events.message.disconnect(listen)
	check(not Structure.of(other).has_roof(), "the roof is gone on loading")
	check(said.is_empty(), "without a word in the feed (%s)" % ", ".join(said))


func test_a_rival_site_tells_its_news_as_its_own() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var site := rival.place_site(BuildingDefs.Kind.HOUSE, Vector3(30, 5, -20))
	await tree.process_frame
	check(site != null, "the rival plans a house")
	if site == null:
		return
	var said: Array[String] = []
	var listen := func(text: String) -> void: said.append(text)
	Events.message.connect(listen)
	site.burn_out()
	Events.message.disconnect(listen)
	check(said.size() == 1 and said[0].begins_with("In Olumbeni:"), "a burned rival site is the rival's news (%s)" % ", ".join(said))


func test_the_fishing_hut_costs_no_stone() -> void:
	check(not BuildPlacer.cost_text(BuildingDefs.Kind.FISHING_HUT).contains("stone"), "no \"0 stone\" (%s)" % BuildPlacer.cost_text(BuildingDefs.Kind.FISHING_HUT))
	check(BuildPlacer.cost_text(BuildingDefs.Kind.GRANARY) == BuildingDefs.cost_text(BuildingDefs.Kind.GRANARY), "other costs read as before")


func test_mending_takes_wood_only_in_whole_bundles() -> void:
	var w := _world()
	var player: Settlement = w.player
	player.stock["wood"] = Balance.REPAIR_WOOD - 1
	check(not player.take_all("wood", Balance.REPAIR_WOOD), "short of a bundle, nothing is taken")
	check(player.stock["wood"] == Balance.REPAIR_WOOD - 1, "and the store keeps its splinters")
	player.stock["wood"] = Balance.REPAIR_WOOD
	check(player.take_all("wood", Balance.REPAIR_WOOD) and player.stock["wood"] == 0, "a whole bundle is")


func test_a_spy_keeps_their_faith_among_the_good() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var spy := _person(rival, Vector3(42, 5, 8), "Kofi")
	spy.spy_for = player
	spy.devotion = 0.8
	spy.zealot = true
	spy.awe = 0.5
	var local := _person(rival, Vector3(44, 5, 8), "Ama")
	local.devotion = 0.3
	rival.simulate_life(0.1)
	check(spy.devotion >= 0.8 and spy.zealot, "a spy's devotion and zeal survive a day among the good")
	check(local.devotion == 0.0, "the good village's own have none")


func test_broken_hope_holds_until_it_rallies() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	await tree.process_frame
	for k: int in 3:
		_person(rival, Vector3(40, 5, 8 + k * 2), "Good %d" % k)
	var people := rival.villagers
	for v in people:
		v.hope = Balance.HOPE_HOLDS - 0.1
	rival._watch_hope()
	check(rival.hope_broken(), "hope under the line breaks")
	for v in people:
		v.hope = Balance.HOPE_HOLDS + Balance.HOPE_RALLY * 0.5
	rival._watch_hope()
	check(rival.hope_broken(), "a little back isn't enough to mend it")
	for v in people:
		v.hope = Balance.HOPE_HOLDS + Balance.HOPE_RALLY + 0.05
	rival._watch_hope()
	check(not rival.hope_broken(), "hope that rallies holds again")


func test_missionaries_cannot_turn_the_devout_the_confined_or_the_champion() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	var preacher := _person(rival, Vector3(-40, 5, 10), "Preacher")
	god.missionary = preacher
	var devout := _person(player, Vector3(-38, 5, 10), "Devout")
	devout.devotion = 0.9
	var champion := _person(player, Vector3(-42, 5, 10), "Champion")
	champion.champion = true
	var celebrant := _person(player, Vector3(-40, 5, 12), "Celebrant")
	celebrant.state = Villager.State.CEREMONY
	var plain := _person(player, Vector3(-40, 5, 8), "Plain")
	for v: Villager in [devout, champion, celebrant, plain]:
		v.despair = 1.0
	god.preach(100.0)
	check(devout.settlement == player, "the devout stay")
	check(champion.settlement == player, "so does the champion")
	check(celebrant.settlement == player, "and a celebrant at a ceremony")
	check(plain.settlement == rival, "the plain miserable go")


func test_defectors_drop_trades_the_good_have_no_building_for() -> void:
	var w := _world()
	var player: Settlement = w.player
	var god: GoodGod = w.god
	await tree.process_frame
	for job: Jobs.Job in [Jobs.Job.MASON, Jobs.Job.JAILER, Jobs.Job.MORTICIAN]:
		var v := _person(player, Vector3(-38, 5, 10), "Worker")
		v.job = job
		god.defect(v, false)
		check(v.job == Jobs.Job.FARMER, "a %s becomes a farmer" % Jobs.NAMES.get(job, str(job)))


func test_the_good_god_never_anoints_a_spy() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var spy := _person(rival, Vector3(42, 5, 8), "Spy")
	spy.spy_for = player
	spy.hope = 1.0
	var local := _person(rival, Vector3(44, 5, 8), "Local")
	local.hope = 0.5
	check(Prophet.candidate(rival) == local, "the good god raises one of its own")


func test_guard_posts_never_stand_on_each_other() -> void:
	var w := _world()
	var god: GoodGod = w.god
	await tree.process_frame
	for k: int in 12:
		for j: int in k:
			check(god.guard_post(k).distance_to(god.guard_post(j)) > 2.0, "post %d is clear of post %d" % [k, j])


func test_the_boat_sail_material_is_its_own() -> void:
	var shared := VillageStyle.material(Color(0.62, 0.47, 0.30))
	var before := shared.cull_mode
	var boat := Boat.make_visual(false)
	check(shared.cull_mode == before, "making a boat leaves the village's shared material alone")
	boat.free()


# --- Boats --------------------------------------------------------------

## Two islands across a channel, as in test_boats: home to x = -15 (beach
## from -32), the far one from x = 25.
func _sea_world() -> Dictionary:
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
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(60, 4, 0))
	_person(rival, Vector3(64, 4, -6), "Keeper")
	return {"terrain": terrain, "player": player, "rival": rival, "fleet": fleet}


func test_an_absorbed_village_boats_sail_for_the_new_owner() -> void:
	var w := _sea_world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := rival.build_now(BuildingDefs.Kind.SHIPYARD, Vector3(30, 1, 0), 3) as Shipyard
	yard.set_physics_process(false)
	var camp := rival.build_now(BuildingDefs.Kind.LANDING, Vector3(30, 1, 20)) as LandingCamp
	await tree.process_frame
	var boat := fleet.launch(yard)
	check(boat.village == rival, "the rival's yard launches the rival's boat")
	player.absorb(rival)
	await tree.process_frame
	check(yard.village() == player, "the yard works for its new owner")
	check(boat.village == player and fleet.boats_of_village(player).has(boat), "and so does the boat")
	check(fleet.launch(yard).village == player, "its next boat is the new owner's")
	var pennant := camp.find_child("Pennant", true, false) as MeshInstance3D
	check(pennant != null, "the landing camp has a pennant")
	if pennant:
		var flag := pennant.material_override as StandardMaterial3D
		check(flag != null and flag.albedo_color.is_equal_approx(Color(0.95, 0.2, 0.3)), "flying the god's red")


func test_the_shore_gives_up_when_the_last_boat_is_gone() -> void:
	var w := _sea_world()
	var player: Settlement = w.player
	var fleet: Fleet = w.fleet
	await tree.process_frame
	var yard := player.build_now(BuildingDefs.Kind.SHIPYARD, Vector3(-24, 1, 0), 1) as Shipyard
	yard.set_physics_process(false)
	await tree.process_frame
	var boat := fleet.launch(yard)
	var v := _person(player, Vector3(-40, 5, 0), "Ade")
	v._dest = Vector3(60, 4, 0)
	v.state = Villager.State.MOVING
	for k: int in 5:
		v.tick(0.1)
	check(not fleet.request_of(v).is_empty(), "they ask for a crossing")
	boat.state = Boat.State.SUNK
	fleet.step(0.1)
	check(fleet.request_of(v).is_empty(), "with the last boat gone the crossing is dropped")
	check(not v.waiting_for_boat(), "and nobody waits on the shore for it")
	check(fleet.crossing(v, v.global_position, Vector3(60, 4, 0)) == Vector3.INF, "nor asks again")


# --- Ceremonies ---------------------------------------------------------

func test_a_celebrant_snatched_from_the_blood_night_is_spared() -> void:
	var w := _world()
	var player: Settlement = w.player
	var altar := player.build_altar(Vector3(-10, 5, 30))
	altar.set_physics_process(false)
	player.build_temple(Vector3(-30, 5, 40))
	await tree.process_frame
	player.belief = 100.0
	var ring: Array[Villager] = []
	for k: int in Balance.RITUAL_SIZE:
		var v := _person(player, Vector3(-20, 5, 22 + k * 2.0), "Ring %d" % k)
		ring.append(v)
		Jobs.give_order(v, altar, altar.global_position)
	_run_rite(ring, altar, 12.0, null)
	var rite := Ceremony.hold(Ceremony.Kind.BLOOD_NIGHT, player)
	check(rite != null, "the Blood Night begins")
	if rite == null:
		return
	rite.set_physics_process(false)
	var t := 0.0
	while rite.phase != Ceremony.Phase.CLIMAX and t < Balance.CEREMONY_GATHER_TIME + Balance.BLOOD_RITE_TIME + 5.0:
		_run_rite(ring, altar, 0.1, rite)
		t += 0.1
	check(rite.phase == Ceremony.Phase.CLIMAX, "the ring kneels to die")
	var snatched := ring[ring.size() - 1]
	snatched.grab()
	_run_rite(ring, altar, Balance.BLOOD_KILL_EVERY * Balance.RITUAL_SIZE + 3.0, rite)
	check(snatched.is_alive(), "the one in the hand lives")
	check(not ring[0].is_alive(), "the rest die")


func _run_rite(people: Array[Villager], altar: Altar, seconds: float, rite: Ceremony) -> void:
	var t := 0.0
	while t < seconds:
		for v in people:
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(0.1)
		if is_instance_valid(altar):
			altar._physics_process(0.1)
		if rite and is_instance_valid(rite) and not rite.is_queued_for_deletion():
			rite.step(0.1)
		t += 0.1
