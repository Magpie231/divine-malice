extends TestCase
## Roadmap 80, the fourth part: friends and feuds. Grown-ups who spend time
## near each other become friends, walk together, sit together and mourn
## each other; a theft or a slap makes enemies, who go for each other first
## in a riot.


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
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	add(fire)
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


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_time_spent_nearby_makes_friends() -> void:
	var w := _world()
	var player: Settlement = w.player
	var a := _person(w, Vector3(10, 5, 10), "Kofi")
	var b := _person(w, Vector3(16, 5, 10), "Ama")
	var far := _person(w, Vector3(-40, 5, -40), "Far")
	var child := _person(w, Vector3(12, 5, 12), "Little", true)
	var rng := _rng(3)
	var t := 0.0
	while t < Balance.FRIEND_TIME * 20.0 and not a.friends.has(b):
		Friendship.tick(player, Balance.FRIEND_TICK, rng)
		t += Balance.FRIEND_TICK
	check(a.friends.has(b) and b.friends.has(a), "standing about together, they become friends (%.0f s)" % t)
	check(t >= Balance.FRIEND_TIME, "but not at once")
	check(not a.friends.has(far) and far.friends.is_empty(), "nobody far off is anybody's friend")
	check(child.friends.is_empty(), "and children aren't counted")
	check(a.describe().contains("friends with Ama"), "the panel says so (%s)" % a.describe())


func test_friends_walk_together() -> void:
	var w := _world()
	var a := _person(w, Vector3(10, 5, 0), "Kofi")
	var b := _person(w, Vector3(5, 5, 0), "Ama")
	Friendship.befriend(a, b)
	for v: Villager in [a, b]:
		v.state = Villager.State.TO_WORK
		v._dest = Vector3(40, 5, 0)
	check(is_equal_approx(a._pace(), Balance.FRIEND_WAIT_PACE), "the one ahead waits for the other")
	check(b._pace() == 1.0, "the one behind walks on")
	check(a.walking_friend() == b, "they walk together")
	b._dest = Vector3(-40, 5, 0)
	check(a._pace() == 1.0, "going different ways, nobody waits")
	b.global_position = Vector3(9, 5, 0)
	b._dest = a._dest
	check(a._pace() == 1.0, "already together, nobody slows")


func test_a_friends_death_is_mourned() -> void:
	var w := _world()
	var a := _person(w, Vector3(10, 5, 10), "Kofi")
	var b := _person(w, Vector3(20, 5, 10), "Ama")
	var stranger := _person(w, Vector3(12, 5, 14), "Stranger")
	Friendship.befriend(a, b)
	b.die("starved")
	check(a.state == Villager.State.MOURNING and a.bereaved.has("Ama"), "a friend kneels by the body")
	check(stranger.state != Villager.State.MOURNING, "a stranger doesn't")
	Friendship.tidy(a)
	check(a.friends.is_empty(), "the dead are forgotten as friends")


func test_a_theft_is_blamed_on_a_neighbour() -> void:
	var w := _world()
	var player: Settlement = w.player
	var house := player.build_now(BuildingDefs.Kind.HOUSE, Vector3(-20, 5, -20)) as House
	var a := _person(w, Vector3(10, 5, 10), "Kofi")
	var mate := _person(w, Vector3(11, 5, 10), "Mate")
	house.move_in(a)
	house.move_in(mate)
	var b := _person(w, Vector3(20, 5, 10), "Ama")
	var rng := _rng(5)
	var blamed := 0
	var accuser: Villager = null
	for i in 60:
		var who := Friendship.blame_theft(player, rng)
		if who:
			blamed += 1
			accuser = who
	check(blamed > 5 and blamed < 40, "about one theft in three is blamed on someone (%d of 60)" % blamed)
	check(accuser != null and not accuser.enemies.is_empty(), "the accuser has an enemy")
	check(not a.enemies.has(mate) and not mate.enemies.has(a), "nobody blames their own housemate")
	check(a.enemies.has(b) == b.enemies.has(a), "feuds go both ways")


