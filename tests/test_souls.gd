extends TestCase
## Souls: the dead give up their souls, and the god's temple, altars and
## idols drag them in.

# Loaded at runtime: SaveGame uses autoloads, which -s scripts compile without.
var SaveGameScript: GDScript = load("res://scripts/sim/save_game.gd")


## Flat ground at 5 m, 120 m across: the player's store on the west, a
## good village on the east.
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	for j: int in 65:
		for i: int in 65:
			var p := Vector2(i * 2.0 - 64.0, j * 2.0 - 64.0)
			terrain.heights[j * 65 + i] = 5.0 if absf(p.x) < 60.0 and absf(p.y) < 60.0 else -10.0
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-45, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(45, 5, 0))
	var souls := Souls.new()
	add(souls)
	souls.set_physics_process(false)
	return {"terrain": terrain, "player": player, "rival": rival, "souls": souls}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _fly_home(souls: Souls) -> void:
	for _k: int in 100:
		souls.step(0.1)


func test_a_death_near_the_temple_sends_a_soul_to_it() -> void:
	var w := _world()
	var player: Settlement = w.player
	var souls: Souls = w.souls
	var temple := player.build_temple(Vector3(-45, 5, 25))
	var victim := _person(player, Vector3(-30, 5, 0), "Kofi")
	await tree.process_frame
	victim.die("splat")
	check(souls.in_flight(player) == 1, "the soul is on its way")
	check(player.souls == 0, "but not banked until it gets there")
	souls.step(0.5)
	var wisp: Node3D = souls._flights[0].node
	check(wisp.global_position.y > victim.global_position.y + 1.5, "it rises out of the body")
	_fly_home(souls)
	check(player.souls == 1, "the temple has it")
	check(souls.in_flight() == 0, "and the sky is clear")
	var hoard := souls.hoard()
	check(hoard != null, "the hoard circles over the temple")
	check(hoard.global_position.distance_to(temple.global_position + Vector3.UP * Balance.SOUL_TEMPLE_HEIGHT) < 0.01, "at its eye")


func test_altars_and_idols_catch_what_the_temple_cannot_reach() -> void:
	var w := _world()
	var player: Settlement = w.player
	var souls: Souls = w.souls
	var idol := player.build_idol(Vector3(20, 5, -40))
	var near_idol := _person(player, Vector3(20, 5, -25), "Ama")
	var far_away := _person(player, Vector3(-50, 5, 50), "Esi")
	await tree.process_frame
	check(Souls.catcher_for(near_idol.global_position).get("target") == idol, "the idol is the nearest catcher")
	check(Souls.catcher_for(far_away.global_position).is_empty(), "nothing reaches the far corner")
	near_idol.die("plague")
	far_away.die("starved")
	check(souls.in_flight(player) == 1, "one soul caught, one lost")
	check(souls._strays.size() == 1, "the lost soul rises away")
	_fly_home(souls)
	check(player.souls == 1, "the idol banks it for the god")
	check(souls._strays.is_empty(), "the lost one has faded")
	# With a temple in reach, the temple comes first.
	var temple := player.build_temple(Vector3(-10, 5, -30))
	await tree.process_frame
	check(Souls.catcher_for(Vector3(10, 5, -30)).get("target") == temple, "the temple outranks a nearer idol")


func test_no_soul_from_the_undead_the_ritual_or_the_saved() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var souls: Souls = w.souls
	player.build_temple(Vector3(-45, 5, 25))
	var used := _person(player, Vector3(-40, 5, 10), "Used")
	var saved := _person(player, Vector3(-40, 5, 12), "Saved")
	var risen := _person(player, Vector3(-40, 5, 14), "Risen")
	var theirs := _person(rival, Vector3(-30, 5, 10), "Theirs")
	await tree.process_frame
	risen.die("splat")
	_fly_home(souls)
	check(player.souls == 1, "the body gave up its soul when it fell")
	player.souls = 0
	risen.rise()
	check(risen.undead, "one of the risen dead")
	used.die("ritual")
	saved.die("saved")
	risen.die("decayed")
	check(souls.in_flight() == 0, "a great miracle took one, the good god another, and the undead had none")
	check(souls._strays.size() == 1, "the saved soul rises, gold, out of reach")
	# One of the good god's people dying on your land is yours all the same.
	theirs.die("lightning")
	_fly_home(souls)
	check(player.souls == 1, "their soul is yours")
	check(rival.souls == 0, "the good god banks nothing")


func test_souls_in_the_air_are_saved_as_banked() -> void:
	var w := _world()
	var player: Settlement = w.player
	var souls: Souls = w.souls
	player.build_temple(Vector3(-45, 5, 25))
	player.souls = 4
	var victim := _person(player, Vector3(-30, 5, 0), "Yaw")
	await tree.process_frame
	victim.die("crushed")
	var data: Dictionary = SaveGameScript._capture_village(player, func(_n: Node) -> int: return 0)
	check(int(data.souls) == 5, "the soul in flight is saved with the bank (%d)" % int(data.souls))
	# The temple gone, a soul in flight is lost.
	var second := _person(player, Vector3(-30, 5, 4), "Abena")
	second.die("crushed")
	player.temple().queue_free()
	await tree.process_frame
	_fly_home(souls)
	check(souls.in_flight() == 0, "with nowhere to go they come to nothing")
	check(souls.hoard() == null, "and no hoard circles over the empty ground")
