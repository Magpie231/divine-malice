extends TestCase
## Saving and loading: a whole game captured, written, read back and rebuilt
## comes out the same, and the settings file keeps the player's choices.

# Loaded at runtime: SaveGame uses autoloads, which -s scripts compile without.
var SaveGameScript: GDScript = load("res://scripts/sim/save_game.gd")
var SettingsScript: GDScript = load("res://scripts/sim/settings.gd")
var TerrainScript: GDScript = load("res://scripts/world/terrain.gd")


func _start_game() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	add(main)
	return main


## What should survive a save, reduced to comparable values. Ids are left
## out: they are renumbered on every capture.
func _summary(data: Dictionary) -> Dictionary:
	var out := {
		"trees": data.trees.size(),
		"boulders": data.boulders.size(),
		"graves": data.graves.size(),
		"fires": data.fire.size(),
		"miasmas": data.plague.miasmas.size(),
		"curses": data.get("curses", []).map(func(c: Dictionary) -> String: return "%d %d" % [c.kind, roundi(c.time / 10.0)]),
		"heights": hash(data.terrain.heights),
	}
	for k: int in data.villages.size():
		var village: Dictionary = data.villages[k]
		var alive := 0
		var sick := 0
		var undead := 0
		var jobs := {}
		for p: Dictionary in village.people:
			if not p.alive:
				continue
			alive += 1
			if p.health == 2:
				sick += 1
			if p.undead:
				undead += 1
			var trade := "%d/%d" % [p.job, p.get("arms", 0)]
			jobs[trade] = jobs.get(trade, 0) + 1
		var champions: Array = []
		for p: Dictionary in village.people:
			if p.alive and p.get("champion", false):
				champions.append("%s %d" % [p.name, p.get("champion_wounds", 0)])
		out["champions %d" % k] = champions
		var prophets: Array = []
		for p: Dictionary in village.people:
			if p.get("prophet", 0) > 0:
				prophets.append("%s %d" % [p.name, p.prophet])
		out["prophets %d" % k] = prophets
		var types := {}
		for b: Dictionary in village.buildings:
			types[b.type] = types.get(b.type, 0) + 1
		out["village %d" % k] = "%s good %s alive %d sick %d undead %d jobs %s buildings %s sites %d stock %s belief %d" % [
			village.name, village.good, alive, sick, undead, jobs, types, village.sites.size(), village.stock, int(village.belief)]
	return out