func test_slapped_at_work_beside_someone() -> void:
	var w := _world()
	var a := _person(w, Vector3(10, 5, 10), "Kofi")
	var b := _person(w, Vector3(12, 5, 10), "Ama")
	var c := _person(w, Vector3(30, 5, 10), "Far")
	Friendship.befriend(a, b)
	for v: Villager in [a, b, c]:
		v.set_job(Jobs.Job.FARMER, Vector3(12, 5, 10))
		v.state = Villager.State.WORKING
	check(Gestures.slap(a, Vector3.FORWARD), "slapped")
	check(a.enemies.has(b) and b.enemies.has(a), "they hold it against whoever was working beside them")
	check(not a.friends.has(b), "and the friendship is over")
	check(not a.enemies.has(c), "not against someone far off")


func test_enemies_go_for_each_other_first_in_a_riot() -> void:
	var w := _world()
	var player: Settlement = w.player
	var a := _person(w, Vector3(10, 5, 10), "Kofi")
	var b := _person(w, Vector3(18, 5, 14), "Ama")
	Friendship.make_enemies(a, b)
	a.despair = 0.9
	check(a.join_riot(player.storehouse), "a riot")
	check(a._grudge == b, "they go for their enemy first")
	var t := 0.0
	while t < 20.0 and a._grudge != null:
		a.tick(0.1)
		t += 0.1
	check(a._grudge == null and b.state == Villager.State.AIRBORNE, "and knock them off their feet (%.1f s)" % t)
	check(b.is_alive() and b.fear > 0.0, "harmlessly, if not painlessly")
	check(a.is_rioting(), "then get on with the riot")


func test_friends_sit_together_at_a_show() -> void:
	var w := _world()
	var player: Settlement = w.player
	var life: VillageLife = w.life
	var performer := _person(w, Vector3(10, 5, 0), "Teller")
	var g := VillageLife.Gathering.new()
	g.village = player
	g.kind = VillageLife.Gathering.Kind.STORY
	g.spot = Vector3(10, 5, 0)
	g.performer = performer
	g.time_left = 60.0
	g.members.append(performer)
	life.gatherings.append(g)
	var a := _person(w, Vector3(14, 5, 0), "Kofi")
	var others: Array[Villager] = []
	for i in 3:
		others.append(_person(w, Vector3(16 + i, 5, 4), "Other%d" % i))
	var friend := _person(w, Vector3(10 + Balance.SHOW_REACH * 1.2, 5, 0), "Ama")
	Friendship.befriend(a, friend)
	for v in player.villagers:
		v.idle_for = 10.0
	life._join_shows(player)
	var ia := g.members.find(a)
	var ib := g.members.find(friend)
	check(ia > 0 and ib == ia + 1, "the friend comes from further off and sits beside them (%d, %d)" % [ia, ib])


func test_friends_and_feuds_are_saved() -> void:
	var w := _world()
	var player: Settlement = w.player
	var a := _person(w, Vector3(10, 5, 10), "Kofi")
	var b := _person(w, Vector3(20, 5, 10), "Ama")
	var c := _person(w, Vector3(30, 5, 10), "Yaw")
	Friendship.befriend(a, b)
	Friendship.make_enemies(a, c)
	var save_script: Variant = load("res://scripts/sim/save_game.gd")
	var id := func(n: Variant) -> int: return n.get_instance_id() if n is Object and is_instance_valid(n) else -1
	var people: Array = save_script._capture_people(player, [player], id)
	var by_name := {}
	for p: Dictionary in people:
		by_name[p.name] = p
	check(by_name["Kofi"].get("friends", []) == [b.get_instance_id()], "friends are written down")
	check(by_name["Kofi"].get("enemies", []) == [c.get_instance_id()], "and enemies")
	var fresh := _person(w, Vector3(0, 5, 20), "Fresh")
	save_script._join_person(fresh, by_name["Kofi"], {b.get_instance_id(): b, c.get_instance_id(): c})
	check(fresh.friends.has(b) and fresh.enemies.has(c), "and read back")
