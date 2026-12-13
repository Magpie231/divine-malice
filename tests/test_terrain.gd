extends TestCase


func _make_terrain(map_seed := 7) -> Terrain:
	var t := Terrain.new()
	t.map_seed = map_seed
	t.generate()
	return t


func test_generation_is_deterministic() -> void:
	var a := _make_terrain(42)
	var b := _make_terrain(42)
	var c := _make_terrain(43)
	check(a.heights == b.heights, "same seed should give the same island")
	check(a.heights != c.heights, "different seeds should give different islands")
	a.free()
	b.free()
	c.free()


func test_island_is_surrounded_by_sea() -> void:
	var t := _make_terrain()
	var n := t.verts_per_side
	var highest_edge := -INF
	for k: int in n:
		highest_edge = maxf(highest_edge, t.get_vertex_height(k, 0))
		highest_edge = maxf(highest_edge, t.get_vertex_height(k, n - 1))
		highest_edge = maxf(highest_edge, t.get_vertex_height(0, k))
		highest_edge = maxf(highest_edge, t.get_vertex_height(n - 1, k))
	check(highest_edge < -5.0, "map edges should be well under the sea (highest %.1f)" % highest_edge)
	var land := 0
	for h in t.heights:
		if h > Terrain.SEA_LEVEL:
			land += 1
	var fraction := float(land) / t.heights.size()
	# The home island and its islets in a wider sea (roadmap 55).
	check(fraction > 0.12 and fraction < 0.5, "island should cover a sensible share of the map (%.2f)" % fraction)
	t.free()


func test_height_at_matches_vertices() -> void:
	var t := _make_terrain()
	for ij: Vector2i in [Vector2i(10, 10), Vector2i(128, 128), Vector2i(200, 77)]:
		var p := t.vertex_position(ij.x, ij.y)
		check_near(t.height_at(p.x, p.z), p.y, 0.001, "height_at at vertex %s" % ij)
	check_near(t.height_at(99999.0, 0.0), t.sea_floor, 0.001, "off the map is sea floor")
	t.free()


func test_raycast_hits_the_ground() -> void:
	var t := _make_terrain()
	for xz: Vector2 in [Vector2(0, 0), Vector2(40, -60), Vector2(-100, 30)]:
		var hit := t.raycast(Vector3(xz.x, 300.0, xz.y), Vector3.DOWN)
		check(not hit.is_empty(), "straight-down ray should hit at %s" % xz)
		if not hit.is_empty():
			check_near(hit.position.y, t.height_at(xz.x, xz.y), 0.05, "ray hit height at %s" % xz)
	var slanted := t.raycast(Vector3(-300, 200, -300), Vector3(1, -0.6, 1))
	check(not slanted.is_empty(), "slanted ray should hit")
	if not slanted.is_empty():
		var p: Vector3 = slanted.position
		check_near(p.y, t.height_at(p.x, p.z), 0.05, "slanted ray hit lies on the ground")
	check(t.raycast(Vector3(0, 300, 0), Vector3.UP).is_empty(), "ray pointing at the sky misses")
	t.free()


func test_collider_matches_heightmap() -> void:
	var t := _make_terrain()
	add(t)
	t.build()
	await physics_frames(3)
	var space := t.get_world_3d().direct_space_state
	for xz: Vector2 in [Vector2(0, 0), Vector2(37, -52), Vector2(-120, 40), Vector2(90, 90)]:
		var query := PhysicsRayQueryParameters3D.create(Vector3(xz.x, 400, xz.y), Vector3(xz.x, -100, xz.y), 1)
		var result := space.intersect_ray(query)
		check(not result.is_empty(), "collider should be hit at %s" % xz)
		if not result.is_empty():
			check_near(result.position.y, t.height_at(xz.x, xz.y), 0.75, "collider height at %s" % xz)


func test_a_laid_path_wears_a_bent_line_between_its_ends() -> void:
	var t := _make_terrain()
	t.paths.resize(t.heights.size())
	var from := Vector3(-20.0, 0.0, 0.0)
	var to := Vector3(20.0, 0.0, 0.0)
	t.lay_path(from, to)
	check(t.path_at(-20.0, 0.0) > 0.8, "trodden where it starts (%.2f)" % t.path_at(-20.0, 0.0))
	check(t.path_at(20.0, 0.0) > 0.8, "and where it ends (%.2f)" % t.path_at(20.0, 0.0))
	# The middle bends off the straight line, but stays near it.
	var best := 0.0
	for dz: float in range(-7, 8):
		best = maxf(best, t.path_at(0.0, dz))
	check(best > 0.8, "trodden across the middle (%.2f)" % best)
	check(t.path_at(0.0, 30.0) == 0.0, "and nowhere else")
	var again := _make_terrain()
	again.paths.resize(again.heights.size())
	again.lay_path(from, to)
	check(again.paths == t.paths, "the same two ends always give the same path")
	t.free()
	again.free()
