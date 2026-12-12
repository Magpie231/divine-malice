extends TestCase
## Roadmap 67: the placement ghost is the finished building itself, drawn
## see-through, standing where and how it will be built, with its footprint
## and door marked on the ground; red where it can't go.


func _placer(heights: Callable) -> BuildPlacer:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	for j: int in 65:
		for i: int in 65:
			terrain.heights[j * 65 + i] = heights.call(-64.0 + i * 2.0, -64.0 + j * 2.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	player.build_storehouse(Vector3(-30, 5, 0))
	var placer := BuildPlacer.new()
	placer.settlement = player
	add(placer)
	return placer


func test_the_ghost_is_the_building_itself() -> void:
	var placer := _placer(func(_x: float, _z: float) -> float: return 5.0)
	placer.start_placing(BuildingDefs.Kind.GRANARY)
	var reason := placer.preview(Vector3(-12.2, 5.0, 3.9))
	check(reason == "", "a clear spot in the village (%s)" % reason)
	var ghost := placer.ghost
	check(ghost.visible, "the ghost shows")
	var model := ghost.model()
	check(model != null and model.visible, "as the granary's own model")
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(), "with its meshes")
	var all_ghostly := meshes.all(func(m: MeshInstance3D) -> bool:
		if m.mesh == null:
			return true
		for s: int in m.mesh.get_surface_count():
			var material := m.get_surface_override_material(s) as ShaderMaterial
			if material == null or material.shader != PlacementGhost.DEPTH or (material.next_pass as ShaderMaterial).shader != PlacementGhost.LOOK:
				return false
		return true)
	check(all_ghostly, "every surface drawn see-through, nearest surface only")
	check(model.find_children("*", "Light3D", true, false).all(func(l: Light3D) -> bool: return not l.visible), "no lamps lit in it")
	check(model.process_mode == Node.PROCESS_MODE_DISABLED, "and nothing in it runs")
	check(ghost.global_position.is_equal_approx(Vector3(-12.0, 5.0, 4.0)), "snapped to the half metre, on the ground (%s)" % ghost.global_position)
	check(ghost.tint() == PlacementGhost.OK_TINT, "in the interface's pale")
	# Another kind swaps the model.
	placer.start_placing(BuildingDefs.Kind.HOUSE)
	placer.preview(Vector3(-12.0, 5.0, 4.0))
	check(ghost.model() != model and not model.visible and ghost.model().visible, "another building, another model")
	placer.stop_placing()
	check(not ghost.visible, "gone when placing stops")


func test_its_footprint_and_door_are_marked_and_it_turns() -> void:
	var placer := _placer(func(_x: float, _z: float) -> float: return 5.0)
	placer.start_placing(BuildingDefs.Kind.HOUSE)
	placer.preview(Vector3(-12.0, 5.0, 4.0))
	var ghost := placer.ghost
	var box := ghost.footprint.get_aabb()
	var size := BuildingDefs.size(BuildingDefs.Kind.HOUSE)
	check_near(box.size.x, size.x, 0.01, "the footprint's width on the ground")
	check_near(box.size.z, size.y, 0.01, "and its depth")
	check(ghost.footprint.visible and ghost.footprint.material_override is ShaderMaterial, "drawn with the door marked (the footprint shader)")
	check_near(ghost.rotation.y, 0.0, 0.001, "facing its door to +Z")
	placer.quarter = 1
	placer.preview(Vector3(-12.0, 5.0, 4.0))
	check_near(ghost.target_yaw, PI * 0.5, 0.001, "R turns it a quarter")
	box = ghost.footprint.get_aabb()
	check_near(box.size.x, size.y, 0.01, "and its footprint with it")
	ghost._process(0.05)
	check(ghost.rotation.y > 0.1 and ghost.rotation.y < PI * 0.5, "swinging round rather than snapping (%.2f)" % ghost.rotation.y)
	for k: int in 60:
		ghost._process(0.05)
	check_near(ghost.rotation.y, PI * 0.5, 0.01, "until it faces the new way")


func test_it_stands_at_the_height_it_will_be_built_and_drapes_its_footprint() -> void:
	# A gentle slope along X: 5 m at the middle, rising 0.1 m a metre.
	var placer := _placer(func(x: float, _z: float) -> float: return 5.0 + x * 0.1)
	placer.start_placing(BuildingDefs.Kind.HOUSE)
	var at := Vector3(-12.0, 0.0, 4.0)
	placer.preview(at)
	var ghost := placer.ghost
	var expected := placer.settlement.ground_height(BuildingDefs.Kind.HOUSE, at)
	check_near(ghost.global_position.y, expected, 0.01, "at the footprint's average height, as it will be levelled")
	check_near(expected, 5.0 - 1.2, 0.05, "which is the slope's height there")
	var box := ghost.footprint.get_aabb()
	check(box.size.y > 0.5, "the footprint follows the slope (%.2f m of rise)" % box.size.y)


func test_it_turns_red_where_it_cannot_go() -> void:
	var placer := _placer(func(_x: float, _z: float) -> float: return 5.0)
	placer.start_placing(BuildingDefs.Kind.HOUSE)
	var reason := placer.preview(Vector3(50.0, 5.0, 50.0))
	check(reason != "", "far outside the village (%s)" % reason)
	check(not placer.ghost.fits and placer.ghost.tint() == PlacementGhost.BAD_TINT, "the ghost turns red")
	placer.preview(Vector3(-12.0, 5.0, 4.0))
	check(placer.ghost.fits and placer.ghost.tint() == PlacementGhost.OK_TINT, "and pale again where it can")
