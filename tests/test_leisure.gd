extends TestCase
## Village life (roadmap 52): the jobless take up what the village is
## shortest of; the idle gather round a drummer or a storyteller, children
## play chase, and now and then someone wanders off to explore. A fright
## breaks a gathering up, and an order takes anyone out of one.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 120
	terrain.cell_size = 2.0
	terrain.verts_per_side = 121
	terrain.half_extent = 120.0
	terrain.heights.resize(121 * 121)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(0, 5, 0))
	# Short of nothing, unless a test says otherwise.
	player.stock = {"wood": 200, "stone": 200, "food": 500}
	var life := VillageLife.new()
	add(life)
	life.set_physics_process(false)
	return {"terrain": terrain, "player": player, "life": life}


func _person(settlement: Settlement, at: Vector3, villager_name: String, child := false, idle := 5.0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, child)
	v.hunger = -1000.0
	v.set_physics_process(false)
	v.idle_for = idle
	return v


func _run(people: Array, seconds: float, life: VillageLife = null, until: Callable = Callable()) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in people:
			if is_instance_valid(v) and v.is_alive():
				v.tick(0.1)
		if life:
			for g in life.gatherings.duplicate():
				life._tick_gathering(g, 0.1)
		t += 0.1
		if until.is_valid() and until.call():
			return


func test_the_jobless_take_up_what_the_village_is_short_of() -> void:
	var w := _world()
	var s: Settlement = w.player
	var life: VillageLife = w.life
	var site := s.place_site(BuildingDefs.Kind.HOUSE, Vector3(20, 5, -14))
	check(site != null, "a house is planned before anyone is free to build it")
	var ama := _person(s, Vector3(8, 5, 8), "Ama", false, 5.0)
	await tree.process_frame
	check(VillageLife.at_leisure(ama), "a jobless, idle grown-up is at leisure")
	var want := VillageLife.pick_work(s)
	check(want.get("job") == Jobs.Job.BUILDER and want.get("site") == site, "an unmanned site is what the village is shortest of")
	life._self_work(s)
	check(ama.job == Jobs.Job.NONE, "she waits a while before deciding for herself (%.0f s idle)" % ama.idle_for)
	ama.idle_for = Balance.SELF_WORK_DELAY + 1.0
	life._self_work(s)
	check(ama.job == Jobs.Job.BUILDER and ama.work_target == site, "then goes to build the house (%s)" % Jobs.job_name(ama.job))
	site.queue_free()
	s.sites.erase(site)
	await tree.process_frame
	var kofi := _person(s, Vector3(-8, 5, 8), "Kofi", false, Balance.SELF_WORK_DELAY + 1.0)
	check(VillageLife.pick_work(s).is_empty(), "a village short of nothing wants nobody")
	life._self_work(s)
	check(kofi.job == Jobs.Job.NONE, "so he stays idle")
	s.stock = {"wood": 0, "stone": 200, "food": 500}
	life._self_work(s)
	check(kofi.job == Jobs.Job.WOODCUTTER, "with the woodpile empty he takes up an axe (%s)" % Jobs.job_name(kofi.job))


func test_the_idle_gather_round_a_show_which_eases_their_fear() -> void:
	var w := _world()
	var s: Settlement = w.player
	var life: VillageLife = w.life
	var people: Array[Villager] = []
	for k: int in 5:
		people.append(_person(s, Vector3(6 + k * 1.5, 5, 6), "Idle%d" % k))
	await tree.process_frame
	life._start_show(s)
	var g := life.show_of(s)
	check(g != null, "with enough idle, someone starts a show")
	if g == null:
		return
	check(g.performer != null and g.performer.leisure == Villager.Leisure.PERFORM, "one of them performs")
	var watchers := 0
	for v in people:
		if v.leisure == Villager.Leisure.WATCH and v.gathering == g:
			watchers += 1
	check(watchers == 4, "and the rest gather round to watch (%d)" % watchers)
	check(g.sound != null, "with a drum or a voice to hear")
	for v in people:
		v.fear = 0.5
		v.despair = 0.5
	_run(people, 30.0, life)
	check(g.performer.is_performing(), "the performer is in place and at it")
	var eased := 0
	for v in people:
		if v != g.performer and v.fear < 0.5 and v.despair < 0.5:
			eased += 1
			check(v.global_position.distance_to(g.spot) < 6.5, "%s watches from the ring (%.1f m)" % [v.villager_name, v.global_position.distance_to(g.spot)])
	check(eased == 4, "watching eases fear and despair (%d of 4)" % eased)
	life._start_show(s)
	check(life.gatherings.size() == 1, "one show at a time")
	_run(people, Balance.SHOW_TIME, life, func() -> bool: return not life.gatherings.has(g))
	check(not life.gatherings.has(g), "the show ends in time")
	var still := 0
	for v in people:
		if v.leisure != Villager.Leisure.NONE:
			still += 1
	check(still == 0, "and everyone goes back to being idle (%d still at it)" % still)


