extends TestCase
## The granary: fields of its own village within reach yield more.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	player.build_storehouse(Vector3(-20, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(40, 5, 0))
	return {"terrain": terrain, "player": player, "rival": rival}


func test_a_granary_raises_the_harvest_of_fields_near_it() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.GRANARY), "the granary is in the build menu")
	var field := player.build_now(BuildingDefs.Kind.FIELD, Vector3(-5, 5, 10)) as Field
	await tree.process_frame
	var before := field.yield_factor()
	var far := player.build_now(BuildingDefs.Kind.GRANARY, Vector3(-5, 5, 10 - Balance.GRANARY_REACH - 15.0)) as Granary
	await tree.process_frame
	check(is_equal_approx(field.yield_factor(), before), "a granary out of reach does nothing")
	far.queue_free()
	rival.build_now(BuildingDefs.Kind.GRANARY, Vector3(10, 5, 10))
	await tree.process_frame
	check(is_equal_approx(field.yield_factor(), before), "nor does someone else's")
	player.build_now(BuildingDefs.Kind.GRANARY, Vector3(-5, 5, -5))
	await tree.process_frame
	check(is_equal_approx(field.yield_factor(), before * Balance.GRANARY_YIELD), "one in reach raises the harvest (%.2f to %.2f)" % [before, field.yield_factor()])
	player.build_now(BuildingDefs.Kind.GRANARY, Vector3(-15, 5, -5))
	await tree.process_frame
	check(is_equal_approx(field.yield_factor(), before * Balance.GRANARY_YIELD), "two don't add up")


func test_a_granary_burns_and_is_saved_by_name() -> void:
	var w := _world()
	var granary := (w.player as Settlement).build_now(BuildingDefs.Kind.GRANARY, Vector3(-5, 5, -5)) as Granary
	await tree.process_frame
	check(granary.is_in_group("flammable") and granary.flammability() > 0.0, "reed and grain burn")
	check(Settlement.building_word(granary) == "granary", "it has a name for the feed")
	check(granary.find_child("roof", true, false) != null, "its roofs can fall in")
