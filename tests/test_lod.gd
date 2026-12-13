extends TestCase
## Levels of detail (the LOD pass): buildings and trees swap to simpler
## stages of themselves as the camera pulls away, the stages show the damage
## the model shows, and villagers far off step their clips.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 48
	terrain.cell_size = 2.0
	terrain.verts_per_side = 49
	terrain.half_extent = 48.0
	terrain.heights.resize(49 * 49)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, 0))
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
	return {"settlement": settlement}


func _meshes(node: Node) -> Array:
	return node.find_children("*", "MeshInstance3D", true, false)


func _triangles(meshes: Array) -> int:
	var n := 0
	for mi: MeshInstance3D in meshes:
		for s: int in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var idx = arrays[Mesh.ARRAY_INDEX]
			n += ((idx as PackedInt32Array).size() if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n


func _stage_roof_shown(house: Node3D, stage: String) -> bool:
	var root := house.get_node_or_null(stage)
	for mi: MeshInstance3D in _meshes(root):
		if String(mi.name).begins_with("roof") and mi.visible:
			return true
	return false


func test_a_house_has_two_far_stages_by_distance() -> void:
	var w := _world()
	var house: Node3D = (w.settlement as Settlement).build_house(Vector3(10, 5, 0))
	await tree.process_frame
	await tree.process_frame
	check(Lod.has_stages(house), "a house has its two far stages")
	var near := Lod.full_meshes(house)
	check(not near.is_empty(), "and its full model")
	for mi in near:
		check_near(mi.visibility_range_end, Balance.LOD_NEAR, 0.01, "the full model is hidden beyond LOD_NEAR")
	var one := Lod.stage(house, Lod.STAGE1)
	var two := Lod.stage(house, Lod.STAGE2)
	for mi: MeshInstance3D in _meshes(one):
		check_near(mi.visibility_range_begin, Balance.LOD_NEAR, 0.01, "LOD1 starts where the model stops")
		check_near(mi.visibility_range_end, Balance.LOD_FAR, 0.01, "and gives way at LOD_FAR")
	for mi: MeshInstance3D in _meshes(two):
		check_near(mi.visibility_range_begin, Balance.LOD_FAR, 0.01, "LOD2 starts at LOD_FAR")
		check(mi.visibility_range_end == 0.0, "and is shown however far off")
		check(mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "and casts no shadow")
	var full := _triangles(near)
	var first := _triangles(_meshes(one))
	var second := _triangles(_meshes(two))
	check(first > 0 and first < full, "LOD1 is simpler than the model (%d of %d)" % [first, full])
	check(second > 0 and second < first, "LOD2 simpler still (%d)" % second)
	check(_meshes(one).size() <= 2 and _meshes(two).size() <= 2, "each stage draws at most walls and a roof")


func test_houses_of_one_look_share_their_stages() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var a: Node3D = s.build_house(Vector3(10, 5, 0))
	var b: Node3D = s.build_house(Vector3(10, 5, 0))  # The same spot: the same variant.
	await tree.process_frame
	await tree.process_frame
	var mesh_a: Mesh = (_meshes(Lod.stage(a, Lod.STAGE1))[0] as MeshInstance3D).mesh
	var mesh_b: Mesh = (_meshes(Lod.stage(b, Lod.STAGE1))[0] as MeshInstance3D).mesh
	check(mesh_a == mesh_b, "two copies of one look share one LOD1 mesh")


func test_the_stages_are_not_the_building() -> void:
	var w := _world()
	var house: Node3D = (w.settlement as Settlement).build_house(Vector3(10, 5, 0))
	await tree.process_frame
	await tree.process_frame
	var structure := Structure.of(house)
	for part in structure.roof_parts():
		check(not Lod._in_stage(part), "a stage's roof is not one of the roofs that fall")
	for mi in structure._meshes():
		check(not Lod._in_stage(mi), "and the damage shader leaves the stages alone")


func test_a_fallen_roof_and_fire_show_from_afar() -> void:
	var w := _world()
	var house: Node3D = (w.settlement as Settlement).build_house(Vector3(10, 5, 0))
	await tree.process_frame
	await tree.process_frame
	var structure := Structure.of(house)
	check(_stage_roof_shown(house, Lod.STAGE2), "the far roof is up")
	structure.set_burn(Balance.ROOF_FALLS_BURNT + 0.05, true)
	check(not structure.has_roof(), "fire brings the roof down")
	check(not _stage_roof_shown(house, Lod.STAGE1) and not _stage_roof_shown(house, Lod.STAGE2), "and the far stages lose theirs")
	var walls: MeshInstance3D = Lod.stage(house, Lod.STAGE2).get_node("walls")
	check(walls.material_override != null, "the far walls are blackened")
	structure.set_burn(0.0, false)
	structure.repair(1.0)
	check(structure.has_roof() and _stage_roof_shown(house, Lod.STAGE2), "mended whole, the far roof is back")
	check(walls.material_override == null, "and the soot is gone")


func test_with_lod_off_nothing_changes() -> void:
	Lod.enabled = false
	var w := _world()
	var house: Node3D = (w.settlement as Settlement).build_house(Vector3(10, 5, 0))
	await tree.process_frame
	await tree.process_frame
	Lod.enabled = true
	check(not Lod.has_stages(house), "with Lod off a house has no stages")
	for mi in Lod.full_meshes(house):
		check(mi.visibility_range_end == 0.0, "and its model shows at every distance")


func test_a_tree_has_stages_and_loses_its_far_crown_to_fire() -> void:
	var w := _world()
	var t := TreeProp.new()
	t.kind = TreeProp.Kind.BROADLEAF
	add(t)
	t.global_position = Vector3(0, 5, 10)
	await tree.process_frame
	var model: Node3D = t._visual
	check(Lod.has_stages(model), "a tree has its far stages")
	check(_stage_roof_shown(model, Lod.STAGE1), "with a crown")
	t.burn_out()
	check(not _stage_roof_shown(model, Lod.STAGE1) and not _stage_roof_shown(model, Lod.STAGE2), "burnt, its far crowns are gone too")


func test_the_shapes_stay_where_the_model_is() -> void:
	var w := _world()
	var house: Node3D = (w.settlement as Settlement).build_house(Vector3(10, 5, 0))
	await tree.process_frame
	await tree.process_frame
	var full := AABB()
	var first := true
	for mi in Lod.full_meshes(house):
		var box: AABB = Lod._relative(house, mi) * mi.mesh.get_aabb()
		full = box if first else full.merge(box)
		first = false
	for stage: String in [Lod.STAGE1, Lod.STAGE2]:
		for mi: MeshInstance3D in _meshes(Lod.stage(house, stage)):
			var box := mi.mesh.get_aabb()
			check(full.grow(0.6).encloses(box), "%s %s stays inside the model's bounds" % [stage, mi.name])


func test_a_far_villager_steps_its_clips_and_drops_its_shadow() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var v := s.spawn_villager(Vector3(0, 5, 0), Jobs.Job.NONE, "Faraway", false, 0)
	v.set_physics_process(false)
	var camera := Camera3D.new()
	add(camera)
	camera.current = true
	camera.global_position = Vector3(0, 30, 20)
	await tree.process_frame
	var model = v._model
	model._update_lod()
	check(model._anim_stride == 1, "close up, every frame")
	camera.global_position = Vector3(0, 30, Balance.LOD_FAR + 40.0)
	model._update_lod()
	check(model._anim_stride == Balance.VILLAGER_ANIM_STRIDE * 2, "far off, every few frames")
	if model._anim:
		check(model._anim.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL, "moved on by hand")
		for node in model._custom.find_children("*", "GeometryInstance3D", true, false):
			check((node as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "with no shadow")
	camera.global_position = Vector3(0, 30, 20)
	model._update_lod()
	check(model._anim_stride == 1, "and back to every frame when the camera comes close")
