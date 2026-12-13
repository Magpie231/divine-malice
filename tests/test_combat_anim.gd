extends TestCase
## How a fight looks (the combat pass): a blow winds up and lunges, a hit
## knocks the one struck back away from it, a miss is dodged, fighters
## hold a guard between blows instead of working, and the slain topple
## over away from the blow that killed them.


func _model() -> VillagerModel:
	var m := VillagerModel.new()
	add(m)
	return m


## What the fight moves: the custom model's root, or the placeholder rig.
func _body(m: VillagerModel) -> Node3D:
	return m._custom if m._anim else m._rig


func _advance(m: VillagerModel, seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.001:
		m._process(0.02)
		t += 0.02


func test_a_blow_winds_up_then_lunges_then_recovers() -> void:
	var m := _model()
	await tree.process_frame
	m.swing()
	_advance(m, 0.12)
	var back := _body(m).position.z
	check(back > 0.03, "it draws back first (%.2f m)" % back)
	_advance(m, 0.16)
	var lunge := _body(m).position.z
	check(lunge < -0.25, "then lunges at the foe ahead (%.2f m)" % lunge)
	check(_body(m).rotation.x < -0.15, "leaning into it (%.2f)" % _body(m).rotation.x)
	_advance(m, 0.5)
	check(absf(_body(m).position.z) < 0.01, "and comes back to where it stood")


func test_a_champion_swings_harder_and_blows_alternate_sides() -> void:
	var m := _model()
	await tree.process_frame
	m.swing()
	_advance(m, 0.28)
	var soldier := _body(m).position.z
	var side := _body(m).rotation.y
	_advance(m, 0.6)
	m.swing(&"strike", 1.3)
	_advance(m, 0.28)
	check(_body(m).position.z < soldier - 0.05, "a champion's lunge goes further (%.2f against %.2f)" % [_body(m).position.z, soldier])
	check(signf(_body(m).rotation.y) != signf(side), "forehand, then backhand")


func test_a_hit_knocks_them_back_away_from_the_blow() -> void:
	var m := _model()
	await tree.process_frame
	m.hit(Vector3(0, 0, -2))  # From in front.
	_advance(m, VillagerModel.BLOW_LANDS * 0.5)
	check(absf(_body(m).position.z) < 0.01, "nothing until the blow lands")
	_advance(m, VillagerModel.BLOW_LANDS * 0.5 + 0.08)
	check(_body(m).position.z > 0.15, "then knocked back (%.2f m)" % _body(m).position.z)
	if m._anim and m._anim.has_animation("hit"):
		check(m._anim.current_animation == "hit", "the hit clip takes the recoil")
		m._anim.seek(0.08, true)
		var rig := m._custom.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		check(rig.get_bone_pose_rotation(rig.find_bone("Spine")).get_euler().x > 0.15, "the chest rocks back")
	else:
		check(_body(m).rotation.x > 0.15, "rocked back on their heels")
	_advance(m, 0.6)
	check(_body(m).position.length() < 0.01, "and steady again")
	m.hit(Vector3(3, 0, 0), 1.0, 0.0)  # From their right.
	_advance(m, 0.08)
	check(_body(m).position.x < -0.15, "a blow from the side knocks them the other way (%.2f m)" % _body(m).position.x)


func test_a_miss_is_dodged() -> void:
	var m := _model()
	await tree.process_frame
	m.dodge(Vector3(0, 0, -2))
	_advance(m, VillagerModel.BLOW_LANDS + VillagerModel.DODGE_TIME * 0.5)
	check(absf(_body(m).position.x) > 0.3, "a step to the side (%.2f m)" % _body(m).position.x)
	if m._anim and m._anim.has_animation("dodge"):
		check(m._anim.current_animation == "dodge", "the dodge clip takes the duck")
		m._anim.seek(VillagerModel.DODGE_TIME * 0.5, true)
		var rig := m._custom.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var hips := rig.find_bone("Pelvis")
		check(rig.get_bone_pose_position(hips).y < rig.get_bone_rest(hips).origin.y - 0.08, "the hips duck")
	else:
		check(_body(m).position.y < -0.08, "ducking under it")
	_advance(m, 0.4)
	check(_body(m).position.length() < 0.01, "and back")


func test_fighters_in_the_ring_hold_a_guard_and_never_work() -> void:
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
	player.build_storehouse(Vector3(-40, 5, 0))
	var arena := player.build_now(BuildingDefs.Kind.ARENA, Vector3(-20, 5, 20)) as Arena
	arena.set_physics_process(false)
	var life := VillageLife.new()
	add(life)
	life.set_physics_process(false)
	await tree.process_frame
	var men: Array[Villager] = []
	for k: int in 2:
		var v := player.spawn_villager(arena.global_position + Vector3(8, 0, k * 3), Jobs.Job.NONE, "Fighter%d" % k, false, 0)
		v.hunger = -1000.0
		v.set_physics_process(false)
		Jobs.assign_from_drop(v, arena.global_position)
		v.drop_at(arena.global_position)
		for s: int in 20:
			v.tick(0.1)
		men.append(v)
	check(arena.bout, "the fight starts")
	var swung := false
	for s: int in 30:
		arena.step(0.1)
		for v in men:
			v.tick(0.1)
			v._model._process(0.1)
		for v in men:
			if not v.is_alive():
				continue
			check(v._model.is_engaged(), "%s is on guard" % v.villager_name)
			check(not v._model.working, "not at work")
			if v._model._anim:
				check(v._model._anim.current_animation != "work", "and not chopping at the other")
			swung = swung or v._model._swing > 0.0
		if not arena.bout:
			break
	check(swung, "and they swing at each other")


func test_the_slain_topple_away_from_the_blow() -> void:
	var terrain := Terrain.new()
	terrain.cells = 40
	terrain.cell_size = 2.0
	terrain.verts_per_side = 41
	terrain.half_extent = 40.0
	terrain.heights.resize(41 * 41)
	terrain.heights.fill(5.0)
	add(terrain)
	terrain.build()
	var village := Settlement.new()
	village.terrain = terrain
	add(village)
	village.set_physics_process(false)
	village.build_storehouse(Vector3(-20, 5, 0))
	var v := village.spawn_villager(Vector3(0, 5, 0), Jobs.Job.NONE, "Kojo", false, 0)
	v.set_physics_process(false)
	await tree.process_frame
	v.struck_down_from = Vector3(5, 5, 0)  # A blow from the east.
	v.die("slain")
	var back := v.global_basis.y  # Where the top of them goes.
	check(back.x < -0.9, "they go over backwards, away from it (%.2f)" % back.x)
	check(absf(v._model.rotation.x + PI * 0.5) < 0.01, "standing a moment as the blow lands")
	_advance(v._model, VillagerModel.FALL_TIME * 0.5)
	var mid := v._model.rotation.x
	check(mid < -0.5 and mid > -PI * 0.5 + 0.05, "then falling (%.2f)" % mid)
	_advance(v._model, VillagerModel.FALL_TIME * 0.6)
	check(absf(v._model.rotation.x) < 0.01, "and down")
	check(v.struck_down_from == Vector3.INF, "the blow forgotten")
