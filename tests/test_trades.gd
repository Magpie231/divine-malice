extends TestCase
## Roadmap 80, the third part: masters and apprentices. Eight minutes at a
## trade makes a master; children three-quarters grown learn a housemate's
## trade at their side and take it up when they grow.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 80
	terrain.cell_size = 2.0
	terrain.verts_per_side = 81
	terrain.half_extent = 80.0
	terrain.heights.resize(81 * 81)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var player := Settlement.new()
	player.terrain = terrain
	add(player)
	player.set_physics_process(false)
	Settlement.player = player
	player.build_storehouse(Vector3(0, 5, 0))
	player.stock = {"wood": 200, "stone": 200, "food": 500}
	var life := VillageLife.new()
	add(life)
	life.set_physics_process(false)
	return {"terrain": terrain, "player": player, "life": life}


func _person(w: Dictionary, at: Vector3, person_name: String, child := false) -> Villager:
	var v: Villager = (w.player as Settlement).spawn_villager(at, Jobs.Job.NONE, person_name, child)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_eight_minutes_at_a_trade_makes_a_master() -> void:
	var w := _world()
	var v := _person(w, Vector3(10, 5, 0), "Kofi")
	v.set_job(Jobs.Job.FARMER, Vector3(20, 5, 0))
	check(not v.is_master() and v.trade_name() == "Farmer", "a new farmer is just a farmer")
	var plain := v._work_rate()
	v.trade_time[Jobs.Job.FARMER] = Balance.MASTER_TIME - 0.5
	v.state = Villager.State.WORKING
	v.tick(1.0)
	check(v.is_master(), "eight minutes at it, and a master (%.1f s)" % v.trade_time[Jobs.Job.FARMER])
	check(v.trade_name() == "Master farmer", "named so in the panel (%s)" % v.trade_name())
	check(is_equal_approx(v._work_rate(), plain * (1.0 + Balance.MASTER_BONUS)), "and a quarter faster")
	var time: float = v.trade_time[Jobs.Job.FARMER]
	v.set_job(Jobs.Job.QUARRIER, Vector3(20, 5, 0))
	check(is_equal_approx(float(v.trade_time[Jobs.Job.FARMER]), time * Balance.MASTER_KEEP), "moved off it, half the practice goes")
	check(not v.is_master(), "and a quarrier is a beginner")
	v.set_job(Jobs.Job.FARMER, Vector3(20, 5, 0))
	check(not v.is_master(), "back in the field, they are no longer a master")


func test_a_nearly_grown_child_learns_a_parents_trade() -> void:
	var w := _world()
	var player: Settlement = w.player
	var life: VillageLife = w.life
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-20, 5, -20)) as House
	var mother := _person(w, Vector3(10, 5, 10), "Abena")
	mother.set_job(Jobs.Job.FARMER, Vector3(30, 5, 30))
	var soldier := _person(w, Vector3(-10, 5, -10), "Kojo")
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(-10, 5, -10))
	var child := _person(w, Vector3(-18, 5, -16), "Kwesi", true)
	child.age = Balance.CHILD_GROWTH_TIME * 0.8
	for v: Villager in [soldier, mother, child]:
		house.move_in(v)
	child.idle_for = Balance.SELF_WORK_DELAY + 1.0
	check(VillageLife.teacher_for(child) == mother, "the farmer has a trade to teach; the soldier hasn't")
	life._self_work(player)
	check(child.apprentice_to == mother and mother.pupil == child, "the child goes to work at her side")
	check(child.job == Jobs.Job.NONE and not VillageLife.at_leisure(child), "learning, not idling and not yet working")
	mother.state = Villager.State.WORKING
	var t := 0.0
	while t < 30.0 and child.global_position.distance_to(mother.global_position) > 2.2:
		child.tick(0.1)
		t += 0.1
	check(child.global_position.distance_to(mother.global_position) <= 2.2, "and keeps close (%.0f s)" % t)
	child.tick(0.1)
	check(child.model().working, "helping while she works")
	var alone := mother._work_rate()
	check(alone > 0.0 and child.describe().contains("learning to be a farmer from Abena"), "the panel says whose trade they learn")
	child.global_position = mother.global_position + Vector3(10, 0, 0)
	check(mother._work_rate() < alone, "she works faster with the child at her side than without (%.2f, %.2f)" % [alone, mother._work_rate()])
	child.global_position = mother.global_position + Vector3(1, 0, 0)
	child.grow_up()
	check(child.job == Jobs.Job.FARMER and child.apprentice_to == null and mother.pupil == null, "grown, they take up her trade")


func test_mastery_and_apprentices_are_saved() -> void:
	var w := _world()
	var player: Settlement = w.player
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-20, 5, -20)) as House
	var father := _person(w, Vector3(10, 5, 10), "Yaw")
	father.set_job(Jobs.Job.FARMER, Vector3(30, 5, 30))
	father.trade_time[Jobs.Job.FARMER] = 600.0
	var child := _person(w, Vector3(12, 5, 10), "Esi", true)
	child.age = Balance.CHILD_GROWTH_TIME * 0.8
	house.move_in(father)
	house.move_in(child)
	child.apprentice_with(father)
	var save_script: Variant = load("res://scripts/sim/save_game.gd")
	var people: Array = save_script._capture_people(player, [player], func(n: Variant) -> int: return n.get_instance_id() if n is Object and is_instance_valid(n) else -1)
	var by_name := {}
	for p: Dictionary in people:
		by_name[p.name] = p
	check(float(by_name["Yaw"].get("mastery", {}).get(Jobs.Job.FARMER, 0.0)) == 600.0, "mastery is written down")
	check(int(by_name["Esi"].get("apprentice_to", -1)) == father.get_instance_id(), "and whose apprentice the child is")
