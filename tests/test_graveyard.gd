extends TestCase
## The graveyard (roadmap 77): gravediggers carry the dead in and bury them
## in rows, the graves stay, a full yard is dug over into the ossuary, and
## the morticians rob it when nobody fresh is lying about.

var SaveGameScript: GDScript = load("res://scripts/sim/save_game.gd")
var TerrainScript: GDScript = load("res://scripts/world/terrain.gd")


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 96
	terrain.cell_size = 2.0
	terrain.verts_per_side = 97
	terrain.half_extent = 96.0
	terrain.heights.resize(97 * 97)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	player.build_storehouse(Vector3(-40, 5, 0))
	return {"terrain": terrain, "player": player}


func _corpse(s: Settlement, at: Vector3, who := "Corpse") -> Villager:
	var v := s.spawn_villager(at, Jobs.Job.NONE, who)
	v.set_physics_process(false)
	v.die("starved")
	v.freeze = true
	v.linear_velocity = Vector3.ZERO
	v.dead_for = Balance.BURY_DELAY + 1.0
	return v


func _digger(s: Settlement, yard: Graveyard, at: Vector3) -> Villager:
	var v := s.spawn_villager(at, Jobs.Job.NONE, "Digger")
	v.hunger = -1000.0
	v.set_physics_process(false)
	v.set_job(Jobs.Job.GRAVEDIGGER, yard.global_position, yard)
	return v


func test_a_gravedigger_carries_the_dead_in_and_buries_them_in_a_row() -> void:
	var w := _world()
	var s: Settlement = w.player
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.GRAVEYARD), "the graveyard is in the build menu")
	var yard := s.build_now(BuildingDefs.Kind.GRAVEYARD, Vector3(-20, 5, -20)) as Graveyard
	await tree.process_frame
	check(Settlement.building_word(yard) == "graveyard", "it has a name for the feed")
	check(Jobs.job_for(yard, yard.global_position, false, w.terrain) == Jobs.Job.GRAVEDIGGER, "dropped on it, a follower becomes a gravedigger")
	var body := _corpse(s, Vector3(-5, 5, -10), "Adaeze")
	var digger := _digger(s, yard, Vector3(-18, 5, -14))
	await tree.process_frame
	check(yard.has_digger(), "the graveyard has its gravedigger")
	var carried := false
	var t := 0.0
	while t < 120.0 and yard.grave_count() == 0:
		digger.tick(0.1)
		carried = carried or digger.carrying == "body"
		t += 0.1
	await tree.process_frame
	check(carried, "the gravedigger carried the body in")
	check(not is_instance_valid(body), "the body is gone from where it lay")
	var graves := yard.graves()
	check(graves[0] != null and graves[0].buried_name == "Adaeze", "it lies in the first plot, by name (after %.0f s)" % t)
	check(graves[0] != null and graves[0].global_position.distance_to(yard.plot_point(0)) < 0.5, "the grave is dug on its plot")
	while t < 160.0 and digger._dig_left > 0.0:
		digger.tick(0.1)
		t += 0.1
	check(digger._dig_left <= 0.0 and digger.carrying == "", "the digging is done and the hands are empty")


func test_a_manned_graveyard_keeps_the_dead_from_being_buried_where_they_fell() -> void:
	var w := _world()
	var s: Settlement = w.player
	var yard := s.build_now(BuildingDefs.Kind.GRAVEYARD, Vector3(-20, 5, -20)) as Graveyard
	await tree.process_frame
	var body := _corpse(s, Vector3(-30, 5, 6))
	var idle := s.spawn_villager(Vector3(-31, 5, 6), Jobs.Job.NONE, "Idle")
	idle.set_physics_process(false)
	s.bury_the_dead()
	check(idle.state == Villager.State.BURYING, "with no gravedigger, a neighbour buries the body where it lies")
	idle.set_job(Jobs.Job.NONE, idle.global_position)
	body.burier = null
	_digger(s, yard, Vector3(-18, 5, -14))
	var other := s.spawn_villager(Vector3(-29, 5, 6), Jobs.Job.NONE, "Other")
	other.set_physics_process(false)
	s.bury_the_dead()
	check(other.state != Villager.State.BURYING, "with a gravedigger at work, the body is left for the graveyard")


func test_graveyard_graves_stay_and_a_full_yard_is_dug_over() -> void:
	var w := _world()
	var s: Settlement = w.player
	var yard := s.build_now(BuildingDefs.Kind.GRAVEYARD, Vector3(-20, 5, -20)) as Graveyard
	await tree.process_frame
	var first := yard.inter({"name": "Eldest", "female": true, "risable": true})
	first._physics_process(Balance.GRAVE_LIFETIME + 10.0)
	check(is_instance_valid(first) and not first.is_queued_for_deletion(), "a graveyard grave doesn't sink away")
	for k: int in Graveyard.PLOTS - 1:
		var g := yard.inter({"name": "Dead%d" % k, "risable": true})
		g._age = float(Graveyard.PLOTS - k)  # Younger than the first.
	check(yard.grave_count() == Graveyard.PLOTS, "sixteen plots, sixteen graves")
	check(yard.next_plot() == 0, "full, the next plot is the oldest grave's")
	var newest := yard.inter({"name": "Newest", "risable": true})
	await tree.process_frame
	check(not is_instance_valid(first), "the oldest grave is dug over")
	check(yard.bones == 1, "its bones go into the ossuary")
	check(newest.plot == 0 and yard.grave_count() == Graveyard.PLOTS, "the newcomer takes its plot")
	check(yard.openable().size() == Graveyard.PLOTS, "every grave in it could still be opened")


