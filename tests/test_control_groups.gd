extends TestCase
## Control groups on the F keys.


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


func test_store_and_recall() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var hand: CommandHand = w.hand
	var a := s.spawn_villager(Vector3(0, 5, 0), Jobs.Job.NONE, "A")
	var b := s.spawn_villager(Vector3(2, 5, 0), Jobs.Job.NONE, "B")
	var c := s.spawn_villager(Vector3(4, 5, 0), Jobs.Job.NONE, "C")
	await tree.process_frame
	hand.set_selection([a, b])
	hand.store_group(1)
	hand.set_selection([c])
	hand.store_group(2)
	hand.set_selection([])
	hand.recall_group(1)
	check(hand.selection.size() == 2 and hand.selection.has(a) and hand.selection.has(b), "F1 brings back the first group")
	hand.recall_group(2)
	check(hand.selection == [c], "F2 the second")
	a.die("splat")
	hand.recall_group(1)
	check(hand.selection == [b], "the dead drop out of a group")
	hand.set_selection([])
	hand.store_group(2)
	hand.recall_group(2)
	check(hand.selection.is_empty() and not hand.groups.has(2), "storing nothing forgets the group")


func test_the_keys_are_bound() -> void:
	for k: int in range(1, CommandHand.GROUP_COUNT + 1):
		check(InputMap.has_action("group_%d" % k), "group_%d has a key" % k)
	var help_keys := InputMap.action_get_events("toggle_help")
	check(help_keys.size() == 1 and (help_keys[0] as InputEventKey).physical_keycode == KEY_H, "help moved to H")
