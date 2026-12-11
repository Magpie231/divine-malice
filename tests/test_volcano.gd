extends TestCase
## The Volcano great miracle: a mountain rises, blows, and pours lava.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	for j: int in 65:
		for i: int in 65:
			var p := Vector2(i * 2.0 - 64.0, j * 2.0 - 64.0)
			terrain.heights[j * 65 + i] = 5.0 if absf(p.x) < 60.0 and absf(p.y) < 60.0 else -10.0
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, -40))
	var shaper := LandShaper.new()
	shaper.terrain = terrain
	add(shaper)
	shaper.set_physics_process(false)
	var caster := MiracleCaster.new()
	caster.settlement = player
	add(caster)
	return {"terrain": terrain, "player": player, "shaper": shaper, "caster": caster}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_the_volcano_costs_belief_celebrants_and_souls() -> void:
	var w := _world()
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	await tree.process_frame
	var index := MiracleDefs.BAR.find(MiracleDefs.Kind.VOLCANO)
	check(MiracleCaster.key_label(index) == "'", "on the ' key")
	check(MiracleDefs.souls(MiracleDefs.Kind.VOLCANO) == Balance.RITUAL_SIZE, "a ring of celebrants at the altar")
	check(MiracleDefs.harvest(MiracleDefs.Kind.VOLCANO) == Balance.VOLCANO_SOULS, "and banked souls")
	caster.select(index)
	player.belief = 200.0
	player.souls = Balance.VOLCANO_SOULS - 1
	check(caster.check(Vector3(-30, 5, -30)).contains("soul"), "not without the souls")
	player.souls = Balance.VOLCANO_SOULS + 4
	check(caster.check(Vector3(-30, 5, -30)) != "", "nor without celebrants at an altar")
	var altar := player.build_altar(Vector3(20, 5, 20))
	altar.set_physics_process(false)
	var ring: Array[Villager] = []
	for k: int in Balance.RITUAL_SIZE:
		var v := _person(player, Vector3(10, 5, 10 + k * 2.0), "Soul %d" % k)
		ring.append(v)
		Jobs.give_order(v, altar, altar.global_position)
	var t := 0.0
	while t < 12.0:
		for v in ring:
			v.tick(0.1)
		altar._physics_process(0.1)
		t += 0.1
	check(altar.celebrants().size() == Balance.RITUAL_SIZE, "the ring is kneeling")
	player.belief = 200.0
	var volcano = caster.cast(Vector3(-30, 5, -30))
	check(volcano is Volcano, "with all three, the mountain comes")
	check_near(player.belief, 200.0 - Balance.VOLCANO_COST, 0.01, "it costs belief")
	check(player.souls == 4, "and souls (%d left)" % player.souls)
	var dead := 0
	for v in ring:
		if not v.is_alive():
			dead += 1
	check(dead == Balance.RITUAL_SIZE, "and the ring")
	if volcano is Volcano:
		volcano.queue_free()


func test_a_mountain_rises_and_blows() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var shaper: LandShaper = w.shaper
	await tree.process_frame
	var centre := Vector3(0, 5, 0)
	var volcano := Volcano.create(centre, terrain, 7)
	add(volcano)
	volcano.set_physics_process(false)
	var bombs := 0
	var t := 0.0
	while t < Balance.VOLCANO_RISE_TIME + 4.0:
		volcano.step(0.1)
		shaper.step(0.1)
		t += 0.1
	var rim := terrain.height_at(Balance.VOLCANO_CRATER_RADIUS * 0.7, 0.0)
	var foot := terrain.height_at(Balance.VOLCANO_RADIUS + 2.0, 0.0)
	check(rim > 5.0 + Balance.VOLCANO_HEIGHT * 0.6, "a mountain has risen (rim at %.1f)" % rim)
	check_near(foot, 5.0, 0.01, "only where the god pointed")
	check(terrain.height_at(0.0, 0.0) < rim - 1.0, "with a crater in its top")
	check(volcano.is_erupting(), "and it is erupting")
	check(terrain.basalt_at(0.0, 0.0) > 0.5, "black rock round the vent")
	check(volcano.flows.size() >= 1, "lava pours over the rim")
	bombs = volcano._bombs.size()
	check(bombs > 0, "and bombs are in the air")
	volcano.queue_free()
	for flow in volcano.flows:
		flow.queue_free()


func test_lava_runs_downhill_and_kills_what_it_reaches() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	# A slope falling away to the east (+x), into the sea.
	for j: int in 65:
		for i: int in 65:
			var x := i * 2.0 - 64.0
			terrain.heights[j * 65 + i] = clampf(20.0 - (x + 40.0) * 0.25, -10.0, 30.0)
	terrain.build()
	await tree.process_frame
	var victim := _person(player, Vector3(-20, terrain.height_at(-20, 0), 0), "Kofi")
	var bystander := _person(player, Vector3(-20, terrain.height_at(-20, 20), 20), "Ama")
	var start := Vector3(-40, terrain.height_at(-40, 0), 0)
	var flow := LavaFlow.create(start, Vector3(0, 0, 1), terrain, 3)
	add(flow)
	flow.set_physics_process(false)
	var t := 0.0
	while t < 30.0 and not flow.stopped:
		flow.step(0.1)
		t += 0.1
	var head := flow.head()
	check(head.x > start.x + 15.0, "it turns and runs downhill (head at x %.1f)" % head.x)
	var climbs := 0
	for k: int in range(1, flow.points.size()):
		if flow.points[k].y > flow.points[k - 1].y + 0.3:
			climbs += 1
	check(climbs == 0, "it never climbs")
	check(not victim.is_alive(), "Kofi stood in its way")
	check(bystander.is_alive(), "Ama didn't")
	check(terrain.basalt_at(-30.0, flow.points[flow.points.size() / 3].z) > 0.0 or terrain.basalt_at(flow.points[4].x, flow.points[4].z) > 0.5, "it leaves black rock behind it")
	check(flow.is_hot(), "still hot just after")
	# It cools and goes, but the rock stays.
	var p := flow.points[4]
	while is_instance_valid(flow) and not flow.is_queued_for_deletion() and t < 400.0:
		flow.step(1.0)
		t += 1.0
	check(not is_instance_valid(flow) or flow.is_queued_for_deletion(), "it cools and goes")
	check(terrain.basalt_at(p.x, p.z) > 0.5, "the basalt stays")


func test_basalt_is_saved_with_the_land() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	await tree.process_frame
	terrain.add_basalt(Vector3(10, 5, 10), 4.0)
	check(terrain.basalt_at(10, 10) > 0.9, "laid")
	var data: Dictionary = {"seed": terrain.map_seed, "heights": terrain.heights, "wear": terrain.wear, "paths": terrain.paths, "corruption": terrain.corruption, "basalt": terrain.basalt}
	Terrain.pending_load = data
	var again := Terrain.new()
	again.cells = 64
	again.cell_size = 2.0
	add(again)
	check(again.basalt_at(10, 10) > 0.9, "and back after loading")
