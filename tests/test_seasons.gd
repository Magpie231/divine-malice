extends TestCase
## Roadmap 64: seasons and famine. The year turns through the rains, the
## harvest, the dry and the hungry months; fields bear by the season, stores
## spoil but granaries keep, the hungry despair in the lean months and the
## good give thanks at harvest.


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
	var seasons := Seasons.new()
	seasons.terrain = terrain
	seasons.set_physics_process(false)
	add(seasons)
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
	rival.spawn_villager(Vector3(60, 5, -30), Jobs.Job.NONE, "Elder").set_physics_process(false)
	return {"terrain": terrain, "player": player, "rival": rival, "seasons": seasons}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.set_physics_process(false)
	return v


func test_the_year_turns_with_play_not_with_the_sun() -> void:
	var w := _world()
	var seasons: Seasons = w.seasons
	await tree.process_frame
	seasons.step(1.0)
	check(seasons.season() == Seasons.Season.RAINS and seasons.year() == 1, "the game starts in the rains")
	seasons.step(Balance.SEASON_LENGTH)
	check(seasons.season() == Seasons.Season.HARVEST, "then the harvest")
	seasons.step(Balance.SEASON_LENGTH * 2.0)
	check(seasons.season() == Seasons.Season.HUNGRY, "the dry, then the hungry months")
	seasons.step(Balance.SEASON_LENGTH)
	check(seasons.season() == Seasons.Season.RAINS and seasons.year() == 2, "and round again: year 2")
	check(seasons.describe() == "the rains, year 2", "the HUD says so (%s)" % seasons.describe())


func test_fields_bear_by_the_season_and_the_good_god_blesses_his_own() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var seasons: Seasons = w.seasons
	await tree.process_frame
	var field := player.build_now(BuildingDefs.Kind.FIELD, Vector3(-60, 5, 30)) as Field
	var theirs := rival.build_now(BuildingDefs.Kind.FIELD, Vector3(60, 5, 30)) as Field
	await tree.process_frame
	var bears := {}
	for s: int in 4:
		seasons.set_season(s)
		bears[s] = field.yield_factor()
	check(bears[Seasons.Season.HARVEST] > bears[Seasons.Season.RAINS] * 1.4, "the harvest is heavy (%.2f against %.2f)" % [bears[1], bears[0]])
	check(bears[Seasons.Season.DRY] < bears[Seasons.Season.RAINS], "the dry is thin")
	check(bears[Seasons.Season.HUNGRY] < bears[Seasons.Season.RAINS] * 0.4, "the hungry months give next to nothing")
	seasons.set_season(Seasons.Season.HARVEST)
	check(is_equal_approx(theirs.yield_factor(), field.yield_factor() * Balance.GOOD_HARVEST_BLESSING), "the good god blesses his own fields at harvest")
	seasons.set_season(Seasons.Season.RAINS)
	check(is_equal_approx(theirs.yield_factor(), field.yield_factor()), "and only then")


func test_stores_spoil_at_the_turn_but_granaries_keep() -> void:
	var w := _world()
	var player: Settlement = w.player
	var seasons: Seasons = w.seasons
	await tree.process_frame
	player.stock["food"] = 300
	seasons.turn(Seasons.Season.DRY)
	check(int(player.stock.food) == 300 - roundi(300 * Balance.SPOIL_SHARE), "rats take a share of the store (%d left)" % player.stock.food)
	player.build_now(BuildingDefs.Kind.GRANARY, Vector3(-60, 5, -30))
	await tree.process_frame
	player.stock["food"] = 300
	seasons.turn(Seasons.Season.HUNGRY)
	check(int(player.stock.food) == 300 - floori((300 - Balance.GRANARY_KEEPS) * Balance.SPOIL_SHARE), "a granary keeps its share (%d left)" % player.stock.food)
	player.stock["food"] = 300
	seasons.turn(Seasons.Season.HARVEST)
	check(int(player.stock.food) == 300, "nothing spoils with the harvest coming in")


