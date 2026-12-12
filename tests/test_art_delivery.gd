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
				check(width == height and width in [1024, 2048, 4096], "Model map size at " + full)
