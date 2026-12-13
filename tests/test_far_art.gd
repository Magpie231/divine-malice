extends TestCase


func test_rows_follow_the_season_and_fire() -> void:
	var field := Field.new()
	add(field)
	await tree.process_frame
	field.show_season(Seasons.Season.HARVEST)
	for part in [field._crops, field._ripe, field._stubble, field.find_child("Soil", true, false)]:
		var one := part.get_node("Lod1") as MeshInstance3D
		var two := part.get_node("Lod2") as MeshInstance3D
		check(one.visibility_range_end == two.visibility_range_begin, "the ranges meet")
		check(two.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no far shadow")
	check(field._ripe.get_node("Lod2").is_visible_in_tree(), "ripe from afar")
	field.show_season(Seasons.Season.HUNGRY)
	check(field._stubble.get_node("Lod1").is_visible_in_tree(), "only stubble remains")
	check(not field._ripe.get_node("Lod2").is_visible_in_tree(), "no ripe heads")
	field.burn_out()
	check(not field._stubble.get_node("Lod1").is_visible_in_tree(), "fire takes the stubble")


func test_broadleaf_changes_both_far_crowns() -> void:
	var plant := TreeProp.new()
	plant.kind = TreeProp.Kind.BROADLEAF
	add(plant)
	await tree.process_frame
	for dry in [true, false]:
		plant.set_dry(dry)
		for level in [Lod.STAGE1, Lod.STAGE2]:
			var stage := Lod.stage(plant._visual, level)
			check(stage.scene_file_path.contains("_dry_") == dry, "crown follows the season")


func test_far_storeys_follow_a_raise() -> void:
	var block := Tenement.new()
	block._visual = Tenement.make_visual(1)
	block.add_child(block._visual)
	Lod.apply(block)
	block.raising = true
	block.raise_progress = 0.5
	block._place_storeys()
	for level in [Lod.STAGE1, Lod.STAGE2]:
		var stage := Lod.stage(block, level)
		var rising := stage.find_child("storey_1", true, false) as Node3D
		check(rising.visible and rising.scale.y == 0.5, "second storey half raised")
		check(not stage.find_child("storey_2", true, false).visible, "third storey hidden")
		check_near(stage.find_child("roof", true, false).position.y, block._visual.find_child("roof", true, false).position.y, 0.01, "roof follows the rise")
	block.free()


func test_unfinished_monument_keeps_one_stage() -> void:
	var monument := Monument.new()
	monument.stage = 2
	monument.add_child(Monument.make_visual(2))
	Lod.apply(monument)
	for level in [Lod.STAGE1, Lod.STAGE2]:
		var stage := Lod.stage(monument, level)
		for k in 6:
			check(stage.find_child("stage_%d" % k, true, false).visible == (k == 2), "only the built stage")
	monument.free()
