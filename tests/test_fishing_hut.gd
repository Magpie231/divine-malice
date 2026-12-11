extends TestCase
## The fishing hut: built by the water, it takes the fishers' catch so they
## stop walking it home; farmers' grain still goes to the store.


## High ground at 5 m to x = 30, a beach at 1 m to x = 50, then the sea.
## The store at (10, 0).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	for j: int in 81:
		for i: int in 81:
			var x := i * 2.0 - 80.0
			terrain.heights[j * 81 + i] = 5.0 if x < 30.0 else (1.0 if x < 52.0 else -5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(10, 5, 0))
	return {"terrain": terrain, "player": player}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_a_fishing_hut_stands_by_the_water() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.FISHING_HUT), "the fishing hut is in the build menu")
	check(BuildingDefs.MENU_KEYS[BuildingDefs.MENU.find(BuildingDefs.Kind.FISHING_HUT)] == "F", "on the F key")
	check(InputMap.has_action("build_choice_%d" % BuildingDefs.MENU.size()), "with an action to match")
	check(player.can_place(BuildingDefs.Kind.FISHING_HUT, Vector3(-10, 5, 20)) != "", "not inland")
	check(player.can_place(BuildingDefs.Kind.FISHING_HUT, Vector3(44, 1, 10)) == "", "but on the beach")
	var hut := player.build_now(BuildingDefs.Kind.FISHING_HUT, Vector3(44, 1, 10)) as FishingHut
	await tree.process_frame
	check(Settlement.building_word(hut) == "fishing hut" and SaveGame._type_of(hut) == "fishing_hut", "named for the feed and the save")
	check(hut.find_child("roof", true, false) != null and hut.is_in_group("flammable"), "reed: it burns, and its roof can fall in")


func test_fishers_drop_their_catch_at_the_hut() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var hut := player.build_now(BuildingDefs.Kind.FISHING_HUT, Vector3(44, 1, 10)) as FishingHut
	await tree.process_frame
	var fisher := _person(player, Vector3(40, 1, 6), "Kofi")
	check(Jobs.give_order(fisher, hut, hut.global_position) == Jobs.Job.FISHER, "an order on the hut makes a fisher")
	check(fisher.work_center.distance_to(hut.global_position) < 1.0, "fishing the shore round it")
	var near := hut.global_position + Vector3(0, 0, 6)
	check(player.drop_for(near, "food", Jobs.Job.FISHER) == hut, "a fisher's catch goes in at the hut")
	check(player.drop_for(near, "food", Jobs.Job.FARMER) is Storehouse, "a farmer's grain still goes to the store")
	check(player.drop_for(near, "wood", Jobs.Job.FISHER) is Storehouse, "and the hut takes nothing else")
	var food_before: int = player.stock.get("food", 0)
	var delivered := false
	var t := 0.0
	while t < 120.0 and not delivered:
		fisher.tick(0.1)
		delivered = player.stock.get("food", 0) > food_before
		t += 0.1
	check(delivered, "the catch arrives")
	check(fisher.global_position.distance_to(hut.global_position) < 8.0, "dropped at the hut, not walked to the store (%.0f m from it)" % fisher.global_position.distance_to(hut.global_position))
