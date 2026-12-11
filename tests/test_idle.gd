extends TestCase
## The idle button: it finds the god's followers with nothing to do, one at
## a time or all at once.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 32
	terrain.cell_size = 2.0
	terrain.verts_per_side = 33
	terrain.half_extent = 32.0
	terrain.heights.resize(33 * 33)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, 0))
	var hand := CommandHand.new()
	hand.settlement = settlement
	add(hand)
	return {"settlement": settlement, "hand": hand}


func _person(settlement: Settlement, at: Vector3, villager_name: String, job := Jobs.Job.NONE, child := false) -> Villager:
	var v := settlement.spawn_villager(at, job, villager_name, child)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_the_idle_button_picks_out_followers_with_nothing_to_do() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var hand: CommandHand = w.hand
	var ama := _person(s, Vector3(0, 5, 0), "Ama")
	var kofi := _person(s, Vector3(4, 5, 0), "Kofi")
	_person(s, Vector3(8, 5, 0), "Busy", Jobs.Job.WOODCUTTER)
	_person(s, Vector3(10, 5, 0), "Small", Jobs.Job.NONE, true)
	await tree.process_frame
	var idle := hand.idle_followers()
	check(idle.size() == 2 and idle.has(ama) and idle.has(kofi), "the jobless grown-ups are idle; workers and children aren't (%d)" % idle.size())
	check(hand.select_idle() == 1 and hand.selection == [ama], "a press picks out the first")
	hand.select_idle()
	check(hand.selection == [kofi], "the next press, the next")
	hand.select_idle()
	check(hand.selection == [ama], "and round again")
	check(hand.select_idle(true) == 2 and hand.selection.size() == 2, "Shift picks out all of them")
	ama.set_job(Jobs.Job.WOODCUTTER, ama.global_position)
	kofi.indoors = true
	check(hand.idle_followers().is_empty(), "set to work or gone indoors, nobody is idle")
	check(hand.select_idle() == 0, "and the button finds nobody")
	kofi.indoors = false
