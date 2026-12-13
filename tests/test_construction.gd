extends TestCase
## Pathfinding, building placement, construction sites and builders.


## A small square island: a 5 m plateau of radius 50 in a -10 m sea, with
## the storehouse at the origin.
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
			terrain.heights[j * 65 + i] = 5.0 if p.length() < 50.0 else -10.0
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	add(settlement)
	settlement.build_storehouse(Vector3(0, 5, 0))
	return {"terrain": terrain, "settlement": settlement}


func _simulate(villagers: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in villagers:
			if is_instance_valid(v) and v.is_alive() and not v.is_held and v.state != Villager.State.AIRBORNE:
				v.tick(step)
		t += step


func _houses(settlement: Settlement) -> Array:
	return settlement.buildings.filter(func(b: Node3D) -> bool: return b is House)


func test_paths_go_around_buildings_and_stay_on_land() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var nav := terrain.nav()
	var from := Vector3(-20, 5, 0.5)
	var to := Vector3(20, 5, 0.5)
	var path := nav.find_path(from, to)
	check(not path.is_empty(), "there is a path past the storehouse")
	check(path[path.size() - 1].distance_to(Vector3(20, 5, 0.5)) < 0.01, "it ends where it was asked to")
	var inside := Rect2(-3.0, -2.5, 6.0, 5.0)  # The storehouse, less a margin.
	var p := from
	var through := false
	for q: Vector3 in path:
		var steps := ceili(p.distance_to(q) / 0.25)
		for k: int in range(1, steps + 1):
			var s := p.lerp(q, float(k) / steps)
			if inside.has_point(Vector2(s.x, s.z)):
				through = true
		p = q
	check(not through, "the path does not cut through the storehouse")
	var wet := nav.find_path(Vector3(0, 5, 30), Vector3(0, -10, 60))
	check(not wet.is_empty(), "a path towards the sea still goes somewhere")
	check(wet[wet.size() - 1].y > 0.0, "and stops on dry land (y %.1f)" % wet[wet.size() - 1].y)


func test_placement_rules() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var tree_prop := TreeProp.new()
	tree_prop.position = Vector3(20, 5, -15)
	add(tree_prop)
	await tree.process_frame
	var house := BuildingDefs.Kind.HOUSE
	check(settlement.can_place(house, Vector3(15, 5, 15)) == "", "open flat ground is fine")
	check(settlement.can_place(house, Vector3(0, -10, 58)).contains("water"), "not on the sea")
	check(settlement.can_place(house, Vector3(2, 5, 0)).contains("already built"), "not on top of the storehouse")
	check(settlement.can_place(house, Vector3(20, 5, -15)).contains("Trees"), "not on a tree")
	var site := settlement.place_site(house, Vector3(15, 5, 15))
	check(site != null, "a site can be placed")
	check(settlement.can_place(house, Vector3(17, 5, 17)).contains("already built"), "not on top of a site")
	check(settlement.place_site(house, Vector3(17, 5, 17)) == null, "and place_site refuses it")
	var field := BuildingDefs.Kind.FIELD
	check(settlement.can_place(field, Vector3(-22, 5, 0), 1) == "", "a turned field fits on the other side")


func test_builders_finish_a_house() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var terrain: Terrain = w.terrain
	settlement.add_resource("wood", Balance.HOUSE_WOOD + 5)
	settlement.add_resource("stone", Balance.HOUSE_STONE + 2)
	var a := settlement.spawn_villager(Vector3(5, 5, 6), Jobs.Job.NONE, "Agnes")
	var b := settlement.spawn_villager(Vector3(-5, 5, 6), Jobs.Job.NONE, "Bram")
	await tree.process_frame
	var site := settlement.place_site(BuildingDefs.Kind.HOUSE, Vector3(16, 5, 4))
	check(a.job == Jobs.Job.BUILDER and b.job == Jobs.Job.BUILDER, "idle villagers are drafted as builders")
	_simulate([a, b], 240.0)
	check(not is_instance_valid(site) or site.is_queued_for_deletion(), "the site is gone")
	var houses := _houses(settlement)
	check(houses.size() == 1, "a house stands (%d)" % houses.size())
	check(settlement.stock.wood == 5 and settlement.stock.stone == 2,
		"the house cost exactly its price (wood %d, stone %d left)" % [settlement.stock.wood, settlement.stock.stone])
	check(a.carrying == "" and b.carrying == "", "nobody is left holding materials")
	check(not terrain.nav().is_walkable(terrain.nav().cell_of(Vector3(16, 5, 4))), "the house is solid to walkers")
	check(settlement.sites.is_empty(), "the settlement forgot the site")


func test_builders_wait_for_materials() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var v := settlement.spawn_villager(Vector3(5, 5, 6), Jobs.Job.NONE, "Peg")
	await tree.process_frame
	var site := settlement.place_site(BuildingDefs.Kind.HOUSE, Vector3(16, 5, 4))
	_simulate([v], 10.0)
	check(site.delivered.wood == 0, "nothing to deliver from an empty store")
	check(v.job == Jobs.Job.BUILDER and v.carrying == "", "the builder waits empty-handed")
	settlement.add_resource("wood", Balance.HOUSE_WOOD)
	settlement.add_resource("stone", Balance.HOUSE_STONE)
	_simulate([v], 400.0)
	check(_houses(settlement).size() == 1, "once the store fills, the house gets built")
	check(settlement.stock.wood == 0 and settlement.stock.stone == 0, "using all of it")


func test_hand_delivers_to_a_site() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var site := settlement.place_site(BuildingDefs.Kind.HOUSE, Vector3(18, 5, 0))
	var tree_prop := TreeProp.new()
	tree_prop.position = Vector3(30, 5, 10)
	add(tree_prop)
	await physics_frames(2)
	tree_prop.grab()
	tree_prop.follow(Vector3(18, 14, 0))
	await physics_frames(2)
	tree_prop.release(Vector3.ZERO)
	await physics_frames(90)
	check(site.delivered.wood == 20, "the dropped tree became building wood (%d)" % site.delivered.wood)
	check(settlement.stock.wood == 0, "and went straight to the site, not the store")


func test_grabbing_a_builder_cancels_the_fetch() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	settlement.add_resource("wood", Balance.HOUSE_WOOD * 2)
	settlement.add_resource("stone", Balance.HOUSE_STONE * 2)
	var v := settlement.spawn_villager(Vector3(20, 5, 20), Jobs.Job.NONE, "Wat")
	await tree.process_frame
	var site := settlement.place_site(BuildingDefs.Kind.HOUSE, Vector3(16, 5, 4))
	_simulate([v], 0.5)
	check(v.state == Villager.State.FETCHING, "the builder sets off for materials (state %d)" % v.state)
	check(site.unclaimed("wood") < Balance.HOUSE_WOOD, "and has promised some wood")
	v.grab()
	check(site.unclaimed("wood") == Balance.HOUSE_WOOD, "picked up, the promise is cancelled")
	check(site.work_slots.count() == 0, "and the work slot is free")


func test_draft_skips_children_and_the_broken() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var house := settlement.build_house(Vector3(-20, 5, 10))
	var kid1 := settlement.spawn_child(house)
	var kid2 := settlement.spawn_child(house)
	var sad := settlement.spawn_villager(Vector3(6, 5, 6), Jobs.Job.NONE, "Ned")
	sad.despair = 1.0
	sad.set_broken(true)
	var adult := settlement.spawn_villager(Vector3(8, 5, 6), Jobs.Job.NONE, "Agnes")
	await tree.process_frame
	settlement.place_site(BuildingDefs.Kind.HOUSE, Vector3(16, 5, 4))
	check(adult.job == Jobs.Job.BUILDER, "the idle adult is drafted")
	check(kid1.job == Jobs.Job.NONE and kid2.job == Jobs.Job.NONE and sad.job == Jobs.Job.NONE, "children and the broken are not")
	check(settlement.builder_count() == 1, "one builder (%d)" % settlement.builder_count())


func test_builders_travel_to_distant_sites() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	settlement.add_resource("wood", Balance.HOUSE_WOOD * 2)
	settlement.add_resource("stone", Balance.HOUSE_STONE * 2)
	var v := settlement.spawn_villager(Vector3(-40, 5, 0), Jobs.Job.BUILDER, "Bram")
	v.work_center = Vector3(-200, 0, 0)  # Told to work somewhere far from any site.
	await tree.process_frame
	var site := settlement.place_site(BuildingDefs.Kind.HOUSE, Vector3(20, 5, 20))
	_simulate([v], 2.0)
	check(v.work_target == site, "an existing builder finds the new site wherever it is (state %d, target %s, site %s)" % [v.state, v.work_target, site])


func test_levelling_leaves_neighbours_alone() -> void:
	var terrain := Terrain.new()
	terrain.cells = 32
	terrain.cell_size = 2.0
	terrain.verts_per_side = 33
	terrain.half_extent = 32.0
	terrain.heights.resize(33 * 33)
	for j: int in 33:
		for i: int in 33:
			terrain.heights[j * 33 + i] = 5.0 + (i * 2.0 - 32.0) * 0.08  # A gentle slope along x.
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, -20))
	var old := settlement.build_house(Vector3(0, 5, 0))
	var under := terrain.height_at(2.5, 0.0)
	settlement.place_site(BuildingDefs.Kind.HOUSE, Vector3(7.5, 5, 0))
	check_near(terrain.height_at(2.5, 0.0), under, 0.01, "the ground under the old house did not move")
	check(is_instance_valid(old), "the old house still stands")


func test_an_artists_pile_shows_its_stages_as_the_load_arrives() -> void:
	var pile := Node3D.new()
	for k: int in [3, 1, 4, 2]:  # Out of order: the stages go by name.
		var stage := Node3D.new()
		stage.name = "stage_%d" % k
		pile.add_child(stage)
	add(pile)
	ConstructionSite.show_pile_stages(pile, 0.3)
	var shown := []
	for k: int in range(1, 5):
		if (pile.get_node("stage_%d" % k) as Node3D).visible:
			shown.append(k)
	check(shown == [1, 2], "a third of a load shows the first two stages (%s)" % [shown])
	ConstructionSite.show_pile_stages(pile, 1.0)
	check((pile.get_node("stage_4") as Node3D).visible, "a full load shows them all")
	ConstructionSite.show_pile_stages(pile, 0.01)
	check(not (pile.get_node("stage_2") as Node3D).visible and (pile.get_node("stage_1") as Node3D).visible, "the last of it, only the first")