func test_open_the_graves_empties_a_graveyard_however_old() -> void:
	var w := _world()
	var s: Settlement = w.player
	var old_player := Settlement.player
	Settlement.player = s
	var yard := s.build_now(BuildingDefs.Kind.GRAVEYARD, Vector3(-20, 5, -20)) as Graveyard
	await tree.process_frame
	for k: int in 5:
		var g := yard.inter({"name": "Old%d" % k, "risable": true})
		g._age = Balance.GRAVE_FRESH_TIME * 4.0
	check(MiracleEffects.raisable_graves(tree, yard.global_position).is_empty(), "too old for Raise the Dead")
	var before := s.villagers.size()
	var raised := MiracleEffects.open_graves(s, yard.global_position)
	check(raised == 5, "Open the Graves raises all five (%d)" % raised)
	check(s.villagers.size() == before + 5, "they get up for the god")
	Settlement.player = old_player


func test_morticians_rob_the_graveyard_when_nobody_fresh_is_lying_about() -> void:
	var w := _world()
	var s: Settlement = w.player
	var yard := s.build_now(BuildingDefs.Kind.GRAVEYARD, Vector3(-20, 5, -20)) as Graveyard
	var morgue := s.build_now(BuildingDefs.Kind.MORGUE, Vector3(-20, 5, 10)) as Morgue
	await tree.process_frame
	var older := yard.inter({"name": "Older", "risable": true})
	older._age = 100.0
	var fresher := yard.inter({"name": "Fresher", "risable": true})
	fresher._age = 10.0
	var dug := yard.inter({"name": "Dust", "risable": false})
	dug._age = 1.0
	check(Morgue.body_kind(dug) == "", "a grave with nothing left in it is no use")
	check(morgue.nearest_body(morgue.global_position) == fresher, "the freshest grave that's any use is robbed first")
	var corpse := _corpse(s, Vector3(-10, 5, 12))
	check(morgue.nearest_body(morgue.global_position) == corpse, "a fresh body lying about comes first")
	corpse.queue_free()
	await tree.process_frame
	var mortician := s.spawn_villager(Vector3(-18, 5, 12), Jobs.Job.NONE, "Mortician")
	mortician.hunger = -1000.0
	mortician.set_physics_process(false)
	mortician.set_job(Jobs.Job.MORTICIAN, morgue.global_position, morgue)
	var t := 0.0
	while t < 60.0 and morgue.humans == 0:
		mortician.tick(0.1)
		t += 0.1
	await tree.process_frame
	check(morgue.humans == 1, "the mortician brought the dug-up body to the slab")
	check(not is_instance_valid(fresher), "the grave stands empty")


func test_the_good_gods_build_a_whitewashed_graveyard() -> void:
	var w := _world()
	var s: Settlement = w.player
	s.good = true
	var yard := Graveyard.new()
	yard.whitewashed = true
	s.add_child(yard)
	await tree.process_frame
	var model := Assets.instance_or_null(Assets.GRAVEYARD_GOOD)
	check(model != null or yard.find_child("flowers_*", true, false) != null, "theirs is the whitewashed model, or the placeholder with flowers")
	if model:
		model.free()
	check(Balance.GOOD_GRAVEYARD_PEOPLE > 0 and GoodGod.GROWTH_RINGS.has(BuildingDefs.Kind.GRAVEYARD), "they plan one once they're big enough")


func test_a_save_keeps_the_plots_and_the_bones() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	add(main)
	await tree.process_frame
	var s: Node = main.get("settlement")
	var store: Node3D = s.get("storehouse")
	var at: Vector3 = store.global_position + Vector3(24, 0, 0)
	var yard: Node3D = s.call("build_now", BuildingDefs.Kind.GRAVEYARD, at)
	await tree.process_frame
	yard.call("inter", {"name": "Kept", "female": true, "risable": true})
	yard.call("inter", {"name": "Also", "risable": false})
	yard.set("bones", 3)
	var data: Dictionary = SaveGameScript.capture(main)
	main.queue_free()
	await tree.process_frame
	SaveGameScript.pending = data
	TerrainScript.pending_load = data.terrain
	var loaded: Node = load("res://scenes/main.tscn").instantiate()
	loaded.set("hide_os_cursor", false)
	add(loaded)
	await tree.process_frame
	var found: Node = null
	for node in tree.get_nodes_in_group("graveyards"):
		if node.get("bones") == 3:
			found = node
	check(found != null, "the graveyard comes back with its ossuary")
	if found:
		var graves: Array = found.call("graves")
		check(graves[0] != null and graves[0].buried_name == "Kept" and graves[0].risable, "plot 0 keeps its dead")
		check(graves[1] != null and graves[1].buried_name == "Also", "and plot 1")
