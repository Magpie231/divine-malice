extends TestCase
## Roadmap 73: island events. Castaways washed up, a comet, locusts sent by
## nobody, a trader's canoe and a plague ship.


## Land at 5 m to x = 0, a beach at 1 m to x = 16, then the sea. Your store
## at (-40, 0), Olumbeni's at (-60, 60).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 100
	terrain.cell_size = 2.0
	terrain.verts_per_side = 101
	terrain.half_extent = 100.0
	terrain.heights.resize(101 * 101)
	for j: int in 101:
		for i: int in 101:
			var x := i * 2.0 - 100.0
			terrain.heights[j * 101 + i] = 5.0 if x < 0.0 else (1.0 if x < 16.0 else -5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-40, 5, 0))
	player.stock = {"wood": 100, "stone": 10, "food": 50}
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(-60, 5, 60))
	_person(rival, Vector3(-62, 5, 64), "Elder")  # An empty village is yours.
	var events := IslandEvents.new()
	events.set_physics_process(false)
	add(events)
	return {"terrain": terrain, "player": player, "rival": rival, "events": events}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _run(events: IslandEvents, seconds: float, dt := 0.5) -> void:
	var t := 0.0
	while t < seconds:
		events.step(dt)
		t += dt


func test_castaways_wash_up_and_join_frightened() -> void:
	var w := _world()
	var player: Settlement = w.player
	var events: IslandEvents = w.events
	await tree.process_frame
	var before := player.villagers.size()
	check(events.start(IslandEvents.Kind.CASTAWAYS, player), "castaways wash up below your village")
	var count := player.villagers.size() - before
	check(count >= Balance.EVENT_CASTAWAYS_MIN and count <= Balance.EVENT_CASTAWAYS_MAX, "two to four of them (%d)" % count)
	check(events.wrecks.size() == 1, "by a wreck")
	var castaway: Villager = events.strangers[0].v
	for entry in events.strangers:
		(entry.v as Villager).set_physics_process(false)
	check(castaway.stranger and castaway.routine == Villager.Routine.DAZED, "sitting dazed, strangers")
	check(castaway.global_position.x > 0.0, "on the beach")
	# On the altar a stranger is worth half as much again.
	var altar := player.build_altar(Vector3(-30, 5, 20))
	var worth := altar.offering_value(castaway)
	castaway.stranger = false
	var plain := altar.offering_value(castaway)
	castaway.stranger = true
	check(absf(worth - plain * Balance.EVENT_STRANGER_OFFERING) < 0.01, "a stranger is worth more on the altar (%.1f against %.1f)" % [worth, plain])
	# Dazed, then up the beach: once in the village they belong to it.
	castaway.end_routine()
	var fear := castaway.fear
	castaway.global_position = Vector3(-38, 5, 4)
	events.step(0.5)
	check(not castaway.stranger, "in the village they are strangers no longer")
	check(castaway.fear >= fear + Balance.EVENT_CASTAWAY_FEAR - 0.01, "and frightened by what they found (%.2f)" % (castaway.fear - fear))
	# The rest, left on the beach long enough, join wherever they are.
	for entry in events.strangers:
		(entry.v as Villager).end_routine()
	_run(events, Balance.EVENT_ARRIVE_TIME + 1.0, 1.0)
	check(events.strangers.is_empty(), "everyone has joined in the end")
	check(events.active == -1, "and the event is over")
	events.wait = INF  # No next event (and its wreck) while the old one rots.
	_run(events, Balance.EVENT_WRECK_TIME + 1.0, 5.0)
	await tree.process_frame
	check(events.wrecks.is_empty(), "the wreck goes in time")


func test_nobody_mourns_a_stranger() -> void:
	var w := _world()
	var player: Settlement = w.player
	var events: IslandEvents = w.events
	await tree.process_frame
	events.start(IslandEvents.Kind.CASTAWAYS, player)
	var castaway: Villager = events.strangers[0].v
	var friend := _person(player, castaway.global_position + Vector3(1, 0, 0), "Friend")
	friend.friends.append(castaway)
	var despair := friend.despair
	castaway.die("drowned")
	check(not friend.is_mourning() and friend.despair <= despair + 0.001, "a stranger's death goes unmourned")
	events.step(0.5)
	check(events.strangers.size() < Balance.EVENT_CASTAWAYS_MAX, "and they're off the list")


func test_a_comet_frightens_your_people_and_awes_the_good() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var events: IslandEvents = w.events
	var sky := DayNight.new()
	sky.set_process(false)
	add(sky)
	await tree.process_frame
	var mine := _person(player, Vector3(-40, 5, 6), "Mine")
	check(events.start(IslandEvents.Kind.COMET), "a comet rises")
	_run(events, 100.0)
	check(mine.fear >= Balance.EVENT_COMET_FEAR * 100.0 - 0.005, "your people grow afraid (%.3f)" % mine.fear)
	check(rival.awe >= Balance.EVENT_COMET_AWE * 100.0 * 0.5, "the good are awed (%.3f)" % rival.awe)
	check(sky.comet > 0.9, "it shows in the sky (%.2f)" % sky.comet)
	_run(events, Balance.DAY_LENGTH, 2.0)
	check(events.active == -1 and sky.comet == 0.0, "after a day it's gone")


