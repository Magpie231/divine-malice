extends TestCase
## The good god's hand: it comes down where its god works a miracle, goes
## back up, takes its turns, and can be swatted while it is down.

# Loaded at runtime: it uses autoloads, which -s scripts compile without.
var GoodHandScript: GDScript = load("res://scripts/hand/good_hand.gd")


## Flat ground at 5 m: the good village's store at (0, 0).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 32
	terrain.cell_size = 2.0
	terrain.verts_per_side = 33
	terrain.half_extent = 32.0
	terrain.heights.resize(33 * 33)
	terrain.heights.fill(5.0)
	add(terrain)
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(0, 5, 0))
	var god := GoodGod.new()
	god.settlement = rival
	god.set_physics_process(false)
	add(god)
	god.hand.set_process(false)
	return {"rival": rival, "god": god, "hand": god.hand}


func _person(settlement: Settlement, at: Vector3) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, "Ama")
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


## Runs the hand on for [param seconds].
func _run(hand: Node, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		hand.step(0.05)
		t += 0.05


func test_the_hand_comes_down_where_its_god_cures_and_goes_back_up() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var hand: Node = w.hand
	var patient := _person(rival, Vector3(6, 5, 2))
	check(not hand.visible and hand.state == GoodHandScript.State.AWAY, "the hand waits out of sight")
	patient.health = Villager.Health.SICK
	rival.add_belief(Balance.GOOD_HEAL_COST)
	check(w.god.heal() == 1, "the god cures")
	check(hand.visible and hand.state == GoodHandScript.State.DESCEND, "and its hand comes down")
	check(hand.global_position.y > 30.0, "out of the sky")
	_run(hand, GoodHandScript.DESCEND_TIME + 0.1)
	check(hand.state == GoodHandScript.State.WORK, "it works")
	var over := Vector2(hand.global_position.x - 6.0, hand.global_position.z - 2.0).length()
	check(over < 0.5, "over the cured (%.1f m off)" % over)
	check_near(hand.global_position.y, 5.0 + GoodHandScript.HOVER_HEIGHT, 1.0, "a few metres up")
	_run(hand, GoodHandScript.WORK_TIME + GoodHandScript.RISE_TIME + 0.2)
	check(hand.state == GoodHandScript.State.AWAY and not hand.visible, "then goes back up out of sight")


func test_the_hand_takes_its_turns() -> void:
	var w := _world()
	var hand: Node = w.hand
	var places := [Vector3(5, 5, 0), Vector3(-5, 5, 0), Vector3(0, 5, 8)]
	for p: Vector3 in places:
		hand.touch(p)
	var visited := 0
	for _k: int in 200:
		var was: int = hand.state
		hand.step(0.05)
		if was != GoodHandScript.State.WORK and hand.state == GoodHandScript.State.WORK:
			visited += 1
	check(visited == 3, "it goes to each place in turn (%d)" % visited)
	check(hand.state == GoodHandScript.State.AWAY, "and then home")


func test_swatting_the_hand_costs_its_god_and_startles_its_village() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var hand: Node = w.hand
	var near := _person(rival, Vector3(3, 5, 0))
	rival.add_belief(50.0)
	check(not hand.swat(), "nothing to swat while it's away")
	hand.touch(Vector3(0, 5, 0))
	hand.touch(Vector3(9, 5, 9))
	_run(hand, GoodHandScript.DESCEND_TIME * 0.5)
	var before := rival.belief
	var fear_before := near.fear
	check(hand.swat(), "the evil hand slaps it")
	check_near(rival.belief, before - Balance.GOOD_HAND_SWAT_BELIEF, 0.01, "its god loses belief")
	check(near.fear > fear_before, "its people nearby flinch")
	check(not hand.swat(), "it can't be slapped twice on the way up")
	_run(hand, GoodHandScript.RISE_TIME + 0.2)
	check(hand.state == GoodHandScript.State.AWAY, "it doesn't come back for the rest")


func test_the_pointer_finds_a_hand_that_is_down() -> void:
	var w := _world()
	var hand: Node = w.hand
	var camera := Camera3D.new()
	add(camera)
	camera.look_at_from_position(Vector3(0, 60, 40), Vector3(0, 5, 0))
	camera.current = true
	hand.touch(Vector3(0, 5, 0))
	_run(hand, GoodHandScript.DESCEND_TIME + 0.1)
	var at: Vector2 = camera.unproject_position(hand.global_position)
	check(GoodHandScript.under_pointer(tree, camera, at) == hand, "the pointer over it finds it")
	check(GoodHandScript.under_pointer(tree, camera, at + Vector2(400, 0)) == null, "but not from across the screen")
	_run(hand, GoodHandScript.WORK_TIME + GoodHandScript.RISE_TIME + 0.2)
	check(GoodHandScript.under_pointer(tree, camera, at) == null, "nor once it has gone")
