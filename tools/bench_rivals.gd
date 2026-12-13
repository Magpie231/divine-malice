## How the good gods grow when left alone: runs a new game hands-off and
## prints every good village's people, buildings, defenders and raids
## every two game minutes.
##   godot --headless --path . -s tools/bench_rivals.gd -- [minutes] [speed] [--detail]
## --detail adds each village's belief, stock, jobs, open sites (and what
## they still want) and the grown trees near its store.
extends SceneTree

var main: Node
var minutes := 30.0
var clock := 0.0
var next_report := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		minutes = float(args[0])
	var speed := 8.0 if args.size() < 2 else float(args[1])
	Engine.time_scale = speed
	Engine.max_physics_steps_per_frame = 64
	main = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	root.add_child(main)


func _process(delta: float) -> bool:
	clock += delta
	if clock >= next_report:
		next_report += 120.0
		_report()
	return clock >= minutes * 60.0


func _report() -> void:
	var line := "%5.1f min" % (clock / 60.0)
	var player = main.get("settlement")
	if player:
		line += " | you %d" % player.call("living_count")
	for god in main.get("good_gods"):
		if not is_instance_valid(god):
			continue
		var village = god.get("settlement")
		if village == null or not is_instance_valid(village):
			continue
		var built := 0
		for b in village.get("buildings"):
			if is_instance_valid(b):
				built += 1
		var sites := 0
		for s in village.get("sites"):
			if is_instance_valid(s):
				sites += 1
		line += " | %s%s %d ppl %d bld +%d site %d def %d raids" % [
			village.get("village_name"), "*" if village.get("is_converted") else "",
			village.call("living_count"), built, sites, god.call("defenders").size(), god.get("raids_sent")]
	print(line)
	if "--detail" in OS.get_cmdline_user_args():
		for god in main.get("good_gods"):
			var village = god.get("settlement")
			if village == null or not is_instance_valid(village):
				continue
			var jobs := {}
			for v in village.get("villagers"):
				if v.call("is_alive"):
					var key: String = load("res://scripts/sim/jobs.gd").Job.keys()[v.get("job")]
					jobs[key] = int(jobs.get(key, 0)) + 1
			var want := []
			for s in village.get("sites"):
				if is_instance_valid(s):
					want.append("%s(w%d s%d)" % [load("res://scripts/buildings/building_defs.gd").Kind.keys()[s.get("kind")], s.call("missing", "wood"), s.call("missing", "stone")])
			var store = village.get("storehouse")
			var near := [0, 0, 0]
			if store:
				for t in root.get_tree().get_nodes_in_group("trees"):
					if not t.call("is_grown"):
						continue
					var d: float = Vector2(t.global_position.x - store.global_position.x, t.global_position.z - store.global_position.z).length()
					for k: int in 3:
						if d < [40.0, 70.0, 100.0][k]:
							near[k] += 1
			var states := {}
			for v in village.get("villagers"):
				if v.call("is_alive") and v.get("job") == 4:
					pass
			print("    %s belief %d stock %s | %s | %s | trees <40/70/100 m %s" % [village.get("village_name"), int(village.get("belief")), village.get("stock"), jobs, want, near])
