extends TestCase
## Regression checks for the WI-77 emitter budget and WI-78 source maps.


func test_surge_instances_age_independently() -> void:
	var scene: PackedScene = load("res://assets/effects/island_surge.tscn")
	var first := add(scene.instantiate())
	var second := add(scene.instantiate())
	var count := 0
	for part: CPUParticles3D in first.find_children("*", "CPUParticles3D", true, false):
		count += part.amount
		check(part.one_shot, "%s must stop" % part.name)
		check(part.lifetime * (2.0 - part.explosiveness) < 2.5, "%s outlasts the coast effect" % part.name)
	check(count > 0 and count < 40, "The coast creates several surges per second")
	var player := first.get_node("AnimationPlayer") as AnimationPlayer
	player.seek(0.75, true)
	var wave := first.get_node("Whitewater") as MeshInstance3D
	var other := second.get_node("Whitewater") as MeshInstance3D
	var material := wave.get_active_material(0) as ShaderMaterial
	check(material != other.get_active_material(0), "Surges must not reset one another")
	check_near(float(material.get_shader_parameter("age")), 0.75, 0.01, "Crest age")


func test_source_images_preserve_channels() -> void:
	var directories: Array[String] = ["res://assets"]
	while not directories.is_empty():
		var path: String = directories.pop_back()
		for child in DirAccess.get_directories_at(path):
			directories.append(path.path_join(child))
		for file in DirAccess.get_files_at(path):
			var full := path.path_join(file)
			var ext := file.get_extension().to_lower()
			if ext in ["jpg", "jpeg"]:
				check(file.get_basename().ends_with("_albedo"), "Lossy data map at " + full)
			if ext != "png":
				continue
			var source := FileAccess.open(full, FileAccess.READ)
			source.big_endian = true
			source.seek(16)
			var width := source.get_32()
			var height := source.get_32()
			var bits := source.get_8()
			var kind := source.get_8()
			check(kind != 3 and bits >= 8, "Reduced PNG at " + full)
			if path.begins_with("res://assets/models/"):
				if full in ["res://assets/models/materials/crab_shell_albedo.png", "res://assets/models/materials/crab_shell_normal.png", "res://assets/models/materials/crab_shell_orm.png"]:
					check(width == 256 and height == 256, "WI-81 shore crab map size")
					continue
				check(width == height and width in [1024, 2048, 4096], "Model map size at " + full)


func test_island_slots_and_floor_markers() -> void:
	for suffix: String in ["", "_good"]:
		var yard := add((load("res://assets/models/buildings/graveyard%s.glb" % suffix) as PackedScene).instantiate())
		var hut := yard.find_child("ossuary", true, false)
		check(hut != null and hut.find_child("roof", true, false) != null, "Ossuary roof")
		for i in 16:
			var plot := yard.find_child("plot_%d" % i, true, false) as Node3D
			check(plot is Marker3D and absf(plot.position.x) <= 4.2 and plot.position.z >= -2.0 and plot.position.z <= 3.41, "Plot %d" % i)
		var boat := add((load("res://assets/models/boats/war_canoe%s.glb" % suffix) as PackedScene).instantiate())
		check(boat.find_child("pennant", true, false) is MeshInstance3D, "Independent pennant")
	for key: String in ["boats/hull_stages", "props/drying_rack"]:
		var model := add((load("res://assets/models/%s.glb" % key) as PackedScene).instantiate())
		for i in 4:
			var part := ("stage_" if key.begins_with("boats") else "fish_") + str(i)
			check(model.find_child(part, true, false) != null, part)


func test_wildlife_and_trade_animation_slots() -> void:
	var clips := {
		"animals/wolf": "idle walk run strike howl held dead",
		"animals/fox": "idle walk run pounce sleep held dead",
		"animals/rabbit": "idle graze hop run held dead",
		"animals/seal": "bask flop swim bark held dead",
		"villagers/villager": "paddle cast_net haul_net adze sneak throw_spear forage tend sit wash eat call"
	}
	for key: String in clips:
		var model := add((load("res://assets/models/%s.glb" % key) as PackedScene).instantiate())
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for clip: String in clips[key].split(" "):
			check(player != null and player.has_animation(clip), "%s • %s" % [key, clip])
	for key: String in ["animals/crab", "miracles/rat"]:
		var model := add((load("res://assets/models/%s.glb" % key) as PackedScene).instantiate())
		check(model.find_children("*", "MeshInstance3D", true, false).size() == 1, key)


func test_new_effect_budgets_and_wave_release() -> void:
	var budgets := {"grave_wisps":12, "fish_shoal":40, "net_cast":30, "tidal_wave":200, "locusts":250, "rats":40, "night_terror":120, "call_of_the_wild":120}
	for key: String in budgets:
		var effect := add((load("res://assets/effects/%s.tscn" % key) as PackedScene).instantiate())
		var count := 0
		if effect is CPUParticles3D:
			count += effect.amount
		for emitter: CPUParticles3D in effect.find_children("*", "CPUParticles3D", true, false):
			count += emitter.amount
			emitter.emitting = false
		check(count > 0 and count < budgets[key], key)
		if key == "tidal_wave":
			effect.call("_process", 2.1)
			var wall: MeshInstance3D
			for child: Node in effect.get_children():
				if child is MeshInstance3D:
					wall = child
			check(wall != null and not wall.visible, "The breaker subsides when emission stops")
