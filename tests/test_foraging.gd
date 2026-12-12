extends TestCase
## Roadmap 80, the second part: foragers and healers. The old and the
## nearly grown pick roots, berries, herbs and crabs; healers tend the
## pest house's mats, and herbs make them better at it.


## A flat island at 5 m with no sea in reach, the store in the middle and a
## few trees to the east.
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
	var props := Node3D.new()
	add(props)
	for z: float in [-4.0, 0.0, 4.0]:
		var t := TreeProp.new()
		t.position = Vector3(24, 5, z)
		props.add_child(t)
	var life := VillageLife.new()
	add(life)
	life.set_physics_process(false)
	return {"terrain": terrain, "player": player, "life": life}


func _person(w: Dictionary, at: Vector3, person_name: String, child := false) -> Villager:
	var v: Villager = (w.player as Settlement).spawn_villager(at, Jobs.Job.NONE, person_name, child)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_a_forager_brings_home_a_basket_and_herbs() -> void:
	var w := _world()
	var player: Settlement = w.player
	var v := _person(w, Vector3(3, 5, 3), "Adwoa")
	v._rng.seed = 5
	v.set_job(Jobs.Job.FORAGER, player.storehouse.global_position)
	var food0: int = player.stock.food
	var basket := false
	var picked := false
	var t := 0.0
	# Her own rations, drawn at the store when she's eaten through them,
	# count against what she brings in.
	var eaten := 0
	var rations := v.rations
	while t < 400.0 and player.stock.food + eaten < food0 + 4 * Balance.FORAGE_FOOD:
		v.tick(0.1)
		if v.rations > rations:
			eaten += (v.rations - rations) * Balance.FOOD_PER_MEAL
		rations = v.rations
		basket = basket or v.model().carry_kind() == "basket"
		picked = picked or (v.state == Villager.State.WORKING and v.model().work_animation == v.model().clip_or(&"forage", &"dig"))
		t += 0.1
	check(picked, "she stoops and picks")
	check(basket, "and carries it home in a basket")
	var brought: int = player.stock.food + eaten - food0
	check(brought == 4 * Balance.FORAGE_FOOD, "four trips bring in %d food (%d after %.0f s)" % [4 * Balance.FORAGE_FOOD, brought, t])
	check(player.stock.get("herbs", 0) > 0, "and the woods give up a herb or two (%d)" % player.stock.get("herbs", 0))


func test_the_old_and_the_nearly_grown_forage_instead_of_idling() -> void:
	var w := _world()
	var life: VillageLife = w.life
	var elder := _person(w, Vector3(2, 5, 0), "Nana Ama")
	elder.age = Balance.ELDER_AGE + 10.0
	var big := _person(w, Vector3(-2, 5, 0), "Kwesi", true)
	big.age = Balance.CHILD_GROWTH_TIME * 0.8
	var small := _person(w, Vector3(0, 5, 2), "Efua", true)
	small.age = Balance.CHILD_GROWTH_TIME * 0.3
	var grown := _person(w, Vector3(0, 5, -2), "Kojo")
	for v: Villager in [elder, big, small, grown]:
		v.idle_for = Balance.SELF_WORK_DELAY + 1.0
	life._self_work(w.player)
	check(elder.job == Jobs.Job.FORAGER, "an idle elder goes foraging")
	check(big.job == Jobs.Job.FORAGER, "so does a child three-quarters grown")
	check(small.job == Jobs.Job.NONE, "a small child plays on")
	check(grown.job == Jobs.Job.NONE, "a grown-up with nothing wanted of them may amuse themselves")


func test_crab_beaches_and_pest_houses_are_somewhere_to_drop_people() -> void:
	var w := _world()
	var player: Settlement = w.player
	var beach := CrabBeach.new()
	add(beach)
	beach.set_physics_process(false)
	beach.global_position = Vector3(-30, 5, 30)
	check(Jobs.job_for(null, Vector3(-28, 5, 31), false, w.terrain) == Jobs.Job.FORAGER, "set down among the crabs, they pick them")
	var house := player.build_now(BuildingDefs.Kind.PEST_HOUSE, Vector3(-30, 5, -30)) as PestHouse
	check(Jobs.job_for(house, house.global_position, false, w.terrain) == Jobs.Job.HEALER, "set down at the pest house, they nurse")
	check(Jobs.nearest_site(tree, Vector3(-30, 5, -30), 3.0, player) == house, "and the hand can find it to drop them on")
	var lodge := player.build_now(BuildingDefs.Kind.LODGE, Vector3(30, 5, -30))
	check(Jobs.nearest_site(tree, Vector3(30, 5, -30), 3.0, player) == lodge, "as it can a hunting lodge")


func test_a_healer_kneels_by_the_sick() -> void:
	var w := _world()
	var player: Settlement = w.player
	var house := player.build_now(BuildingDefs.Kind.PEST_HOUSE, Vector3(-30, 5, -30)) as PestHouse
	var sick := _person(w, house.bed_point(4), "Yaa")
	sick.health = Villager.Health.SICK
	sick.health_time = 1000.0
	check(house.admit(sick) == 0, "the sick lie on a mat")
	sick.sickbed = house
	check(not house.is_tended(), "untended at first")
	var healer := _person(w, Vector3(-30, 5, -18), "Akosua")
	healer.set_job(Jobs.Job.HEALER, house.global_position, house)
	var t := 0.0
	while t < 60.0 and not house.is_tended():
		healer.tick(0.1)
		t += 0.1
	check(house.is_tended(), "a healer walks in and gets to work (%.0f s)" % t)
	for k: int in 30:
		healer.tick(0.1)
	check(healer.global_position.distance_to(house.tend_point(0)) < 0.8, "kneeling beside the mat")
	check(healer.model().work_animation == healer.model().clip_or(&"tend", &"pray"), "tending")
	check(not healer.shun(sick.global_position), "and not shrinking from the sick")


func test_tending_and_herbs_save_lives() -> void:
	var w := _world()
	var player: Settlement = w.player
	var house := player.build_now(BuildingDefs.Kind.PEST_HOUSE, Vector3(-30, 5, -30)) as PestHouse
	var sick := _person(w, house.bed_point(0), "Yaw")
	sick.health = Villager.Health.SICK
	house.admit(sick)
	sick.sickbed = house
	var base := Balance.PLAGUE_DEATH_CHANCE
	check(is_equal_approx(Pestilence.tended_death_chance(sick, base), base), "untended, the odds are the usual ones")
	var healer := _person(w, house.tend_point(0), "Esi")
	healer.set_job(Jobs.Job.HEALER, house.global_position, house)
	healer.state = Villager.State.WORKING
	check(house.is_tended(), "a healer at work")
	var bare := Pestilence.tended_death_chance(sick, base)
	check(is_equal_approx(bare, 1.0 - (1.0 - base) * (1.0 + Balance.HEAL_BONUS * 0.5)), "tended without herbs, they live a little more often (%.2f)" % bare)
	player.stock["herbs"] = 2
	var herbed := Pestilence.tended_death_chance(sick, base)
	check(is_equal_approx(herbed, 1.0 - (1.0 - base) * (1.0 + Balance.HEAL_BONUS)), "with herbs, the full help (%.2f)" % herbed)
	check(player.stock.herbs == 1, "and a herb is used up")
