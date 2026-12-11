extends TestCase
## The Earthquake great miracle: the god drags a fault across the land and
## it splits open.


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


func _run(quake: Earthquake, shaper: LandShaper, seconds: float) -> void:
	var t := 0.0
	while t < seconds and is_instance_valid(quake) and not quake.is_queued_for_deletion():
		quake.step(0.1)
		shaper.step(0.1)
		t += 0.1


func test_the_quake_is_dragged_and_paid_in_belief_and_souls() -> void:
	var w := _world()
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	await tree.process_frame
	var index := MiracleDefs.BAR.find(MiracleDefs.Kind.EARTHQUAKE)
	check(MiracleDefs.cast_style(MiracleDefs.Kind.EARTHQUAKE) == MiracleDefs.Cast.DRAG, "the fault is dragged across the land")
	check(MiracleCaster.key_label(index) == ";", "on the ; key")
	caster.select(index)
	player.belief = 100.0
	player.souls = Balance.QUAKE_SOULS - 1
	check(caster.cast_quake(Vector3(-30, 5, -30), Vector3(0, 5, -30)) == null, "not without the souls")
	player.souls = Balance.QUAKE_SOULS + 3
	check(caster.cast_quake(Vector3(-30, 5, -30), Vector3(-29, 5, -30)) == null, "a drag too short says where it should split")
	var shakes := []
	var on_shake := func(point: Vector3, strength: float, seconds: float) -> void: shakes.append([point, strength, seconds])
	Events.shake.connect(on_shake)
	var quake := caster.cast_quake(Vector3(-30, 5, -30), Vector3(200, 5, -30))
	Events.shake.disconnect(on_shake)
	check(quake != null, "a long enough drag splits it")
	check_near(player.belief, 100.0 - Balance.QUAKE_COST, 0.01, "it costs belief")
	check(player.souls == 3, "and souls (%d left)" % player.souls)
	check_near(quake.fault_length(), Balance.QUAKE_MAX_LENGTH, 0.01, "a fault no longer than the longest")
	check(not shakes.is_empty() and shakes[0][1] >= 1.0, "the ground shakes for all to see")
	quake.queue_free()


func test_the_land_splits_along_the_fault() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	var shaper: LandShaper = w.shaper
	var on_line := _person(player, Vector3(0, 5, 0.3), "Unlucky")
	var near := _person(player, Vector3(10, 5, 8), "Shaken")
	var far := _person(player, Vector3(10, 5, 50), "Spared")
	var split := player.build_house(Vector3(14, 5, 2))
	var cracked := player.build_house(Vector3(0, 5, 16))
	var untouched := player.build_house(Vector3(-20, 5, 48))
	await tree.process_frame
	var quake := Earthquake.create(Vector3(-20, 5, 0), Vector3(30, 5, 0), terrain, 7)
	add(quake)
	await tree.process_frame
	var fissure := quake.fissure
	check(fissure != null and is_instance_valid(fissure) and fissure.is_inside_tree(), "a fissure is laid along the fault")
	quake.step(0.1)
	check(fissure.opened > 0.0 and fissure.opened < fissure.length(), "and starts to tear open from where the drag began")
	_run(quake, shaper, 60.0)
	check(not is_instance_valid(quake) or quake.is_queued_for_deletion(), "the quake and its aftershocks pass")
	check_near(fissure.opened, fissure.length(), 0.01, "the fissure runs the whole fault")
	check(fissure.mesh != null, "and is drawn")
	check(not on_line.is_alive() and on_line.cause_of_death == "swallowed", "whoever stood on the line fell in")
	check(near.is_alive() and near.fear > 0.3, "those near it live, terrified (%.2f)" % near.fear)
	check(far.fear < near.fear * 0.5, "those far off are only frightened by the sight of it (%.2f)" % far.fear)
	check(not is_instance_valid(split) or Structure.of(split) == null or Structure.of(split).integrity <= 0.0, "a house on the fault comes down")
	var crack := Structure.of(cracked)
	check(crack != null and crack.integrity < 1.0 and crack.integrity > 0.0, "a house nearby is cracked but standing (%.2f)" % (crack.integrity if crack else -1.0))
	check_near(Structure.of(untouched).integrity, 1.0, 0.001, "a house far away is untouched")
	check(terrain.height_at(0, 0) < 5.0 - Balance.QUAKE_TRENCH_DEPTH * 0.6, "the land sinks along the fault (%.2f)" % terrain.height_at(0, 0))
	check(terrain.height_at(0, Balance.QUAKE_UPLIFT_OFFSET) > 5.2 or terrain.height_at(0, -Balance.QUAKE_UPLIFT_OFFSET) > 5.2, "and heaves up on one side")


func test_a_tree_shaken_loose_falls_and_the_fissure_is_saved() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var quake := Earthquake.create(Vector3(-20, 5, 0), Vector3(20, 5, 0), terrain, 3)
	add(quake)
	await tree.process_frame
	quake.set_physics_process(false)
	var tree_prop := TreeProp.new()
	tree_prop.position = Vector3(4, 5, 3)
	add(tree_prop)
	await tree.physics_frame
	check(tree_prop.rooted, "a rooted tree")
	quake.topple(tree_prop)
	check(not tree_prop.rooted and not tree_prop.freeze, "shaken out of the ground, it falls")
	quake.fissure.open_to(15.0)
	quake.fissure.age = 30.0
	var data := quake.fissure.capture()
	var again := Fissure.restore(data, terrain)
	add(again)
	check_near(again.opened, 15.0, 0.001, "a saved fissure comes back as open as it was")
	check_near(again.length(), quake.fissure.length(), 0.001, "and as long")
	again.age = Balance.QUAKE_FISSURE_LIFETIME - 0.05
	again._physics_process(0.1)
	check(again.is_queued_for_deletion(), "in the end it closes up")
	quake.queue_free()
