extends SceneTree
## Performance bench for the miracles that move the land. Loads the main
## scene, then runs an earthquake's worth of shapings (a trench and a heave
## every few metres along a 60 m fault) and a volcano's cone, and prints the
## frame time while the land moves (mean and worst), then what each part of
## a single change of the land costs on its own. Runs headless:
##   godot --headless --path . -s tools/bench_land.gd
## The numbers are wall-clock times on this machine: only good for comparing
## one run with another.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	root.add_child(main)
	for k in 10:
		await process_frame
	var rig = main.get_node("GodCamera")
	var focus: Vector3 = rig.home_focus
	var terrain = main.get_node("Terrain")
	var shaper = main.get_node("LandShaper")
	var balance = load("res://scripts/sim/balance.gd")
	print("frame idle: %.2f ms" % await _frames(60))
	# The earthquake: the tear runs QUAKE_TEAR_SPEED along the fault.
	var from := focus + Vector3(-30.0, 0.0, 12.0)
	var dir := Vector3(1.0, 0.0, 0.0)
	var side := Vector3(-dir.z, 0.0, dir.x)
	var torn := 0.0
	var shaped := 0.0
	var times: Array[float] = []
	var t0 := Time.get_ticks_usec()
	while (Time.get_ticks_usec() - t0) < 6_000_000 and (torn < 60.0 or shaper.is_shaping()):
		var t := Time.get_ticks_usec()
		torn = minf(torn + balance.QUAKE_TEAR_SPEED / 60.0, 60.0)
		while shaped + balance.QUAKE_SHAPE_STEP <= torn:
			shaped += balance.QUAKE_SHAPE_STEP
			var at: Vector3 = from + dir * shaped
			shaper.shape(at, balance.QUAKE_TRENCH_RADIUS, -balance.QUAKE_TRENCH_DEPTH, balance.QUAKE_LAND_TIME)
			shaper.shape(at + side * balance.QUAKE_UPLIFT_OFFSET, balance.QUAKE_UPLIFT_RADIUS, balance.QUAKE_UPLIFT, balance.QUAKE_LAND_TIME)
		await process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
	_report("quake", times)
	print("frame after: %.2f ms" % await _frames(120))
	# The volcano: a cone and its crater rising together.
	var peak := focus + Vector3(20.0, 0.0, -40.0)
	shaper.shape(peak, balance.VOLCANO_RADIUS, balance.VOLCANO_HEIGHT, 4.0)
	shaper.shape(peak, balance.VOLCANO_CRATER_RADIUS, -balance.VOLCANO_CRATER_DEPTH, 4.0)
	times.clear()
	while shaper.is_shaping():
		var t := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
	_report("volcano", times)
	print("frame after: %.2f ms" % await _frames(120))
	# Land rising out of the sea (as Raise an Island does): the coast moves
	# with every step.
	var sea := Vector3(terrain.half_extent * 0.8, 0.0, 0.0)
	shaper.shape(sea, 30.0, 16.0 - terrain.height_at(sea.x, sea.z), 4.0)
	times.clear()
	while shaper.is_shaping():
		var t := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
	_report("island", times)
	print("frame after: %.2f ms" % await _frames(120))
	# The parts of one change, each on its own.
	var at := focus + Vector3(0.0, 0.0, 30.0)
	_time("reshape (all of it)", func() -> void: terrain.reshape(at, 6.0, 0.05))
	_time("move (one shaping)", func() -> void: shaper.move(Rect2(at.x - 7.0, at.z - 7.0, 14.0, 14.0), func() -> void: pass))
	_time("rebuild one chunk", func() -> void: terrain.call("_rebuild_chunk", 2, 2))
	_time("collider", func() -> void: terrain.call("_update_collider", 100, 110, 100, 110))
	_time("nav refresh", func() -> void: terrain.nav().refresh(Rect2i(100, 100, 10, 10)))
	_time("landmasses", func() -> void:
		terrain.set("_landmass_dirty", true)
		terrain.landmass_at(at.x, at.z))
	_time("sea grid", func() -> void:
		terrain.set("_sea_grid", null)
		terrain.sea_grid())
	_time("shore points", func() -> void:
		terrain.set("_shore_points", PackedVector3Array())
		terrain.nearest_shore(at, 40.0))
	quit()


func _frames(n: int) -> float:
	var t := Time.get_ticks_usec()
	for k in n:
		await process_frame
	return (Time.get_ticks_usec() - t) / 1000.0 / n


func _report(what: String, times: Array[float]) -> void:
	var total := 0.0
	var worst := 0.0
	for t in times:
		total += t
		worst = maxf(worst, t)
	var sorted := times.duplicate()
	sorted.sort()
	print("%s: %d frames, mean %.2f ms, p95 %.2f ms, worst %.2f ms" % [what, times.size(), total / maxf(times.size(), 1), sorted[int(sorted.size() * 0.95)] if not sorted.is_empty() else 0.0, worst])


func _time(what: String, job: Callable) -> void:
	var t := Time.get_ticks_usec()
	for k in 5:
		job.call()
	print("  %-22s %7.2f ms" % [what, (Time.get_ticks_usec() - t) / 1000.0 / 5])
