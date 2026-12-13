extends TestCase


func test_island_event_slots() -> void:
	for path in [Assets.WRECK, Assets.PLAGUE_SHIP, Assets.TRADER_CANOE]:
		var model := add(Assets.instance_or_null(path))
		check(model != null and model.find_children("*", "MeshInstance3D", true, false).size() > 0, path)
	var sky := Assets.texture_or_null(Assets.COMET_TEXTURE)
	check(sky != null and sky.get_size() == Vector2(1024, 256), "Comet texture")


func test_avatar_cracks_and_clips() -> void:
	var made := Effects.avatar_body()
	var model: Node3D = made.body
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for clip in ["idle", "walk", "rise", "stomp", "roar", "dissolve", "grab"]:
		check(player.has_animation(clip), clip)
		if player.has_animation(clip):
			var anim := player.get_animation(clip)
			check((anim.loop_mode == Animation.LOOP_LINEAR) == (clip in ["walk", "idle"]), clip + " loop")
			if clip == "stomp":
				check_near(anim.length, Avatar.STOMP_LENGTH, .001, clip)
			if clip == "walk":
				check_near(anim.length, 2.2, .001, clip)
	check(not made.materials.is_empty(), "Avatar has materials")
	for m: ShaderMaterial in made.materials:
		for feature in ["has_skin", "has_normal", "has_roughness", "has_ao", "has_veins"]:
			check(m.get_shader_parameter(feature) == true, feature)
	model.free()


func test_dread_champion_keeps_the_clips() -> void:
	var living := add(Assets.instance_or_null(Assets.CHAMPION))
	var dead := add(Assets.instance_or_null(Assets.CHAMPION_DREAD))
	var first := living.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var second := dead.find_child("AnimationPlayer", true, false) as AnimationPlayer
	check(first.get_animation_list() == second.get_animation_list(), "Champion clip parity")


func test_particle_budgets() -> void:
	var limits := {Assets.FX_DREAD_AURA: 40, Assets.FX_AVATAR_RISE: 200,
			Assets.FX_AVATAR_STOMP: 60, Assets.FX_AVATAR_DISSOLVE: 200}
	for path in limits:
		var effect := add(Assets.instance_or_null(path))
		var total := 0
		for part: CPUParticles3D in effect.find_children("*", "CPUParticles3D", true, false):
			total += part.amount
			check(part.one_shot == (path != Assets.FX_DREAD_AURA), part.name)
			if path == Assets.FX_DREAD_AURA:
				check(not part.local_coords and part.lifetime <= 1.0, "Trail clears before free")
			if part.name in [&"RollingAsh", &"GatheredSouls"]:
				check(part.emission_shape == CPUParticles3D.EMISSION_SHAPE_RING, "Radial emission")
		check(total > 0 and total < limits[path], path)


func test_painted_top_bar_slots() -> void:
	for key in ResourceIcons.NAMES:
		var icon := ResourceIcons.icon(key)
		check(icon.resource_path == ResourceIcons.DIR + String(key) + ".png", key)
		check(icon.get_size() == Vector2(256, 256), key)
