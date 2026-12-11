extends TestCase
## Prophets: a follower anointed to preach. The evil god's preaches terror
## at home (fear, the idle sent to pray) and among rivals (awe, hope
## drained); the good god answers with one of its own who preaches hope.


## The player's store at (-20, 0) with a temple whose influence reaches the
## good village's store at (40, 0).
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
	player.build_storehouse(Vector3(-20, 5, 0))
	var temple := player.build_temple(Vector3(-20, 5, -25))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(40, 5, 0))
	var god := GoodGod.new()
	god.settlement = rival
	god.set_physics_process(false)
	add(god)
	return {"terrain": terrain, "player": player, "temple": temple, "rival": rival, "god": god}


func _person(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.NONE) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_anointing_a_prophet() -> void:
	var w := _world()
	var player: Settlement = w.player
	var calm := _person(player, Vector3(-20, 5, 8), "Calm")
	var scared := _person(player, Vector3(-20, 5, 10), "Scared")
	var child := player.spawn_villager(Vector3(-20, 5, 12), Jobs.Job.NONE, "Small", true)
	child.set_physics_process(false)
	await tree.process_frame
	calm.fear = 0.1
	scared.fear = 0.7
	child.fear = 1.0
	check(Prophet.candidate(player) == scared, "the most frightened adult is chosen")
	player.belief = Balance.PROPHET_COST - 1.0
	check(Ceremony.check(Ceremony.Kind.ANOINT, player) != "", "anointing costs belief")
	check(Ceremony.hold(Ceremony.Kind.ANOINT, player) == null and Prophet.of_village(player) == null, "and nothing happens without it")
	player.belief = Balance.PROPHET_COST + 10.0
	check(Ceremony.check(Ceremony.Kind.ANOINT, player) == "", "with belief it can be done")
	Ceremony.hold(Ceremony.Kind.ANOINT, player)
	var prophet := Prophet.of_village(player)
	check(prophet != null and prophet.villager == scared and scared.prophet, "the frightened one is raised up")
	check_near(player.belief, 10.0, 0.01, "at its price")
	check(scared.is_preacher() and scared.job == Jobs.Job.NONE, "and leaves their work to preach")
	check(prophet._regalia != null and prophet._regalia.is_inside_tree(), "they wear the regalia")
	check(Ceremony.check(Ceremony.Kind.ANOINT, player) != "", "one prophet at a time")
	check(scared.describe().contains("prophet"), "and are described as one")
	scared.die("splat")
	prophet.step(0.1)
	await tree.process_frame
	check(Prophet.of_village(player) == null, "the calling ends with the prophet")
	check(calm.fear > 0.1, "and their death frightens the village")


func test_preaching_at_home_frightens_and_sends_the_idle_to_pray() -> void:
	var w := _world()
	var player: Settlement = w.player
	var temple: Temple = w.temple
	var preacher := _person(player, Vector3(-20, 5, 8), "Preacher")
	var listener := _person(player, Vector3(-20, 5, 11), "Listener")
	var far := _person(player, Vector3(-20, 5, 40), "Far")
	await tree.process_frame
	var prophet := Prophet.anoint(preacher, false, true)
	await tree.process_frame
	listener.hope = 0.3
	listener.fear = 0.0
	far.fear = 0.0
	prophet.preach(10.0)
	check(listener.fear > 0.05, "those in earshot fear more (%.3f)" % listener.fear)
	check(listener.hope < 0.3, "and hope less")
	check(far.fear == 0.0, "those out of earshot are spared")
	listener.fear = 0.95
	prophet.preach(10.0)
	check_near(listener.fear, 0.95, 0.001, "it doesn't push the terrified any further")
	check(listener.job == Jobs.Job.WORSHIPPER and temple != null, "an idle listener was sent to pray")
	check(far.job == Jobs.Job.NONE, "but not one out of earshot")
	check(prophet.recruit() == null, "nobody idle is left to send")


func test_preaching_among_a_rival_builds_awe_and_drains_hope() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var preacher := _person(player, Vector3(40, 5, 8), "Preacher")
	var theirs := _person(rival, Vector3(40, 5, 11), "Theirs")
	await tree.process_frame
	check(player.in_influence(Vector3(40, 5, 8)), "the temple's influence reaches the rival")
	var prophet := Prophet.anoint(preacher, false, true)
	await tree.process_frame
	var hope_before := theirs.hope
	var awe_before := rival.awe
	for k: int in 10:
		prophet.preach(1.0)
	check(theirs.fear > 0.0, "the rival's people are frightened")
	check(theirs.hope < hope_before, "their hope drains (%.3f to %.3f)" % [hope_before, theirs.hope])
	check(rival.awe > awe_before, "and their awe of you grows")


func test_the_good_god_answers_with_a_prophet_of_hope() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var mine := _person(player, Vector3(-20, 5, 8), "Mine")
	var theirs := _person(rival, Vector3(40, 5, 8), "Theirs")
	var neighbour := _person(rival, Vector3(40, 5, 11), "Neighbour")
	await tree.process_frame
	rival.belief = 100.0
	check(god.raise_prophet() == null, "no answer while the player has no prophet")
	Prophet.anoint(mine, false, true)
	theirs.hope = 0.9
	neighbour.hope = 0.2
	var answer := god.raise_prophet()
	check(answer != null and answer.villager == theirs and answer.good, "the most hopeful is raised up")
	check_near(rival.belief, 100.0 - Balance.GOOD_PROPHET_COST, 0.01, "at the good god's expense")
	check(god.raise_prophet() == null, "one at a time")
	await tree.process_frame
	neighbour.fear = 0.3
	answer.preach(10.0)
	check(neighbour.hope > 0.2, "it preaches hope")
	check(neighbour.fear < 0.3, "and calm")
	# Killed where the player's influence reaches, the village's hope dies too.
	theirs.global_position = Vector3(-20, 5, 12)
	neighbour.hope = 0.6
	theirs.die("splat")
	answer.step(0.1)
	check_near(neighbour.hope, 0.6 - Balance.PROPHET_MARTYR_HOPE, 0.001, "its death in your lands crushes its village's hope")
	await tree.process_frame
	rival.belief = 100.0
	check(god.raise_prophet() == null, "and the good god waits before raising another")


func test_a_prophet_takes_no_trade() -> void:
	var w := _world()
	var player: Settlement = w.player
	var temple: Node3D = w.temple
	var one := _person(player, Vector3(-20, 5, 8), "Called")
	await tree.process_frame
	check(Prophet.anoint(one, false) != null, "anointed")
	var job := Jobs.give_order(one, temple, temple.global_position)
	check(job == Jobs.Job.NONE and one.job == Jobs.Job.NONE, "ordered to the temple, they stay a prophet")
	check(not Jobs.can_take(one, Jobs.Job.SOLDIER), "and won't take a spear")


func test_the_good_gods_wait_starts_when_its_prophet_falls() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var hopeful := _person(rival, Vector3(40, 5, 8), "Hopeful")
	_person(rival, Vector3(40, 5, 10), "Mourner")
	await tree.process_frame
	var prophet := Prophet.anoint(hopeful, true)
	god._had_prophet = true
	hopeful.die("splat")
	prophet.step(0.1)
	await tree.process_frame
	god.step(0.1)
	check(god._prophet_cooldown > Balance.GOOD_PROPHET_COOLDOWN - 1.0, "the wait starts at once (%.1f s left)" % god._prophet_cooldown)
