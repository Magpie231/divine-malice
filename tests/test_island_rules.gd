extends TestCase
## Roadmap 71: a new island, your way. The island's seed, how many good
## gods come, how fierce their raids are and how the village starts are
## chosen before a new island, and kept with its saves.

# Loaded at runtime: these use autoloads, which -s scripts compile without.
var GameMenuScript: GDScript = load("res://scripts/ui/game_menu.gd")
var SuccessionScript: GDScript = load("res://scripts/sim/succession.gd")


func _start_game() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("hide_os_cursor", false)
	add(main)
	return main


func _houses(village: Settlement) -> int:
	return village.houses().size()


func test_the_choices_are_kept_with_a_save_and_old_saves_play_as_usual() -> void:
	IslandRules.good_gods = 2
	IslandRules.raids = IslandRules.Raids.MERCILESS
	IslandRules.start = IslandRules.Start.LEAN
	var kept := IslandRules.capture()
	IslandRules.reset()
	check(IslandRules.usual(), "reset to the usual game")
	IslandRules.restore(kept)
	check(IslandRules.good_gods == 2 and IslandRules.raids == IslandRules.Raids.MERCILESS and IslandRules.start == IslandRules.Start.LEAN, "restored as chosen")
	check(IslandRules.summary() == "two good gods, merciless raids, a lean start", "and described")
	IslandRules.arrival = IslandRules.Arrival.ONE_BY_ONE
	check(IslandRules.summary() == "two good gods, merciless raids, a lean start, good gods one by one", "one by one is said")
	IslandRules.restore({})
	check(IslandRules.good_gods == Balance.GOOD_GODS and IslandRules.raids == IslandRules.Raids.USUAL and IslandRules.start == IslandRules.Start.USUAL, "a save from before the choices is the usual game")
	check(IslandRules.arrival == IslandRules.Arrival.ONE_BY_ONE, "whose good gods came one by one, as they did then (roadmap 75)")
	IslandRules.reset()
	check(IslandRules.together(), "a new island has them come together")
	IslandRules.restore({"good_gods": 9, "raids": -4, "start": 7})
	check(IslandRules.good_gods == Balance.GOOD_GODS and IslandRules.raids == IslandRules.Raids.GENTLE and IslandRules.start == IslandRules.Start.RICH, "nonsense is kept in bounds")
	IslandRules.reset()


func test_a_typed_seed_picks_the_island() -> void:
	check(GameMenuScript.seed_from("") == -1 and GameMenuScript.seed_from("   ") == -1, "nothing typed: a new island")
	check(GameMenuScript.seed_from("1337") == 1337, "a number is the island's own")
	check(GameMenuScript.seed_from("-5") == 0, "and kept in range")
	var word: int = GameMenuScript.seed_from("Olumbeni")
	check(word >= 0 and word == GameMenuScript.seed_from(" Olumbeni "), "a word always makes the same island")
	check(word != GameMenuScript.seed_from("Kesuwe"), "and another word another")


func test_a_lean_village_starts_poorer_and_a_rich_one_richer() -> void:
	IslandRules.start = IslandRules.Start.LEAN
	var lean_game := _start_game()
	await physics_frames(3)
	var lean: Settlement = lean_game.settlement
	var lean_people := lean.villagers.size()
	var lean_houses := _houses(lean)
	var lean_wood: int = lean.stock.wood
	var lean_food: int = lean.stock.food
	lean_game.free()
	await physics_frames(2)
	IslandRules.start = IslandRules.Start.RICH
	var rich_game := _start_game()
	await physics_frames(3)
	var rich: Settlement = rich_game.settlement
	check(lean_people == 8 and rich.villagers.size() == 14, "two fewer hands lean, four more rich (%d, %d)" % [lean_people, rich.villagers.size()])
	check(lean_houses == 2 and _houses(rich) == 4, "two houses lean, four rich (%d, %d)" % [lean_houses, _houses(rich)])
	check(lean_wood == roundi(Balance.STARTING_WOOD * Balance.START_LEAN_SHARE) and int(rich.stock.wood) == roundi(Balance.STARTING_WOOD * Balance.START_RICH_SHARE), "half the wood lean, twice it rich")
	check(lean_food < int(rich.stock.food), "and the food likewise")
	check(rich.housing_capacity() >= rich.villagers.size(), "everyone rich still has a bed")
	IslandRules.reset()


func test_gentle_raids_come_later_and_smaller_and_merciless_ones_sooner_and_bigger() -> void:
	Settlement.player = null  # No threat: the raids as they come at the start.
	var god := GoodGod.new()
	var usual_wait := god.raid_interval()
	var usual_party := god.raid_party_size(20)
	IslandRules.raids = IslandRules.Raids.GENTLE
	check(god.raid_interval() > usual_wait, "gentle raids come later")
	check(god.raid_party_size(20) == usual_party - 1, "a raider fewer")
	check(god.raid_party_size(2) >= 1, "but never nobody")
	IslandRules.raids = IslandRules.Raids.MERCILESS
	check(god.raid_interval() < usual_wait, "merciless raids come sooner")
	check(god.raid_party_size(20) == usual_party + Balance.RAIDS_MERCILESS_PARTY, "with more raiders")
	god.raids_sent = 30
	check(god.raid_party_size(40) == Balance.RAIDS_MERCILESS_MAX, "up to a bigger party")
	god.free()
	IslandRules.reset()


func test_merciless_raiders_spare_nobody_but_the_last_few() -> void:
	var village := Settlement.new()
	village.set_physics_process(false)
	add(village)
	var woman := village.spawn_villager(Vector3.ZERO, Jobs.Job.NONE, "Woman", false, 1)
	for k: int in 6:
		village.spawn_villager(Vector3(k, 0, 0), Jobs.Job.NONE, "Man%d" % k, false, 0)
	check(Villager._spared(woman), "the usual raiders spare a woman")
	IslandRules.raids = IslandRules.Raids.MERCILESS
	check(not Villager._spared(woman), "merciless ones don't")
	IslandRules.reset()


func test_one_good_god_means_the_first_is_the_last() -> void:
	IslandRules.good_gods = 1
	var succession: Node = SuccessionScript.new()
	add(succession)
	succession.set_physics_process(false)
	succession.arrivals = 1
	check(succession.remaining() == 0, "nobody else is coming")
	IslandRules.good_gods = 3
	check(succession.remaining() == 2, "with three, two more are")
	IslandRules.reset()


func test_a_new_island_begins_with_the_choices_and_says_so() -> void:
	IslandRules.good_gods = 1
	IslandRules.raids = IslandRules.Raids.GENTLE
	var line := Quips.island_rules(1, IslandRules.Raids.GENTLE, IslandRules.Start.USUAL)
	check(line.begins_with("Only one good god") and line.contains("its faithful raid"), "the first line names them: %s" % line)
	check(Quips.island_rules(3, IslandRules.Raids.USUAL, IslandRules.Start.USUAL) == "", "the usual game says nothing")
	var main := _start_game()
	await physics_frames(3)
	var data := SaveGame.capture(main)
	check(int(data.rules.good_gods) == 1 and int(data.rules.raids) == IslandRules.Raids.GENTLE, "the save keeps them")
	IslandRules.reset()
	IslandRules.restore(data.rules)
	check(IslandRules.good_gods == 1 and IslandRules.raids == IslandRules.Raids.GENTLE, "and loading brings them back")
	IslandRules.reset()