func test_round_trip_rebuilds_the_same_world() -> void:
	var main := _start_game()
	await physics_frames(30)
	var home: Settlement = main.settlement
	# Make the world interesting: a burning house, a plague case, a death,
	# a planned building and a raised corpse.
	main.find_child("FireSystem", true, false).ignite(home.houses()[0])
	main.find_child("Pestilence", true, false).infect(home.villagers[2])
	home.villagers[3].die("splat")
	home.place_site(BuildingDefs.Kind.HOUSE, home.storehouse.global_position + Vector3(0, 0, 30))
	home.villagers[4].die("splat")
	var curse_script: GDScript = load("res://scripts/miracles/curse.gd")
	curse_script.lay(0, home.houses()[1], 200.0)
	curse_script.lay(1, home.villagers[5], 100.0)
	var archery: Node3D = home.build_now(BuildingDefs.Kind.RANGE, home.storehouse.global_position + Vector3(-30, 0, -10))
	var archers := 0
	for v in home.villagers:
		if archers == 0 and v.is_alive() and not v.female and not v.is_child and home.villagers.find(v) not in [2, 3, 4, 5, 6]:
			if Jobs.give_order(v, archery, archery.global_position) == Jobs.Job.SOLDIER:
				archers += 1
	check(archers == 1, "an archer is trained")
	var brazier: Node3D = home.build_now(BuildingDefs.Kind.BRAZIER, home.storehouse.global_position + Vector3(-30, 0, 12))
	var torcher: Villager = home.spawn_villager(brazier.global_position + Vector3(4, 0, 4), Jobs.Job.NONE, "Torcher", false, 0)
	torcher.set_job(Jobs.Job.SOLDIER, brazier.global_position, brazier)  # Past the army's cap: it's a test.
	var torches := 1 if torcher.arms == Jobs.Arms.TORCH else 0
	check(torches == 1, "and a torchbearer")
	var prophet_script: GDScript = load("res://scripts/sim/prophet.gd")
	check(prophet_script.anoint(home.villagers[6], false) != null, "a prophet is anointed")
	check(prophet_script.anoint(main.rival.villagers[0], true) != null, "and the good god's")
	var store := home.storehouse.global_position
	home.build_now(BuildingDefs.Kind.PIT, store + Vector3(30, 0, -12))
	home.build_now(BuildingDefs.Kind.ARENA, store + Vector3(30, 0, 14))
	var champ: Villager = home.spawn_villager(store + Vector3(8, 0, 8), Jobs.Job.NONE, "Champ", false, 0)
	champ.make_champion()
	champ.champion_wounds = 1
	check(champ.champion and champ.job == Jobs.Job.SOLDIER, "a champion walks out of the arena")
	await physics_frames(5)

	var before: Dictionary = SaveGameScript.capture(main)
	check(SaveGameScript.write("test_round_trip", before) == OK, "the save is written")
	var read: Dictionary = SaveGameScript.read("test_round_trip")
	check(not read.is_empty(), "the save reads back")
	check(_summary(read) == _summary(before), "the file holds what was captured")

	main.queue_free()
	await tree.process_frame
	SaveGameScript.pending = read
	TerrainScript.pending_load = read.terrain
	var loaded := _start_game()
	# Fires keep spreading while the loaded world runs its first frame; hold
	# them still until the world has been compared with the save.
	var fires: Node = loaded.find_child("FireSystem", true, false)
	fires.set_physics_process(false)
	var woods: Node = loaded.find_child("Woodland", true, false)
	if woods:
		woods.set_physics_process(false)  # Rain may be sprouting saplings.
	await tree.process_frame
	check(SaveGameScript.pending.is_empty(), "the pending save is consumed")
	check(TerrainScript.pending_load.is_empty(), "the pending terrain is consumed")
	check(loaded.rival != null and loaded.rival.good, "the rival village is rebuilt")
	var after: Dictionary = SaveGameScript.capture(loaded)
	var a := _summary(before)
	var b := _summary(after)
	for key: String in a:
		check(str(a[key]) == str(b[key]), "%s comes back the same\n            saved:  %s\n            loaded: %s" % [key, a[key], b[key]])
	check(after.game.elapsed >= before.game.elapsed, "the clock carries on from the save")
	fires.set_physics_process(true)
	if woods:
		woods.set_physics_process(true)

	# The loaded world keeps running.
	await physics_frames(60)
	check(loaded.settlement.living_count() > 0, "the loaded village lives on")
	DirAccess.remove_absolute(SaveGameScript.path_for("test_round_trip"))


func test_a_save_from_another_version_is_refused() -> void:
	var data := {"version": SaveGameScript.VERSION + 1, "meta": {}}
	var file := FileAccess.open_compressed(SaveGameScript.path_for("test_old"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	file.store_var(data)
	file.close()
	check(SaveGameScript.read("test_old").is_empty(), "a save from another version doesn't load")
	check(SaveGameScript.read("test_missing").is_empty(), "a missing save doesn't load")
	DirAccess.remove_absolute(SaveGameScript.path_for("test_old"))


func test_settings_keep_the_players_choices() -> void:
	SettingsScript.ensure_buses()
	var old_music: float = SettingsScript.get_value("music")
	SettingsScript.set_value("music", 0.25)
	check(AudioServer.get_bus_index(&"Music") >= 0, "a music bus exists")
	check_near(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))), 0.25, 0.01, "the music bus takes the volume")
	var config := ConfigFile.new()
	check(config.load(SettingsScript.PATH) == OK, "the settings file is written")
	check_near(float(config.get_value("options", "music", -1.0)), 0.25, 0.001, "the file keeps the music volume")
	SettingsScript.set_value("music", old_music)