func test_the_hungry_despair_in_the_lean_months() -> void:
	var w := _world()
	var player: Settlement = w.player
	var seasons: Seasons = w.seasons
	await tree.process_frame
	var v := _person(player, Vector3(-60, 5, 10), "Kofi")
	v.hunger = 2.0
	seasons.set_season(Seasons.Season.RAINS)
	for k: int in 100:
		player._feel(v, 0.5)
	check(v.despair < 0.01, "hungry in the rains: a bad week, not despair (%.3f)" % v.despair)
	seasons.set_season(Seasons.Season.HUNGRY)
	for k: int in 100:
		player._feel(v, 0.5)
	check(v.despair > 0.2, "hungry in the hungry months: despair (%.2f)" % v.despair)
	var fed := _person(player, Vector3(-60, 5, 12), "Ama")
	fed.hunger = 0.2
	for k: int in 100:
		player._feel(fed, 0.5)
	check(fed.despair < 0.01, "the fed are fine")


func test_the_good_give_thanks_and_the_land_and_crops_change_colour() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var seasons: Seasons = w.seasons
	var terrain: Terrain = w.terrain
	await tree.process_frame
	var field := player.build_now(BuildingDefs.Kind.FIELD, Vector3(-60, 5, 30)) as Field
	var pious := _person(rival, Vector3(60, 5, 10), "Abena")
	pious.hope = 0.3
	await tree.process_frame
	seasons.step(1.0)
	var green := field.crop_color()
	seasons.step(Balance.SEASON_LENGTH)
	check(seasons.season() == Seasons.Season.HARVEST, "harvest")
	check(pious.hope > 0.3 + Balance.GOOD_HARVEST_HOPE * 0.9, "Olumbeni gives thanks (%.2f)" % pious.hope)
	check(field.crop_color() != green and field.crop_color().r > green.r, "the crops ripen gold (%s from %s)" % [field.crop_color(), green])
	seasons.step(Balance.SEASON_LENGTH * 0.5)
	check(terrain._season.w > 0.2, "the land golds over (%.2f)" % terrain._season.w)
	seasons.step(Balance.SEASON_LENGTH * 1.5)
	check(seasons.season() == Seasons.Season.HUNGRY, "the hungry months begin")
	if field._stubble:
		check(field._stubble.visible and not field._crops.visible, "cut stubble replaces standing crops")
	else:
		check(field._crops.scale.y < 0.5, "the fallback crop is cut to stubble")
	var saved := seasons.capture()
	seasons.time = 0.0
	seasons.restore(saved)
	check(seasons.season() == Seasons.Season.HUNGRY, "and the year is saved")


func test_broadleaves_thin_in_the_lean_months() -> void:
	var w := _world()
	var seasons: Seasons = w.seasons
	var tree_node := TreeProp.new()
	tree_node.kind = TreeProp.Kind.BROADLEAF
	add(tree_node)
	var pine := TreeProp.new()
	add(pine)
	await tree.process_frame
	var crowns := TreeProp._dry_crown_meshes()
	if crowns.is_empty():
		check(not tree_node.dry, "without the artist's dry crown nothing changes")
		return
	check(not tree_node.dry, "green in the rains")
	seasons.set_season(Seasons.Season.DRY)
	check(Seasons.bare_trees() and tree_node.dry, "thin and brown in the dry")
	var leaves := tree_node.find_children("leaves*", "MeshInstance3D", true, false)
	check(not leaves.is_empty() and (leaves[0] as MeshInstance3D).mesh == crowns[leaves[0].name], "wearing the dry crown")
	check(not pine.dry, "the pines stay as they are")
	seasons.set_season(Seasons.Season.RAINS)
	check(not tree_node.dry and (leaves[0] as MeshInstance3D).mesh != crowns[leaves[0].name], "green again when the rains come")
	seasons.set_season(Seasons.Season.HUNGRY)
	tree_node.burn_out()
	seasons.set_season(Seasons.Season.RAINS)
	check(tree_node.charred and tree_node.dry, "a burnt snag keeps what it had")
	var sapling := TreeProp.new()
	sapling.kind = TreeProp.Kind.BROADLEAF
	seasons.set_season(Seasons.Season.DRY)
	add(sapling)
	check(sapling.dry, "a tree that comes up in the dry comes up dry")


func test_a_new_island_starts_green() -> void:
	var w := _world()
	var seasons: Seasons = w.seasons
	await tree.process_frame
	seasons.step(1.0)
	check(seasons.tint().w == 0.0, "the first rains are green from the start, not eased in from hungry months that never were")
	seasons.step(Balance.SEASON_LENGTH * 4.0)
	check(seasons.season() == Seasons.Season.RAINS and seasons.tint().w > 0.4, "the next year's rains ease in from the hungry months (%.2f)" % seasons.tint().w)
