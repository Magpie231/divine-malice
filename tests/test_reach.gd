extends TestCase
## What the god can do beyond its influence: grab another god's people,
## carry a fireball, earn awe, and what a burning store costs.


## Flat ground at 5 m; the player's store at (-45, 0) (influence to x = 0),
## the good village's at (45, 0).
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	terrain.heights.fill(5.0)
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-45, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Mercy Point"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(45, 5, 0))
	return {"terrain": terrain, "player": player, "rival": rival}


func _person(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func test_the_hand_reaches_their_people_only_in_your_influence() -> void:
	var w := _world()
	var mine := _person(w.player, Vector3(30, 5, 0), "Mine")
	var near := _person(w.rival, Vector3(-10, 5, 0), "Near")
	var far := _person(w.rival, Vector3(40, 5, 0), "Far")
	check(mine.can_grab(), "your own people anywhere")
	check(near.can_grab(), "their people inside your influence")
	check(not far.can_grab(), "but not out among their own")


func test_terror_beyond_your_influence_is_not_awe() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	for k: int in 4:
		_person(rival, Vector3(40 + k, 5, 3), "Kind%d" % k)
	rival.terrify(Vector3(42, 5, 3), Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	check(is_zero_approx(rival.awe), "a storm out there is just weather")
	for v in rival.villagers:
		v.fear = 0.0
	rival.terrify(Vector3(-5, 5, 3), Balance.FEAR_OF_MIRACLE, Balance.MIRACLE_FEAR_RADIUS)
	check(rival.awe > 0.0, "a terror inside your influence, seen from their village, is yours")


func test_a_fireball_goes_out_beyond_your_influence() -> void:
	var w := _world()
	var ball := Fireball.new()
	ball.position = Vector3(-30, 12, 0)
	add(ball)
	ball.grab()
	ball._physics_process(0.016)
	check(not ball.is_queued_for_deletion(), "inside your influence the fireball burns on")
	ball.follow(Vector3(20, 12, 0))
	ball.global_position = Vector3(20, 12, 0)
	ball._physics_process(0.016)
	check(ball.is_queued_for_deletion(), "carried beyond it, it goes out")


func test_a_burning_store_loses_only_its_share() -> void:
	var w := _world()
	var player: Settlement = w.player
	var second := player.build_storehouse(Vector3(-45, 5, 30))
	player.add_resource("wood", 100)
	second.burn_out()
	var expected := 100 - floori(100 * Balance.STOREHOUSE_FIRE_LOSS * 0.5)
	check(player.stock.wood == expected, "one of two stores burns half as much (%d, expected %d)" % [player.stock.wood, expected])
