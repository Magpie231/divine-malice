extends TestCase
## Roadmap 80, the last part: the shape of a day. A wash at the well at
## dawn, a meal in the store's shade at midday, and the doorstep at dusk,
## with the children called in and a fire there in the cold season.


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
	var sky := DayNight.new()
	add(sky)
	sky.set_process(false)
	return {"terrain": terrain, "player": player, "life": life, "sky": sky}


func _person(w: Dictionary, at: Vector3, person_name: String, child := false) -> Villager:
	var v: Villager = (w.player as Settlement).spawn_villager(at, Jobs.Job.NONE, person_name, child)
	v.hunger = -1000.0
	v._sleep_offset = 0.0  # Up and abed with the sun exactly.
	v.set_physics_process(false)
	return v


## Sets [param sky] to the first moment of the day for which [param test]
## holds, searching in steps of a tenth of an hour.
func _set_time(sky: DayNight, test: Callable) -> bool:
	for k in 240:
		sky.clock = k / 240.0
		if test.call(sky):
			return true
	return false


func _dawn(sky: DayNight) -> bool:
	return _set_time(sky, func(s: DayNight) -> bool: return not s.is_night() and s.is_night(-0.5))


func _dusk(sky: DayNight) -> bool:
	return _set_time(sky, func(s: DayNight) -> bool: return not s.is_night() and s.is_night(0.5))


func test_a_wash_at_the_well_at_dawn() -> void:
	var w := _world()
	var player: Settlement = w.player
	var life: VillageLife = w.life
	var well := player.build_now(BuildingDefs.Kind.WELL, Vector3(20, 5, 0))
	var v := _person(w, Vector3(28, 5, 4), "Kofi")
	var far := _person(w, Vector3(20 + Balance.WELL_REACH + 10.0, 5, 0), "Far")
	check(_dawn(w.sky), "a dawn to test")
	life.day_shape(player)
	check(v.state == Villager.State.ROUTINE and v.routine == Villager.Routine.WELL and v.routine_at == well, "off to the well first thing")
	check(far.state != Villager.State.ROUTINE, "not from too far off")
	var t := 0.0
	var washed := false
	while t < 30.0 and v.state == Villager.State.ROUTINE:
		v.tick(0.1)
		if v.model().leisure == &"wash":
			washed = true
		t += 0.1
	var d := v.global_position.distance_to(well.global_position)
	check(washed and d < Structure.of(well).reach() + Balance.WELL_RING + 0.6, "washing beside it (%.1f m)" % d)
	check(v.state != Villager.State.ROUTINE and v.routine == Villager.Routine.NONE, "then on with the day (%.1f s)" % t)
	life.day_shape(player)
	check(v.state != Villager.State.ROUTINE, "once a morning")


func test_a_meal_in_the_shade_at_midday() -> void:
	var w := _world()
	var player: Settlement = w.player
	var life: VillageLife = w.life
	var farmer := _person(w, Vector3(10, 5, 10), "Ama")
	farmer.set_job(Jobs.Job.FARMER, Vector3(20, 5, 20))
	farmer.hunger = 0.6
	var soldier := _person(w, Vector3(8, 5, -8), "Kojo")
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(8, 5, -8))
	(w.sky as DayNight).clock = 12.3 / 24.0
	life.day_shape(player)
	check(farmer.state == Villager.State.ROUTINE and farmer.routine == Villager.Routine.MEAL, "workers near the store stop to eat")
	check(soldier.state != Villager.State.ROUTINE, "the army doesn't")
	var food: int = player.stock.food
	var t := 0.0
	while t < 40.0 and farmer.state == Villager.State.ROUTINE:
		farmer.tick(0.1)
		t += 0.1
	check(farmer.state != Villager.State.ROUTINE, "then back to work (%.0f s)" % t)
	check(player.stock.food == food - 1 and farmer.hunger <= 0.0, "fed from the store (%d)" % player.stock.food)
	check(farmer.job == Jobs.Job.FARMER, "still a farmer")


func test_the_doorstep_at_dusk() -> void:
	var w := _world()
	var player: Settlement = w.player
	var life: VillageLife = w.life
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-20, 5, -20)) as House
	var mother := _person(w, Vector3(-10, 5, -10), "Abena")
	var child := _person(w, Vector3(-30, 5, 10), "Kwesi", true)
	house.move_in(mother)
	house.move_in(child)
	var g := VillageLife.Gathering.new()
	g.village = player
	g.kind = VillageLife.Gathering.Kind.PLAY
	g.spot = child.global_position
	child.begin_leisure(Villager.Leisure.PLAY, g, g.spot)
	check(_dusk(w.sky), "a dusk to test")
	life.day_shape(player)
	check(mother.leisure == Villager.Leisure.SIT, "at dusk, the idle sit by their door")
	check(child.leisure == Villager.Leisure.SIT, "and the children are called in from their game")
	var t := 0.0
	while t < 30.0 and mother.model().leisure != &"sit":
		mother.tick(0.1)
		t += 0.1
	var d := mother.global_position.distance_to(house.door_point())
	check(d <= Balance.DOOR_SPREAD + 2.0 and mother.model().leisure == &"sit", "sitting by the door (%.1f m, %.1f s)" % [d, t])
	check(mother.describe().contains("sitting by the door"), "the panel says so")
	(w.sky as DayNight).clock += 0.5  # Next morning... or near enough to midday.
	while (w.sky as DayNight).is_night():
		(w.sky as DayNight).clock += 0.02
	life.day_shape(player)
	check(mother.leisure != Villager.Leisure.SIT, "by day they get up")


func test_a_fire_by_the_door_in_the_hungry_season() -> void:
	var w := _world()
	var player: Settlement = w.player
	var life: VillageLife = w.life
	var seasons := Seasons.new()
	add(seasons)
	seasons.set_physics_process(false)
	seasons.set_season(Seasons.Season.HUNGRY)
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-20, 5, -20)) as House
	var v := _person(w, house.door_point(), "Abena")
	house.move_in(v)
	check(_dusk(w.sky), "a dusk to test")
	life.day_shape(player)
	check(v.leisure == Villager.Leisure.SIT, "sitting out")
	check(life.find_child("DoorFire", false, false) != null, "with a fire, in the cold")
	seasons.set_season(Seasons.Season.RAINS)
	life.day_shape(player)
	check(life.find_child("DoorFire", false, false) == null or life.find_child("DoorFire", false, false).is_queued_for_deletion(), "and none when it's warm")
