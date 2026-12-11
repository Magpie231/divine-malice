extends TestCase
## Corruption: the god's mark on the land, and what it does to everything
## standing on it.


## Flat ground at 5 m, 120 m across, with the player's store at the centre.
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
	player.build_storehouse(Vector3(-30, 5, 0))
	var corruption := Corruption.new()
	corruption.terrain = terrain
	add(corruption)
	corruption.set_physics_process(false)
	return {"terrain": terrain, "player": player, "corruption": corruption}


func _person(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.NONE) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_a_sacrifice_blots_the_ground_and_widens_the_seep() -> void:
	var w := _world()
	var player: Settlement = w.player
	var corruption: Corruption = w.corruption
	var altar := player.build_altar(Vector3(-20, 5, 10))
	var victim := _person(player, Vector3(-20, 5, 10), "Victim")
	await tree.process_frame
	var before := corruption.temple_radius()
	check_near(corruption.at(altar.global_position), 0.0, 0.001, "clean ground to start with")
	altar.receive(victim, player, false)
	check(corruption.at(altar.global_position) >= Balance.CORRUPT_PER_SACRIFICE * 0.9, "a sacrifice blots the ground at the altar")
	check(corruption.at(altar.global_position + Vector3(Balance.CORRUPT_ALTAR_RADIUS + 2.0, 0, 0)) == 0.0, "only around it")
	check(corruption.temple_radius() > before, "and the temple's seep reaches further")


func test_the_temple_seeps_and_it_creeps_only_inside_influence() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	var corruption: Corruption = w.corruption
	var temple := player.build_temple(Vector3(-30, 5, 20))
	await tree.process_frame
	for _k: int in 150:
		corruption.tick(Balance.CORRUPT_TICK)
	var at_temple := corruption.at(temple.global_position)
	check(at_temple > 0.9, "the temple's ground is soaked through (%.2f)" % at_temple)
	var edge := corruption.at(temple.global_position + Vector3(corruption.temple_radius() + 0.5, 0, 0))
	check(edge > 0.0, "and it has crept a little past the seep (%.2f)" % edge)
	check(corruption.at(temple.global_position + Vector3(0, 0, 40)) == 0.0, "but not far")
	# Outside the influence it fades.
	var far := Vector3(55, 5, -55)
	check(not player.in_influence(far), "a spot beyond the god's influence")
	corruption.blot(far, 4.0, 0.5)
	var start := corruption.at(far)
	for _k: int in 20:
		corruption.tick(Balance.CORRUPT_TICK)
	check(corruption.at(far) < start, "corruption outside the influence fades (%.2f to %.2f)" % [start, corruption.at(far)])
	check(terrain.corrupted_vertex_count() > 0, "the terrain keeps count")


func test_corruption_withers_trees_and_blights_fields() -> void:
	var w := _world()
	var player: Settlement = w.player
	var corruption: Corruption = w.corruption
	var field := player.build_field(Vector3(-30, 5, 25))
	var tree_prop := TreeProp.new()
	tree_prop.position = Vector3(-10, 5, -20)
	add(tree_prop)
	var healthy := TreeProp.new()
	healthy.position = Vector3(10, 5, 30)
	add(healthy)
	await tree.process_frame
	var clean_yield := field.yield_factor()
	corruption.blot(field.global_position, 10.0, 1.0)
	corruption.blot(tree_prop.global_position, 5.0, 1.0)
	corruption.tick(0.0)
	check(tree_prop.charred and tree_prop.withered, "a tree on corrupted ground withers")
	check(not healthy.charred, "one on clean ground doesn't")
	check(field.yield_factor() < clean_yield * 0.5, "a field on it gives a poor harvest (%.2f, clean %.2f)" % [field.yield_factor(), clean_yield])
	var woodland := Woodland.new()
	woodland.terrain = w.terrain
	add(woodland)
	var bare := Vector3(20, 5, -40)
	check(woodland.can_grow_at(bare), "a sapling could come up on clean open ground")
	corruption.blot(bare, 5.0, 1.0)
	check(not woodland.can_grow_at(bare), "but nothing green comes up on corrupted ground")


