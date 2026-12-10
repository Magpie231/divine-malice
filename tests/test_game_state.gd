extends TestCase
## Winning, losing, the pause and the game speed.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 32
	terrain.cell_size = 2.0
	terrain.verts_per_side = 33
	terrain.half_extent = 32.0
	terrain.heights.resize(33 * 33)
	terrain.heights.fill(5.0)
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-15, 5, 0))
	var game := GameState.new()
	game.settlement = player
	game.set_process(false)
	add(game)
	return {"terrain": terrain, "player": player, "game": game}


func _rival(w: Dictionary) -> Settlement:
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Mercy Point"
	rival.terrain = w.terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(15, 5, 0))
	return rival


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_converting_every_rival_wins() -> void:
	var w := _world()
	var player: Settlement = w.player
	var game: GameState = w.game
	var first := _rival(w)
	var second := _rival(w)
	_person(player, Vector3(-15, 5, 5), "Mine")
	_person(first, Vector3(15, 5, 5), "Theirs")
	var won := []
	game.ended.connect(func(result: bool) -> void: won.append(result))
	check(game.check() == GameState.Outcome.PLAYING, "nothing is decided while both villages are good")
	player.absorb(first)
	check(game.check() == GameState.Outcome.PLAYING, "one of two converted is not yet a win")
	player.absorb(second)
	check(game.check() == GameState.Outcome.WON, "the last one converted wins")
	check(won == [true], "the end is announced once, as a win")
	game.check()
	check(won.size() == 1, "and not again")


func test_no_rivals_no_win() -> void:
	var w := _world()
	var game: GameState = w.game
	_person(w.player, Vector3(-15, 5, 5), "Mine")
	check(game.check() == GameState.Outcome.PLAYING, "with nobody to beat, the game goes on")


func test_losing_everyone_loses() -> void:
	var w := _world()
	var player: Settlement = w.player
	var game: GameState = w.game
	_rival(w)
	var last := _person(player, Vector3(-15, 5, 5), "Last")
	check(game.check() == GameState.Outcome.PLAYING, "one follower is enough to go on")
	last.die("plague")
	check(game.deaths.get("plague", 0) == 1, "deaths are tallied by cause")
	check(game.check() == GameState.Outcome.LOST, "with nobody left, the game is lost")
	check(game.summary().contains("1 more lost"), "the tally lists the dead")


func test_pause_and_speed() -> void:
	var w := _world()
	var game: GameState = w.game
	game.set_speed(5)
	check(is_equal_approx(Engine.time_scale, GameState.SPEEDS[-1]), "speed is capped at the fastest")
	game.set_speed(-1)
	check(is_equal_approx(Engine.time_scale, 1.0), "and floored at normal")
	game.set_speed(1)
	check(is_equal_approx(game.speed(), 2.0), "the second speed is double")
	game.set_paused(true)
	check(tree.paused, "the game pauses")
	game.set_paused(false)
	game.set_speed(0)
	check(not tree.paused and is_equal_approx(Engine.time_scale, 1.0), "and resumes")
