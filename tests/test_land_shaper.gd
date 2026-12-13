extends TestCase
## The land moving: raising and lowering the low-resolution heightmap in
## real time, and everything on it following.


## Flat ground at 5 m, 120 m across, the sea beyond.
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
	var shaper := LandShaper.new()
	shaper.terrain = terrain
	add(shaper)
	shaper.set_physics_process(false)
	return {"terrain": terrain, "player": player, "shaper": shaper}


func _ground_under(at: Vector3) -> float:
	var space := tree.root.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 50.0, at + Vector3.DOWN * 50.0, 1)
	var hit := space.intersect_ray(query)
	return hit.position.y if not hit.is_empty() else -INF


func test_the_ground_rises_in_a_smooth_dome() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	terrain.reshape(Vector3(0, 0, 0), 12.0, 4.0)
	check_near(terrain.height_at(0, 0), 9.0, 0.01, "the centre rises the full height")
	var mid := terrain.height_at(6, 0)
	check(mid > 5.5 and mid < 8.5, "halfway out, about half (%.2f)" % mid)
	check_near(terrain.height_at(14, 0), 5.0, 0.01, "past the edge, nothing")
	terrain.reshape(Vector3(30, 0, 30), 8.0, -40.0)
	check_near(terrain.height_at(30, 30), terrain.sea_floor, 0.01, "it never digs below the sea floor")


func test_the_collider_and_the_paths_follow() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	await tree.physics_frame
	check_near(_ground_under(Vector3(0, 0, 0)), 5.0, 0.05, "solid ground at 5 m to start")
	var nav := terrain.nav()
	check(nav.is_walkable(nav.cell_of(Vector3(20, 5, 0))), "dry land is walkable")
	terrain.reshape(Vector3(0, 0, 0), 12.0, 4.0)
	terrain.reshape(Vector3(20, 0, 0), 8.0, -10.0)
	await tree.physics_frame
	await tree.physics_frame
	check_near(_ground_under(Vector3(0, 0, 0)), 9.0, 0.1, "the collider rises with it")
	check(not nav.is_walkable(nav.cell_of(Vector3(20, 0, 0))), "a hole sunk under the sea can't be walked")


func test_a_shaping_takes_its_time() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var shaper: LandShaper = w.shaper
	shaper.shape(Vector3(0, 0, 0), 15.0, 6.0, 2.0)
	check(shaper.is_shaping(), "it is under way")
	for _k: int in 10:
		shaper.step(0.1)
	var half := terrain.height_at(0, 0)
	check(half > 7.0 and half < 9.0, "halfway through, about halfway up (%.2f)" % half)
	for _k: int in 12:
		shaper.step(0.1)
	check_near(terrain.height_at(0, 0), 11.0, 0.05, "then all the way")
	check(not shaper.is_shaping(), "and done")


func test_people_and_trees_ride_the_ground() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var player: Settlement = w.player
	var shaper: LandShaper = w.shaper
	var v := player.spawn_villager(Vector3(2, 5, 0), Jobs.Job.NONE, "Kofi")
	v.set_physics_process(false)
	var tree_prop: TreeProp = preload("res://scripts/props/tree_prop.gd").new()
	add(tree_prop)
	tree_prop.global_position = Vector3(-3, 5, 2)
	await tree.process_frame
	shaper.shape(Vector3(0, 0, 0), 15.0, 3.0)
	check_near(v.global_position.y, terrain.height_at(2, 0), 0.05, "a villager stands on the new ground")
	check_near(tree_prop.global_position.y, terrain.height_at(-3, 2), 0.05, "and so does a tree")
	check(v.global_position.y > 7.0, "both lifted (%.2f)" % v.global_position.y)


func test_buildings_rise_with_even_ground_and_crack_on_a_heave() -> void:
	var w := _world()
	var player: Settlement = w.player
	var shaper: LandShaper = w.shaper
	var even := player.build_house(Vector3(-30, 5, -30))
	var heaved := player.build_house(Vector3(30, 5, -30))
	await tree.process_frame
	# A wide, slow swell under one; a sharp bump beside the other.
	shaper.shape(Vector3(-30, 0, -30), 40.0, 2.0, 1.0)
	shaper.shape(Vector3(34, 0, -30), 6.0, 3.0, 1.0)
	for _k: int in 12:
		shaper.step(0.1)
	var s_even := Structure.of(even)
	var s_heaved := Structure.of(heaved)
	check(even.global_position.y > 6.8, "a house rides an even swell up (%.2f)" % even.global_position.y)
	check_near(s_even.integrity, 1.0, 0.001, "unharmed")
	check(s_heaved.integrity < 0.9, "a house the ground heaves under cracks (%.2f)" % s_heaved.integrity)


func test_a_building_sunk_into_the_sea_goes_under() -> void:
	var w := _world()
	var player: Settlement = w.player
	var shaper: LandShaper = w.shaper
	var house := player.build_house(Vector3(0, 5, 30))
	await tree.process_frame
	shaper.shape(Vector3(0, 0, 30), 20.0, -8.0, 0.5)
	for _k: int in 8:
		shaper.step(0.1)
	check(Structure.of(house) == null or Structure.of(house).integrity <= 0.0, "the sea has it")


