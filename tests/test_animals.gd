extends TestCase
## Goats: herds that graze, flee and stampede; pens that breed and feed;
## the altar; the hand; the plague.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 96
	terrain.cell_size = 2.0
	terrain.verts_per_side = 97
	terrain.half_extent = 96.0
	terrain.heights.resize(97 * 97)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-70, 5, 0))
	var props := Node3D.new()
	add(props)
	var herds := Herds.new()
	herds.terrain = terrain
	herds.props = props
	herds.set_physics_process(false)
	add(herds)
	return {"terrain": terrain, "settlement": settlement, "props": props, "herds": herds}


func _herd(herds: Herds, at: Vector3, count := 4) -> Array[Goat]:
	var id := herds.new_herd(at)
	var out: Array[Goat] = []
	for k: int in count:
		var goat := herds.spawn_goat(at + Vector3(k * 1.5 - 2.0, 0.0, (k % 2) * 1.5), id)
		goat.set_physics_process(false)
		out.append(goat)
	return out


func _run(goats: Array, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		for goat: Goat in goats:
			if is_instance_valid(goat):
				goat.tick(0.1)
		t += 0.1


func test_herds_graze_away_from_villages() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var s: Settlement = w.settlement
	await tree.process_frame
	check(not herds.can_graze(Vector3(-70, 5, 0)), "not in a village")
	check(not herds.can_graze(Vector3(-70 + Balance.INFLUENCE_RADIUS + 5.0, 5, 0)), "nor just outside its influence")
	check(herds.can_graze(Vector3(60, 5, 0)), "but out on the open grass")
	var placed := herds.populate()
	check(placed >= Balance.GOAT_HERD_MIN, "herds are placed (%d goats)" % placed)
	for node in tree.get_nodes_in_group("goats"):
		check(not s.in_influence((node as Goat).global_position), "no goat starts in a village")
	var goats := _herd(herds, Vector3(60, 5, 40))
	var home := herds.home_of(goats[0].herd, Vector3.ZERO)
	_run(goats, 60.0)
	for goat in goats:
		var d := Vector2(goat.global_position.x - home.x, goat.global_position.z - home.z).length()
		check(d <= Balance.HERD_SPREAD + 3.0, "goats keep near their grazing ground (%.1f m)" % d)


func test_a_fright_sends_goats_running_and_a_big_one_stampedes_the_herd() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var goats := _herd(herds, Vector3(40, 5, 0))
	await tree.process_frame
	Events.terrify(Vector3(30, 5, 0), Balance.FEAR_OF_IMPACT * 0.5, 15.0)
	var fleeing := 0
	for goat in goats:
		if goat.state == Goat.State.FLEE:
			fleeing += 1
	check(fleeing == goats.size(), "a small fright sends them running (%d)" % fleeing)
	var before := goats[0].global_position.x
	_run(goats, 2.0)
	check(goats[0].global_position.x > before + 3.0, "away from it")
	_run(goats, 5.0)
	var other := _herd(herds, Vector3(40, 5, 40))
	Events.terrify(Vector3(40, 5, 30), Balance.FEAR_OF_MIRACLE, 15.0)
	for goat in other:
		check(goat.state == Goat.State.STAMPEDE, "a big fright stampedes the herd")
	var z0 := other[0].global_position.z
	_run(other, 4.0)
	check(other[0].global_position.z > z0 + 20.0, "flat out, away from it (%.1f m)" % (other[0].global_position.z - z0))
	_run(other, Balance.GOAT_STAMPEDE_TIME)
	check(other[0].state != Goat.State.STAMPEDE, "and it ends")


func test_a_stampede_tramples_people_and_fields() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var s: Settlement = w.settlement
	var field := s.build_field(Vector3(40, 5, 30))
	var v := s.spawn_villager(Vector3(40, 5, 15), Jobs.Job.NONE, "Unlucky")
	v.set_physics_process(false)
	var goats := _herd(herds, Vector3(40, 5, 0), 3)
	await tree.process_frame
	await tree.process_frame
	for goat in goats:
		goat.global_position.x = 40.0 + (goat.global_position.x - 40.0) * 0.2  # Bunched, straight at them.
		goat.stampede(Vector3(0, 0, 1))
	var flung := false
	var t := 0.0
	while t < 6.0:
		for goat in goats:
			goat.tick(0.05)
		if v.state == Villager.State.AIRBORNE:
			flung = true
		t += 0.05
	check(flung, "someone in the way is knocked flying")
	check(field.fallow_time > 0.0 and not field.can_be_worked(), "and the field is flattened")


func test_a_pen_keeps_breeds_and_feeds() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var s: Settlement = w.settlement
	var pen := s.build_now(BuildingDefs.Kind.PEN, Vector3(-50, 5, 30)) as GoatPen
	pen.set_physics_process(false)
	var goats := _herd(herds, Vector3(40, 5, 0), 2)
	await tree.process_frame
	for goat in goats:
		goat.grab()
		goat.drop_at(pen.global_position + Vector3(1, 0, 1))
	_run(goats, 1.0)
	check(goats[0].pen == pen and goats[1].pen == pen, "goats set down in a pen are the village's")
	check(goats[0].herd == -1, "and no longer wild")
	_run(goats, 20.0)
	for goat in goats:
		check(pen.contains(goat.global_position, 0.1), "they stay in the yard")
	var kid := pen.step(Balance.PEN_BREED_TIME + 1.0)
	check(kid != null and kid.kid and kid.pen == pen, "two goats have a kid")
	while pen.goats().size() < Balance.PEN_CAPACITY:
		var extra := herds.spawn_goat(pen.global_position, -1, false, pen)
		extra.set_physics_process(false)
	var food: int = s.stock.get("food", 0)
	check(pen.step(Balance.PEN_BREED_TIME + 1.0) == null, "a full pen has no room for a kid")
	check(s.stock.get("food", 0) == food + Balance.GOAT_FOOD, "so it is eaten (+%d food)" % Balance.GOAT_FOOD)
	var wild := goats[0]
	wild.grab()
	wild.drop_at(Vector3(40, 5, 0))
	_run([wild], 1.0)
	check(wild.pen == null and wild.herd >= 0, "lifted out and set down elsewhere, it is wild again")


func test_penned_goats_are_slaughtered_for_the_pot() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var s: Settlement = w.settlement
	var pen := s.build_now(BuildingDefs.Kind.PEN, Vector3(-50, 5, 30)) as GoatPen
	pen.set_physics_process(false)
	var penned: Array[Goat] = []
	for k: int in Balance.PEN_KEEP:
		var goat := herds.spawn_goat(pen.global_position + Vector3(k - 1.0, 0, 0), -1, false, pen)
		goat.set_physics_process(false)
		penned.append(goat)
	var butcher := s.spawn_villager(Vector3(-55, 5, 20), Jobs.Job.NONE, "Butcher")
	butcher.hunger = -1000.0
	butcher.set_physics_process(false)
	await tree.process_frame
	pen.step(Balance.PEN_SLAUGHTER_TIME + 1.0)
	check(not butcher.is_slaughtering(), "a pen with only its breeding stock keeps them")
	var extra := herds.spawn_goat(pen.global_position + Vector3(2, 0, 1), -1, false, pen)
	extra.set_physics_process(false)
	penned.append(extra)
	pen.step(Balance.PEN_SLAUGHTER_TIME + 1.0)
	check(butcher.is_slaughtering() and butcher.slaughter_target != null, "one more, and someone idle is sent in with a knife")
	var food: int = s.stock.get("food", 0)
	var rations := butcher.rations
	var before := pen.goats().size()  # The pen may have bred meanwhile.
	var t := 0.0
	while t < 60.0 and (butcher.is_slaughtering() or butcher.carrying != ""):
		butcher.tick(0.1)
		_run(penned, 0.1)
		t += 0.1
	await tree.process_frame
	check(pen.goats().size() == before - 1, "a goat has gone to the pot (%d left of %d)" % [pen.goats().size(), before])
	# At the store the butcher tops up their rations out of it.
	var eaten := (butcher.rations - rations) * Balance.FOOD_PER_MEAL
	check(s.stock.get("food", 0) + eaten >= food + Balance.GOAT_MEAT, "and its meat to the store (+%d food, %d taken as rations)" % [s.stock.get("food", 0) - food, eaten])


func test_a_goat_on_the_altar_is_offered() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var s: Settlement = w.settlement
	var altar := s.build_altar(Vector3(-50, 5, -30))
	var goat := _herd(herds, Vector3(40, 5, 0), 1)[0]
	await tree.process_frame
	var belief := s.belief
	goat.grab()
	goat.drop_at(altar.global_position)
	_run([goat], 1.0)
	check(not goat.is_alive() and goat.cause == "sacrificed", "the goat is offered")
	check(is_equal_approx(s.belief, belief + Balance.GOAT_BELIEF), "for a little belief (%.1f)" % (s.belief - belief))
	check(altar.glut > 0.0 and altar.glut < Balance.ALTAR_GLUT_PER_SACRIFICE, "and gluts the altar less than a person")


func test_blasts_and_hard_landings_kill_goats() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var goats := _herd(herds, Vector3(40, 5, 0), 3)
	await tree.process_frame
	goats[0].global_position = Vector3(40, 5, 0)
	goats[1].global_position = Vector3(46, 5, 0)
	goats[2].global_position = Vector3(80, 5, 0)
	Goat.blast(tree, Vector3(40, 5, 0), 3.0, 8.0, 10.0, "burned")
	check(not goats[0].is_alive(), "killed at the heart of a blast")
	check(goats[1].state == Goat.State.AIRBORNE, "flung near it")
	check(goats[2].is_on_foot(), "untouched far off")
	goats[2]._last_speed = Balance.LETHAL_IMPACT_SPEED + 2.0
	goats[2].grab()
	goats[2].release(Vector3(0, -30, 0))
	goats[2]._last_speed = Balance.LETHAL_IMPACT_SPEED + 2.0
	goats[2]._on_body_entered(w.terrain)
	check(not goats[2].is_alive() and goats[2].cause == "splat", "thrown hard into the ground, it dies")


func test_goats_catch_the_plague_and_pass_it_on() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var s: Settlement = w.settlement
	var plague := Pestilence.new()
	plague.set_physics_process(false)
	add(plague)
	var goats := _herd(herds, Vector3(40, 5, 0), 2)
	var v := s.spawn_villager(Vector3(41, 5, 1), Jobs.Job.NONE, "Herder")
	v.set_physics_process(false)
	await tree.process_frame
	plague.release_miasma(Vector3(40, 5, 0))
	for _k: int in 100:
		plague._advance_miasmas(0.1, [])
	check(goats[0].health != Villager.Health.WELL or goats[1].health != Villager.Health.WELL, "miasma infects goats")
	for goat in goats:
		goat.infect()
		goat.health = Villager.Health.SICK
		goat.health_time = 1000.0
	var caught := false
	for _k: int in 400:
		plague._spread([v], 0.5)
		if v.health != Villager.Health.WELL:
			caught = true
			break
	check(caught, "a sick goat passes it to someone beside it")
	goats[0].health_time = 0.01
	goats[0].tick(0.1)
	check(not goats[0].is_alive() or goats[0].health == Villager.Health.IMMUNE, "the sickness ends in death or recovery")


func test_goats_and_pens_are_saved() -> void:
	var w := _world()
	var herds: Herds = w.herds
	var s: Settlement = w.settlement
	var pen := s.build_now(BuildingDefs.Kind.PEN, Vector3(-50, 5, 30)) as GoatPen
	var goats := _herd(herds, Vector3(40, 5, 0), 3)
	goats[0].pen = pen
	goats[0].herd = -1
	goats[1].kid = true
	goats[2].infect()
	await tree.process_frame
	var data := herds.capture()
	check(data.goats.size() == 3, "every living goat is saved")
	herds.restore(data)
	await tree.process_frame
	var restored := tree.get_nodes_in_group("goats").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(restored.size() == 3, "and loaded again")
	var penned := 0
	var kids := 0
	var sick := 0
	for node in restored:
		var goat := node as Goat
		if goat.pen == pen:
			penned += 1
		if goat.kid:
			kids += 1
		if goat.health == Villager.Health.INCUBATING:
			sick += 1
	check(penned == 1 and kids == 1 and sick == 1, "pen, age and health kept (%d, %d, %d)" % [penned, kids, sick])
	check(BuildingDefs.MENU.has(BuildingDefs.Kind.PEN) and InputMap.has_action("build_choice_%d" % BuildingDefs.MENU.size()), "the pen can be built")
	var save_script: GDScript = load("res://scripts/sim/save_game.gd")
	check(save_script._type_of(pen) == "pen", "and is saved by type")