func test_corrupted_ground_unsettles_and_moves_prayer() -> void:
	var w := _world()
	var player: Settlement = w.player
	var corruption: Corruption = w.corruption
	var on := _person(player, Vector3(-30, 5, 10), "On", Jobs.Job.WORSHIPPER)
	var off := _person(player, Vector3(30, 5, -30), "Off", Jobs.Job.WORSHIPPER)
	await tree.process_frame
	on.fear = 0.0
	off.fear = 0.0
	corruption.blot(on.global_position, 6.0, 1.0)
	corruption.tick(Balance.CORRUPT_TICK)
	check(on.fear >= Balance.CORRUPT_UNEASE * 0.9, "someone on corrupted ground is uneasy")
	check(on.despair > 0.0, "and slowly despairs")
	check_near(off.fear, 0.0, 0.001, "someone on clean ground isn't")
	on.fear = 0.0
	check(player.worship_multiplier(on) > player.worship_multiplier(off) * 1.3, "the god's worshippers pray harder on it")


func test_a_good_village_on_corrupted_ground_loses_faith() -> void:
	var w := _world()
	var corruption: Corruption = w.corruption
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = w.terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(30, 5, 0))
	var house := rival.build_house(Vector3(30, 5, 15))
	var faithful := _person(rival, Vector3(30, 5, 8), "Faithful", Jobs.Job.WORSHIPPER)
	await tree.process_frame
	rival.devotion = 0.6
	var clean_prayer := rival.worship_multiplier(faithful)
	corruption.blot(Vector3(30, 5, 8), 15.0, 1.0)
	faithful.fear = 0.0
	check(rival.worship_multiplier(faithful) < clean_prayer, "a good god's faithful pray less on it")
	corruption.tick(Balance.CORRUPT_TICK)
	check(rival.devotion < 0.6, "and the village's devotion drains (%.3f)" % rival.devotion)
	var structure := house.get_node("Structure") as Structure
	check(structure.corruption > 0.3, "its houses take the stain (%.2f)" % structure.corruption)


func test_the_undead_last_longer_on_corrupted_ground() -> void:
	var w := _world()
	var player: Settlement = w.player
	var corruption: Corruption = w.corruption
	var on := _person(player, Vector3(-30, 5, 10), "On")
	var off := _person(player, Vector3(30, 5, -30), "Off")
	await tree.process_frame
	for v: Villager in [on, off]:
		v._become_undead(100.0)
	corruption.blot(on.global_position, 6.0, 1.0)
	player.simulate_life(10.0)
	check(on.undead_time > off.undead_time, "an undead on corrupted ground falls apart slower (%.1f vs %.1f)" % [on.undead_time, off.undead_time])


func test_corruption_survives_a_save() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var corruption: Corruption = w.corruption
	await tree.process_frame
	corruption.blot(Vector3(0, 5, 0), 6.0, 0.8)
	var saved := {"seed": terrain.map_seed, "heights": terrain.heights, "wear": terrain.wear, "paths": terrain.paths, "corruption": terrain.corruption}
	Terrain.pending_load = saved
	var again := Terrain.new()
	again.cells = 64
	again.cell_size = 2.0
	add(again)
	check_near(again.corruption_at(0, 0), terrain.corruption_at(0, 0), 0.001, "a loaded island keeps its corruption")
	check(again.corrupted_vertex_count() == terrain.corrupted_vertex_count(), "and knows where it is")


func test_an_idol_rots_the_ground_further_and_faster() -> void:
	var w := _world()
	var player: Settlement = w.player
	var corruption: Corruption = w.corruption
	var idol := player.build_idol(Vector3(10, 5, -20))
	await tree.process_frame
	check(idol in player.idols(), "the village knows its idol")
	for _k: int in 150:  # Five minutes.
		corruption.tick(Balance.CORRUPT_TICK)
	var at_idol := corruption.at(idol.global_position)
	check(at_idol > 0.9, "the ground at an idol rots through (%.2f)" % at_idol)
	var far := corruption.at(idol.global_position + Vector3(Balance.IDOL_RADIUS + 6.0, 0, 0))
	check(far > 0.0, "and creeps well past its seep (%.2f at %.0f m)" % [far, Balance.IDOL_RADIUS + 6.0])
	var beyond := corruption.at(idol.global_position + Vector3(Balance.IDOL_REACH + 4.0, 0, 0))
	check(beyond == 0.0, "but no further than its reach")


func test_an_idol_is_on_the_build_menu_and_survives_a_save() -> void:
	check(BuildingDefs.Kind.IDOL in BuildingDefs.MENU, "it can be built")
	check(InputMap.has_action("build_choice_%d" % BuildingDefs.MENU.size()), "every menu entry has a key")
	var w := _world()
	var player: Settlement = w.player
	var idol := player.build_idol(Vector3(10, 5, -20))
	await tree.process_frame
	check(BuildingDefs.is_kind(idol, BuildingDefs.Kind.IDOL), "it is an idol")
	check(load("res://scripts/sim/save_game.gd")._type_of(idol) == "idol", "saves know its type")