func test_fields_are_laid_over_the_new_ground() -> void:
	var w := _world()
	var player: Settlement = w.player
	var shaper: LandShaper = w.shaper
	var field := player.build_field(Vector3(-20, 5, 20))
	await tree.process_frame
	await tree.process_frame
	var visuals := field._visuals.size()
	check(visuals > 0, "the field is laid")
	shaper.shape(Vector3(-20, 0, 20), 25.0, 2.0)
	check(field.global_position.y > 6.5, "it rises (%.2f)" % field.global_position.y)
	check(field._visuals.size() == visuals, "and is laid again, once")


func test_shapings_under_way_are_saved() -> void:
	var w := _world()
	var shaper: LandShaper = w.shaper
	shaper.shape(Vector3(4, 0, 8), 10.0, 5.0, 3.0)
	shaper.step(0.1)
	var saved := shaper.capture()
	shaper.restore([])
	check(not shaper.is_shaping(), "cleared")
	shaper.restore(saved)
	check(shaper.is_shaping(), "restored")
	var s: Dictionary = shaper.shapings[0]
	check(s.center == Vector3(4, 0, 8) and s.radius == 10.0 and s.rise < 5.0 and s.time < 3.0, "as it was")


func test_many_shapings_move_together_and_catch_up_once() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	var shaper: LandShaper = w.shaper
	var caught := [0]
	terrain.reshaped.connect(func(_r: Rect2) -> void: caught[0] += 1)
	# Far apart, on different tiles of the collider.
	shaper.shape(Vector3(-30, 0, -30), 8.0, 4.0, 1.0)
	shaper.shape(Vector3(30, 0, 30), 8.0, 4.0, 1.0)
	shaper.shape(Vector3(30, 0, -30), 8.0, -2.0, 1.0)
	shaper.step(Balance.LAND_STEP)
	check(caught[0] == 1, "three shapings, one catching up (%d)" % caught[0])
	for _k in 12:
		shaper.step(Balance.LAND_STEP)
	await tree.physics_frame
	check_near(terrain.height_at(-30, -30), 9.0, 0.05, "the first rose")
	check_near(_ground_under(Vector3(-30, 0, -30)), 9.0, 0.1, "and its collider tile with it")
	check_near(_ground_under(Vector3(30, 0, 30)), 9.0, 0.1, "the second's tile too")
	check_near(_ground_under(Vector3(30, 0, -30)), 3.0, 0.1, "the third sank")
	check_near(_ground_under(Vector3(-30, 0, 30)), 5.0, 0.05, "untouched ground stays")
	check_near(_ground_under(Vector3(0.5, 0, 0.5)), 5.0, 0.05, "and the seam between tiles holds")


func test_the_coast_is_worked_out_again_only_when_it_moves() -> void:
	var w := _world()
	var terrain: Terrain = w.terrain
	check(terrain.landmass_count() == 1, "one landmass")
	terrain.reshape(Vector3(0, 0, 0), 10.0, 1.0)
	check(not terrain._landmass_dirty, "a hill inland leaves the coast alone")
	terrain.reshape(Vector3(0, 0, 0), 10.0, -5.5)
	check(terrain._landmass_dirty, "ground sunk to the sea's edge moves it")
	check(terrain.landmass_count() == 1, "and it is worked out again when asked")
	terrain.reshape(Vector3(58, 0, 0), 6.0, -6.0)
	var made := terrain._landmass_made
	check(terrain.landmass_count(true) == 1 and terrain._landmass_made == made, "a caller that allows it makes do with a moment-old answer")
	terrain.landmass_count()
	check(not terrain._landmass_dirty, "others get a fresh one")


func test_hidden_crops_are_laid_when_they_show() -> void:
	var w := _world()
	var player: Settlement = w.player
	var shaper: LandShaper = w.shaper
	var field := player.build_field(Vector3(-20, 5, 20))
	await tree.process_frame
	await tree.process_frame
	if field._ripe == null or field._draped.is_empty():
		check(true, "no artist's field: nothing laid from a kept flat mesh")
		return
	field.show_season(Seasons.Season.RAINS)
	shaper.shape(Vector3(-14, 0, 14), 14.0, 3.0)
	var ripe: Array[MeshInstance3D] = []
	for instance in field._draped:
		if instance == field._ripe or field._ripe.is_ancestor_of(instance):
			ripe.append(instance)
	check(not ripe.is_empty() and ripe[0].has_meta(Field.STALE), "the ripe crops wait while hidden")
	field.show_season(Seasons.Season.HARVEST)
	check(not ripe[0].has_meta(Field.STALE), "and are laid when they show")
	var shown: PackedVector3Array = ripe[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	field._grid.clear()
	field._drape_mesh(ripe[0])
	field._grid.clear()
	var fresh: PackedVector3Array = ripe[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var same := shown.size() == fresh.size()
	for k in range(0, shown.size(), 97):
		if same and shown[k].distance_to(fresh[k]) > 0.001:
			same = false
	check(same, "over the ground as it is now")
