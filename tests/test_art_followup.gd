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

