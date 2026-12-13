extends TestCase
## The WI-56 gameplay review: a new village is joined by worn paths from the
## store to its homes, well and field, and villagers in painted cloth stay
## pale enough to read against the red earth.


func test_a_new_village_starts_with_paths_from_the_store() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	add(main)
	await tree.process_frame
	var s: Node = main.get("settlement")
	var terrain: Node = main.get("terrain")
	var store: Node3D = s.get("storehouse")
	var hub: Vector3 = store.to_global(Vector3(0.0, 0.0, 4.2))
	check(terrain.call("path_at", hub.x, hub.z) > 0.8, "the store's door is trodden bare")
	var reached := 0
	var homes := 0
	for building: Node in s.get("buildings"):
		if not building.has_method("door_point") or building == store:
			continue
		homes += 1
		var door: Vector3 = building.call("door_point")
		if terrain.call("path_at", door.x, door.z) > 0.8:
			reached += 1
	check(homes > 0 and reached == homes, "a path reaches every door (%d of %d)" % [reached, homes])
	var pieces: Array = main.get("_yard_pieces")
	check(not pieces.is_empty(), "the paths have yard details")
	for piece: Node3D in pieces:
		check(piece.find_children("*", "CollisionObject3D", true, false).is_empty(), "no obstacles")
	terrain.emit_signal("reshaped", Rect2(-10000, -10000, 20000, 20000))
	check(pieces.is_empty(), "reshaping the yard removes the decoration")


func test_painted_cloth_keeps_its_painted_colours() -> void:
	var m := VillagerModel.new()
	add(m)
	await tree.process_frame
	var cloth: StandardMaterial3D = m._cloth_material
	if cloth.albedo_texture == null:
		check(cloth.albedo_color.is_equal_approx(VillagerModel.CLOTH), "plain cloth takes the bible colour")
		return
	check(cloth.albedo_color.r > 0.85 and cloth.albedo_color.g > 0.8,
		"painted cloth is barely tinted, not halved (%s)" % cloth.albedo_color)
	m.set_charred()
	check(cloth.albedo_color.r < 0.5, "but a burnt body's cloth still goes dark (%s)" % cloth.albedo_color)
