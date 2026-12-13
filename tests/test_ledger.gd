extends TestCase
## Roadmap 74: the god's ledger. Readings over time, thinned to fit, saved,
## with the chronicle's heaviest moments marked; and the chart that draws it.


func _world() -> Dictionary:
	var player := Settlement.new()
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.stock = {"wood": 0, "stone": 0, "food": 40}
	player.belief = 25.0
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.set_physics_process(false)
	add(rival)
	var elder := rival.spawn_villager(Vector3(0, 0, 40), Jobs.Job.NONE, "Elder")  # An empty village is yours.
	elder.set_physics_process(false)
	rival.awe = 0.2
	var ledger := Ledger.new()
	add(ledger)
	ledger.set_physics_process(false)  # After it is ready: the tests drive it.
	return {"player": player, "rival": rival, "ledger": ledger}


func test_it_reads_the_game_every_step() -> void:
	var w := _world()
	var ledger: Ledger = w.ledger
	var player: Settlement = w.player
	await tree.process_frame
	ledger.step_clock(0.0)
	check(ledger.times.size() == 1, "a reading at the start")
	player.stock.food = 90
	ledger.step_clock(Balance.LEDGER_STEP * 0.5)
	check(ledger.times.size() == 1, "none between steps")
	ledger.step_clock(Balance.LEDGER_STEP * 0.5)
	check(ledger.times.size() == 2, "the next a step later")
	check(ledger.values("food") == [40.0, 90.0], "food read each time (%s)" % [ledger.values("food")])
	check(is_equal_approx(float(ledger.values("belief")[-1]), 25.0), "and belief")
	check(ledger.awe.has("Olumbeni") and absf(float(ledger.awe.Olumbeni[-1]) - 20.0) < 0.5, "and each good village's awe, in percent")


func test_a_village_found_later_is_blank_before() -> void:
	var w := _world()
	var ledger: Ledger = w.ledger
	await tree.process_frame
	ledger.read()
	var late := Settlement.new()
	late.good = true
	late.village_name = "Late"
	late.set_physics_process(false)
	add(late)
	late.spawn_villager(Vector3(0, 0, -40), Jobs.Job.NONE, "Elder").set_physics_process(false)
	await tree.process_frame
	ledger.read()
	var row: Array = ledger.awe.Late
	check(row.size() == 2 and is_nan(float(row[0])) and not is_nan(float(row[1])), "blank until it was there (%s)" % [row])
	late.is_converted = true
	ledger.read()
	check(is_nan(float(ledger.awe.Late[-1])), "and blank once it has fallen to you")


func test_a_long_game_is_thinned_to_fit() -> void:
	var w := _world()
	var ledger: Ledger = w.ledger
	await tree.process_frame
	for k: int in Balance.LEDGER_MAX + 1:
		ledger.step_clock(Balance.LEDGER_STEP)
	check(ledger.times.size() <= Balance.LEDGER_MAX / 2 + 2, "every other reading dropped (%d left)" % ledger.times.size())
	check(is_equal_approx(ledger.step, Balance.LEDGER_STEP * 2.0), "and it reads half as often")
	check(is_equal_approx(ledger.times[-1], ledger.clock), "the newest reading kept")
	check(ledger.values("food").size() == ledger.times.size() and (ledger.awe.Olumbeni as Array).size() == ledger.times.size(), "every line thinned alike")


func test_it_is_saved() -> void:
	var w := _world()
	var ledger: Ledger = w.ledger
	await tree.process_frame
	ledger.read()
	ledger.awe["Gone"] = [NAN] as Array[float]
	var data: Dictionary = JSON.parse_string(JSON.stringify(ledger.capture()))
	var again := Ledger.new()
	again.restore(data)
	check(again.times.size() == 1 and again.values("food") == [40.0], "readings come back")
	check(again.awe.has("Gone") and is_nan(float(again.awe.Gone[0])), "blanks stay blank")
	again.free()


func test_the_chronicles_heaviest_moments_are_marked() -> void:
	var w := _world()
	var ledger: Ledger = w.ledger
	var chronicle := Chronicle.new()
	chronicle.set_physics_process(false)
	add(chronicle)
	await tree.process_frame
	chronicle.clock = 100.0
	chronicle.add("A great deal of screaming.", 6.0)
	chronicle.clock = 50.0
	chronicle.add("A fire.", 3.0)
	chronicle.add("Someone sneezed.", 1.0)
	var marks := ledger.marks(chronicle)
	check(marks.size() == 2, "the light ones aren't (%d)" % marks.size())
	check(marks.size() == 2 and marks[0].text == "A fire." and is_equal_approx(float(marks[1].t), 100.0), "oldest first, at their times")


func test_the_chart_draws() -> void:
	var w := _world()
	var ledger: Ledger = w.ledger
	await tree.process_frame
	for k: int in 6:
		w.player.stock.food = 10 * k
		ledger.step_clock(Balance.LEDGER_STEP)
	check(is_equal_approx(LedgerChart.nice_max([0.0, 37.0], false), 50.0), "a round top to the scale")
	check(is_equal_approx(LedgerChart.nice_max([0.0, 37.0], true), 100.0), "percentages run to 100")
	var chart := LedgerChart.new()
	chart.size = Vector2(780, 400)
	chart.setup(ledger, null)
	add(chart)
	chart._hover = chart.plot_rect(0).get_center()
	chart.queue_redraw()
	await tree.process_frame
	check(chart.plot_rect(5).end.x <= chart.size.x + 0.5 and chart.plot_rect(5).end.y <= chart.size.y + 0.5, "six charts fit")
	check(chart._hover_time() >= 0.0, "hovering reads a moment")
	check(InputMap.has_action("ledger"), "a key opens it")
