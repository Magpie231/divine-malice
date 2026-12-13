## Regression checks for Claude's gameplay-camera and sound review.
extends TestCase


func test_dynamic_model_parts_arrive_with_the_art() -> void:
	for slot: String in [Assets.BOAT, Assets.BOAT_GOOD]:
		var boat := add((load(slot) as PackedScene).instantiate())
		check(boat.find_child("pennant", true, false) is MeshInstance3D, slot)
	var lodge := add((load("res://assets/models/buildings/hunting_lodge.glb") as PackedScene).instantiate())
	for i in 6:
		check(lodge.find_child("meat_%d" % i, true, false) is MeshInstance3D, "Rack strip %d" % i)
	var swarm := add((load("res://assets/effects/locusts.tscn") as PackedScene).instantiate())
	var core := swarm.get_node_or_null("Core") as CPUParticles3D
	check(core != null and not core.local_coords and core.amount > 0, "Visible drifting core")


func test_animal_materials_and_read_sizes() -> void:
	for animal: String in ["wolf", "fox", "seal", "rabbit"]:
		var model := add((load("res://assets/models/animals/%s.glb" % animal) as PackedScene).instantiate())
		var chest := model.find_child("Chest", true, false) as MeshInstance3D
		var found := false
		if chest:
			for i in chest.mesh.get_surface_count():
				var m := chest.get_active_material(i) as StandardMaterial3D
				if m and m.albedo_texture and m.albedo_texture.resource_path.ends_with(animal + "_coat_albedo.png"):
					found = m.normal_enabled and m.ao_enabled and m.albedo_texture.get_width() == 1024
		check(found, animal + " has its own coat, normal and occlusion")
	var crab := CrabBeach.crab_mesh()
	check_near(crab.get_aabb().size.x, 0.4, 0.025, "Crab at game size")


func test_wi26_additions_load_from_slots() -> void:
	var sound: Node = tree.root.get_node("Sound")
	for cue: String in [
		"arena_cheer", "smack", "flick", "point",
		"monument_stage", "immure", "spy_caught", "poison",
		"season_turn", "scroll", "title", "prison_gate",
		"island_rise", "island_sink", "ossuary", "wolf_howl",
		"wolf_snarl", "fox_bark", "seal_bark", "rabbit_squeal",
		"crab_scuttle", "net_cast", "capsize", "launch",
		"paddle_loop", "spear_throw", "call_home", "tidal_wave",
		"locusts_loop", "rats_loop", "night_terror", "god_howl",
	]:
		var stream := sound.stream(StringName(cue)) as AudioStreamOggVorbis
		check(stream != null and stream.resource_path.ends_with("/%s.ogg" % cue), cue)
		if stream:
			check(stream.loop == cue.ends_with("_loop"), "Loop mode for " + cue)



func test_blessed_boats_have_baked_pennants() -> void:
	for slot: String in [Assets.BOAT, Assets.BOAT_GOOD]:
		var boat := add((load(slot) as PackedScene).instantiate())
		var flag := boat.find_child("pennant", true, false) as MeshInstance3D
		if not flag:
			check(false, slot + " missing pennant")
			continue
		var cloth := 0
		for i in flag.mesh.get_surface_count():
			var m := flag.get_active_material(i) as StandardMaterial3D
			check(m != null and m.normal_enabled and m.ao_enabled and m.normal_texture != null
					and m.ao_texture != null, slot + " baked pennant surface " + str(i))
			if m and m.normal_texture and m.normal_texture.resource_path.ends_with("pennant_normal.png"):
				cloth += 1
				check(m.ao_texture != null and m.ao_texture.resource_path.ends_with("pennant_orm.png"),
						slot + " cloth occlusion")
		check(cloth == 3, slot + " dye, stitching and seam")


func test_plead_loops_on_the_villager() -> void:
	var model := add((load(Assets.VILLAGER) as PackedScene).instantiate())
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not player or not player.has_animation("plead"):
		check(false, "Missing petition clip")
		return
	var clip := player.get_animation("plead")
	check(clip.loop_mode == Animation.LOOP_LINEAR, "Pleading repeats")
	check_near(clip.length, 2.0, 0.001, "Pleading duration")
	var moving := 0
	for i in clip.get_track_count():
		if clip.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var start := clip.rotation_track_interpolate(i, 0.0)
		var end := clip.rotation_track_interpolate(i, clip.length - 0.001)
		check(start.angle_to(end) < 0.02, str(clip.track_get_path(i)) + " loop seam")
		if start.angle_to(clip.rotation_track_interpolate(i, 1.0)) > 0.08:
			moving += 1
	check(moving >= 6, "Head, spine and both arms move through the plea")
