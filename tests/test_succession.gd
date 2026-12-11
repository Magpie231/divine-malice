extends TestCase
## A longer game: good gods land one after another, each stronger, and the
## island is only won when the last has fallen.

# Loaded at runtime: these use autoloads, which -s scripts compile without.
var SuccessionScript: GDScript = load("res://scripts/sim/succession.gd")
var GameStateScript: GDScript = load("res://scripts/sim/game_state.gd")
var SaveGameScript: GDScript = load("res://scripts/sim/save_game.gd")
var TerrainScript: GDScript = load("res://scripts/world/terrain.gd")


func _start_game() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	add(main)
	return main


func _soldiers(village: Settlement) -> int:
	var count := 0
	for v in village.villagers:
		if v.job == Jobs.Job.SOLDIER and v.is_alive():
			count += 1
	return count


## Lets [param succession] notice the fallen village and wait out the lull.
func _wait_out(succession: Node) -> void:
	succession.step(0.0)
	succession.step(Balance.SUCCESSION_LULL + 1.0)


func test_good_gods_land_one_after_another_and_the_last_wins() -> void:
	var main := _start_game()
	await physics_frames(5)
	var succession: Node = main.get_node("Succession")
	var game: Node = main.get_node("GameState")
	succession.set_physics_process(false)
	var home: Settlement = main.settlement
	var olumbeni: Settlement = main.rival
	check(succession.arrivals == 1, "Olumbeni has landed at the start")
	check(succession.remaining() == Balance.GOOD_GODS - 1, "and more good gods are to come")

	home.absorb(olumbeni)
	check(game.check() == GameStateScript.Outcome.PLAYING, "Olumbeni's fall doesn't win the island")
	succession.step(0.0)
	check(succession.waiting(), "word crosses the sea")
	check(get_tree_rivals(main).size() == 1, "nobody lands at once")
	succession.step(Balance.SUCCESSION_LULL * 0.5)
	check(get_tree_rivals(main).size() == 1, "nor halfway through the lull")
	succession.step(Balance.SUCCESSION_LULL * 0.5 + 0.1)
	var rivals := get_tree_rivals(main)
	check(rivals.size() == 2, "the second good god lands after the lull")
	var ademora: Settlement = rivals[-1]
	check(ademora.village_name == "Ademora", "its village has a name of its own")
	check(not ademora.is_converted and ademora.good, "and is good, and standing")
	check(ademora.living_count() > 9, "it brings more people than Olumbeni (%d)" % ademora.living_count())
	check(_soldiers(ademora) >= Balance.SUCCESSOR_DEFENDERS, "some of them already armed (%d)" % _soldiers(ademora))
	check(ademora.devotion > Balance.DEVOTION_START, "and more devoted")
	check(ademora.temple() != null, "with a shrine")
	check(not home.in_influence(ademora.storehouse.global_position), "out of the player's reach")
	check(main.good_gods.size() == 2 and main.good_gods[1].settlement == ademora, "with its own good god")
	check(main.good_gods[1]._raid_timer < Balance.GOOD_RAID_FIRST, "who raids sooner")
	check(game.check() == GameStateScript.Outcome.PLAYING, "a standing village means the game goes on")

	home.absorb(ademora)
	_wait_out(succession)
	rivals = get_tree_rivals(main)
	check(rivals.size() == 3, "the third lands when the second falls")
	var kesuwe: Settlement = rivals[-1]
	check(kesuwe.living_count() > ademora.living_count() or kesuwe.living_count() >= 9 + 2 * Balance.SUCCESSOR_PEOPLE - 2,
		"stronger again (%d people)" % kesuwe.living_count())
	check(succession.remaining() == 0, "and it is the last")
	check(game.check() == GameStateScript.Outcome.PLAYING, "the game goes on while it stands")

	home.absorb(kesuwe)
	succession.step(Balance.SUCCESSION_LULL + 1.0)
	check(get_tree_rivals(main).size() == 3, "nobody else comes")
	check(game.check() == GameStateScript.Outcome.WON, "the last fall wins the island")


func get_tree_rivals(main: Node) -> Array:
	return main.get_tree().get_nodes_in_group("rivals")


func test_saving_keeps_every_good_god_and_who_is_coming() -> void:
	var main := _start_game()
	await physics_frames(5)
	var succession: Node = main.get_node("Succession")
	succession.set_physics_process(false)
	main.settlement.absorb(main.rival)
	_wait_out(succession)
	check(main.good_gods.size() == 2, "a second good god has landed")
	main.good_gods[1]._raid_timer = 77.0
	main.settlement.absorb(main.good_gods[1].settlement)
	succession.step(0.0)
	succession.step(30.0)
	var lull: float = succession.lull
	check(succession.waiting(), "and fallen, and a third is coming")

	var data: Dictionary = SaveGameScript.capture(main)
	check(data.good_gods.size() == 2, "both good gods are saved")
	main.queue_free()
	await tree.process_frame
	SaveGameScript.pending = data
	TerrainScript.pending_load = data.terrain
	var loaded := _start_game()
	await tree.process_frame
	var after: Node = loaded.get_node("Succession")
	after.set_physics_process(false)
	check(loaded.good_gods.size() == 2, "both good gods come back")
	check(loaded.good_gods[1].settlement.village_name == "Ademora", "each with its own village")
	check_near(loaded.good_gods[1]._raid_timer, 77.0, 0.5, "and its own timers")
	check(after.arrivals == 2, "the arrivals are remembered")
	check_near(after.lull, lull, 0.5, "and so is the lull")


func test_old_saves_keep_their_one_good_god() -> void:
	var main := _start_game()
	await physics_frames(5)
	var data: Dictionary = SaveGameScript.capture(main)
	# A save from before the longer game: one good god, no succession.
	data["good_god"] = data.good_gods[0]
	data.erase("good_gods")
	data.erase("succession")
	main.queue_free()
	await tree.process_frame
	SaveGameScript.pending = data
	TerrainScript.pending_load = data.terrain
	var loaded := _start_game()
	await tree.process_frame
	check(loaded.good_god != null and loaded.good_god.settlement == loaded.rival, "Olumbeni's god comes back")
	check(loaded.get_node("Succession").arrivals == 1, "counted as the first to land")


func test_no_room_means_nobody_comes_and_the_island_can_be_won() -> void:
	var succession: Node = SuccessionScript.new()
	succession.set_physics_process(false)
	succession.founder = func(_index: int) -> Settlement: return null
	succession.arrivals = 1
	add(succession)
	var fallen := Settlement.new()
	fallen.good = true
	fallen.is_converted = true
	fallen.set_physics_process(false)
	add(fallen)
	succession.step(0.0)
	check(succession.waiting(), "word crosses the sea")
	for _k: int in Balance.SUCCESSION_TRIES:
		succession.step(Balance.SUCCESSION_LULL + 1.0)
	check(succession.remaining() == 0, "after the tries run out, nobody else is coming")
	check(not succession.waiting(), "and nothing is waited for")