func test_locusts_come_unbidden_and_the_good_blame_you() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var events: IslandEvents = w.events
	await tree.process_frame
	rival.build_field(Vector3(-60, 5, 40))
	check(events.start(IslandEvents.Kind.LOCUSTS, rival), "locusts come down on Olumbeni's field")
	check(events.swarm != null and events.swarm.signed, "and the good blame you for them")
	events.swarm.queue_free()
	await tree.process_frame
	events.step(0.5)
	check(events.active == -1, "once it has gone the event is over")


func test_a_trader_swaps_what_you_have_most_for_what_you_lack() -> void:
	var w := _world()
	var player: Settlement = w.player
	var events: IslandEvents = w.events
	await tree.process_frame
	check(events.start(IslandEvents.Kind.TRADER), "a trader puts in")
	check(events.terms.take == "wood" and events.terms.give == "stone", "wanting wood for stone (%s for %s)" % [events.terms.take, events.terms.give])
	check(events.trader.to.x > 14.0, "just off your beach (%.0f)" % events.trader.to.x)
	_run(events, Balance.EVENT_TRADER_SAIL + Balance.EVENT_TRADER_WAIT + 1.0)
	check(player.stock.wood == 100 - Balance.EVENT_TRADE_TAKE and player.stock.stone == 10 + Balance.EVENT_TRADE_GIVE, "the swap is made (%d wood, %d stone)" % [player.stock.wood, player.stock.stone])
	check(events.trader.leaving, "and the trader sails")
	_run(events, Balance.EVENT_TRADER_SAIL + 1.0)
	await tree.process_frame
	check(events.active == -1, "and is gone")


func test_sink_the_trader_for_its_cargo_and_none_come_again() -> void:
	var w := _world()
	var player: Settlement = w.player
	var events: IslandEvents = w.events
	await tree.process_frame
	events.start(IslandEvents.Kind.TRADER)
	_run(events, Balance.EVENT_TRADER_SAIL + 1.0)
	Boat.blast(tree, events.trader.global_position, 3.0)
	check(events.trader.is_sunk, "a bolt sinks it")
	check(player.stock.wood == 100 + Balance.EVENT_TRADE_WRECK and player.stock.stone == 10 + Balance.EVENT_TRADE_WRECK, "its cargo washes up (%d wood, %d stone)" % [player.stock.wood, player.stock.stone])
	check(events.trader_banned and not events.possible().has(IslandEvents.Kind.TRADER), "and no trader will come again")
	check(events.capture().trader_banned, "which the save remembers")
	_run(events, EventBoat.SINK_TIME + 1.0)
	await tree.process_frame
	check(events.active == -1, "the event is over")


func test_a_plague_ship_sunk_or_landed() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var events: IslandEvents = w.events
	var plague := Pestilence.new()
	plague.set_physics_process(false)
	add(plague)
	await tree.process_frame
	# Sunk on the way: nothing comes of it.
	check(events.start(IslandEvents.Kind.PLAGUE_SHIP, player), "a plague ship drifts in")
	_run(events, 10.0)
	check(not events.plague_ship.arrived(), "slowly")
	var people := player.villagers.size()
	events.plague_ship.strike()
	_run(events, Balance.EVENT_PLAGUE_DRIFT)
	check(player.villagers.size() == people, "sunk, nobody comes ashore")
	check(events.active == -1, "and that's that")
	# Let one land at Olumbeni.
	events.start(IslandEvents.Kind.PLAGUE_SHIP, rival)
	var theirs := rival.villagers.size()
	_run(events, Balance.EVENT_PLAGUE_DRIFT + 1.0)
	check(rival.villagers.size() == theirs + Balance.EVENT_PLAGUE_SICK, "landed, two strangers come ashore (%d)" % (rival.villagers.size() - theirs))
	var sick := 0
	for entry in events.strangers:
		var v: Villager = entry.v
		if v.health != Villager.Health.WELL:
			sick += 1
	check(sick == Balance.EVENT_PLAGUE_SICK, "carrying the plague (%d)" % sick)


func test_events_take_turns() -> void:
	var w := _world()
	var events: IslandEvents = w.events
	var sky := DayNight.new()
	sky.set_process(false)
	add(sky)
	await tree.process_frame
	_run(events, Balance.EVENT_FIRST - 5.0, 5.0)
	check(events.active == -1, "nothing happens in the first minutes")
	_run(events, 10.0, 5.0)
	check(events.active != -1, "then something does")
	var first := events.active
	check(events.possible().has(first), "something that could")
	# End it and run on to the next: never the same twice running.
	events._end()
	events.wait = 0.0
	events.step(0.5)
	check(events.active != -1 and events.active != first, "the next is something else (%d, then %d)" % [first, events.active])
