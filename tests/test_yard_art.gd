extends TestCase


func test_fighters_have_the_five_moves() -> void:
	for path in [Assets.VILLAGER, Assets.CHAMPION, Assets.CHAMPION_DREAD]:
		var model := Assets.instance_or_null(path)
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for clip in ["guard", "strike_2", "hit", "dodge", "startled"]:
			var anim := player.get_animation(clip)
			check(anim != null and anim.get_track_count() >= 15, "full pose for " + clip)
			check((anim.loop_mode != Animation.LOOP_NONE) == (clip == "guard"), "only guard loops")
		model.free()


func test_fright_then_recovery() -> void:
	var actor := VillagerModel.new()
	add(actor)
	actor.flinch()
	actor._process(0.01)
	check(actor._anim.current_animation == "startled", "startled on fright")
	actor._process(0.81)
	check(actor._anim.current_animation != "startled", "back to normal")


func test_real_piles_grow_in_courses() -> void:
	for path in [Assets.PILE_STONE, Assets.PILE_WOOD]:
		var pile := Assets.instance_or_null(path)
		for count in [1, 2, 3, 4, 1]:
			ConstructionSite.show_pile_stages(pile, float(count) / 4.0)
			for k in range(1, 5):
				check((pile.get_node("stage_%d" % k) as Node3D).visible == (k <= count), "layers follow supply")
			check(pile.scale == Vector3.ONE, "the texture stays at full size")
		pile.free()


func test_loads_and_yard_props_have_maps() -> void:
	for path in [Assets.CARRY_FOOD, Assets.CARRY_STONE, Assets.CARRY_WOOD, Assets.YARD_CLUMP, Assets.PATH_EDGE]:
		var prop := Assets.instance_or_null(path)
		var mesh := prop.find_child("*", true, false) as MeshInstance3D
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		check(mat.albedo_texture != null and mat.normal_texture != null and mat.ao_texture != null, "mapped surface " + path)
		prop.free()