func test_a_fright_breaks_up_a_show_and_an_order_takes_you_out_of_one() -> void:
	var w := _world()
	var s: Settlement = w.player
	var life: VillageLife = w.life
	var people: Array[Villager] = []
	for k: int in 4:
		people.append(_person(s, Vector3(6 + k * 1.5, 5, 6), "Idle%d" % k))
	await tree.process_frame
	life._start_show(s)
	var g := life.show_of(s)
	check(g != null and g.members.size() == 4, "a show forms")
	if g == null:
		return
	var called: Villager = null
	for v in people:
		if v != g.performer:
			called = v
			break
	called.set_job(Jobs.Job.WOODCUTTER, called.global_position)
	called.tick(0.1)
	check(called.leisure == Villager.Leisure.NONE and called.gathering == null, "a watcher given an order leaves the show")
	check(life.gatherings.has(g), "and the show goes on without them")
	Events.terrify(g.spot + Vector3(4, 0, 0), 0.5, 10.0)
	check(not life.gatherings.has(g), "a fright nearby breaks it up")
	var still := 0
	for v in people:
		if v.leisure != Villager.Leisure.NONE:
			still += 1
	check(still == 0, "and everyone scatters (%d still at it)" % still)


func test_children_play_chase_then_rest() -> void:
	var w := _world()
	var s: Settlement = w.player
	var life: VillageLife = w.life
	var kids: Array[Villager] = []
	for k: int in 3:
		kids.append(_person(s, Vector3(10 + k * 2.0, 5, -10), "Kid%d" % k, true))
	await tree.process_frame
	life._start_play(s)
	check(life.gatherings.size() == 1 and life.gatherings[0].kind == VillageLife.Gathering.Kind.PLAY, "children nearby start a game")
	var g: VillageLife.Gathering = life.gatherings[0] if not life.gatherings.is_empty() else null
	if g == null:
		return
	for kid in kids:
		check(kid.leisure == Villager.Leisure.PLAY, "%s plays" % kid.villager_name)
	var start := kids[0].global_position
	var moved := 0.0
	var last := start
	var t := 0.0
	while t < 12.0:
		for kid in kids:
			kid.tick(0.1)
		moved += kids[0].global_position.distance_to(last)
		last = kids[0].global_position
		t += 0.1
	check(moved > 6.0, "they run about (%.1f m)" % moved)
	check(kids[0].global_position.distance_to(g.spot) < 8.0, "round their playground (%.1f m)" % kids[0].global_position.distance_to(g.spot))
	_run(kids, Balance.PLAY_TIME * 1.3, life, func() -> bool: return not life.gatherings.has(g))
	check(not life.gatherings.has(g), "the game ends")
	check(kids[0].leisure == Villager.Leisure.NONE and kids[0].play_rest > 0.0, "and they rest before the next")
	life._start_play(s)
	check(life.gatherings.is_empty(), "no new game while they rest")


func test_an_explorer_goes_past_the_village_and_comes_home() -> void:
	var w := _world()
	var s: Settlement = w.player
	var life: VillageLife = w.life
	var ama := _person(s, Vector3(10, 5, 0), "Ama")
	await tree.process_frame
	var to := life.explore_point(s, ama)
	check(to != Vector3.INF, "there is somewhere to explore")
	if to == Vector3.INF:
		return
	check(not s.in_influence(to), "past the edge of the village's land (%.0f m out)" % to.length())
	ama.begin_leisure(Villager.Leisure.EXPLORE, null, to)
	var furthest := 0.0
	var t := 0.0
	while t < 200.0 and ama.leisure != Villager.Leisure.NONE:
		ama.tick(0.1)
		furthest = maxf(furthest, Vector2(ama.global_position.x, ama.global_position.z).length())
		t += 0.1
	check(furthest > Balance.INFLUENCE_RADIUS, "she walks out past the edge (%.0f m)" % furthest)
	check(ama.leisure == Villager.Leisure.NONE, "and comes back in her own time (%.0f s)" % t)
	check(ama.global_position.distance_to(s.storehouse.global_position) < 15.0, "home by the store (%.1f m)" % ama.global_position.distance_to(s.storehouse.global_position))
