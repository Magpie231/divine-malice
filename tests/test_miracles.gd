extends TestCase
## Fire, the fireball and lightning, and casting miracles.


## A round island of [param radius] metres, with beaches, in a square sea.
func _world(radius := 50.0, cells := 64) -> Dictionary:
	var terrain := Terrain.new()
	var verts := cells + 1
	var half := cells * 1.0
	terrain.cells = cells
	terrain.cell_size = 2.0
	terrain.verts_per_side = verts
	terrain.half_extent = half
	terrain.heights.resize(verts * verts)
	for j: int in verts:
		for i: int in verts:
			var p := Vector2(i * 2.0 - half, j * 2.0 - half)
			# Flat ground, then a beach sloping into the sea.
			terrain.heights[j * verts + i] = clampf((radius - p.length()) * 0.5, -10.0, 5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(0, 5, 0))
	var fire := FireSystem.new()
	fire.set_physics_process(false)
	fire._rng.seed = 7
	add(fire)
	return {"terrain": terrain, "settlement": settlement, "fire": fire}


func _fed(settlement: Settlement, at: Vector3, villager_name: String) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name)
	v.hunger = -1000.0
	return v


func _tree_at(p: Vector3) -> TreeProp:
	var tree_prop := TreeProp.new()
	tree_prop.position = p
	add(tree_prop)
	return tree_prop


## Runs the fire until nothing burns (or [param limit] seconds pass).
func _burn(fire: FireSystem, limit := 300.0) -> void:
	var t := 0.0
	while t < limit and fire.burning_count() > 0:
		fire.step(0.25)
		t += 0.25


func _row(from: Vector3, count: int, spacing: float) -> Array[TreeProp]:
	var trees: Array[TreeProp] = []
	for k: int in count:
		trees.append(_tree_at(from + Vector3(k * spacing, 0, 0)))
	return trees


func _charred(trees: Array[TreeProp]) -> int:
	var n := 0
	for t in trees:
		if t.charred:
			n += 1
	return n


func test_fire_spreads_through_trees_and_burns_out() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	var trees := _row(Vector3(-20, 5, 20), 6, 4.0)
	var loner := _tree_at(Vector3(-20, 5, -30))
	await tree.process_frame
	var wood_before := trees[0].wood
	check(fire.ignite(trees[0]), "a tree catches fire")
	check(not fire.ignite(trees[0]), "but not twice")
	_burn(fire)
	check(_charred(trees) >= 5, "the fire runs along the row (%d of 6 burned)" % _charred(trees))
	check(not loner.charred, "a tree far away is untouched")
	check(fire.burning_count() == 0, "and then it burns out")
	check(trees[0].wood < wood_before and trees[0].wood > 0, "a burnt tree keeps a little wood")
	check(trees[0].flammability() == 0.0, "and won't burn again")


func test_rain_damps_fire() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	fire.wetness = 1.0
	var trees := _row(Vector3(-20, 5, 20), 6, 4.0)
	await tree.process_frame
	fire.ignite(trees[0])
	_burn(fire)
	check(_charred(trees) <= 2, "in the rain the fire barely spreads (%d of 6 burned)" % _charred(trees))


func test_wind_carries_fire_downwind() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	fire.wind = Vector2(12.0, 0.0)
	var downwind := 0
	var upwind := 0
	for trial: int in 8:
		var source := _tree_at(Vector3(0, 5, 25))
		var east := _tree_at(Vector3(12, 5, 25))
		var west := _tree_at(Vector3(-12, 5, 25))
		await tree.process_frame
		fire.ignite(source)
		_burn(fire)
		downwind += 1 if east.charred else 0
		upwind += 1 if west.charred else 0
		for t in [source, east, west]:
			t.free()
	check(downwind >= 6, "fire leaps downwind (%d of 8)" % downwind)
	check(upwind <= 2, "but rarely upwind (%d of 8)" % upwind)


func test_fireball_blast() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var centre := Vector3(15, 5, 15)
	var victim := _fed(settlement, centre + Vector3(1, 0, 0), "Wat")
	var flung := _fed(settlement, centre + Vector3(5, 0, 0), "Agnes")
	var witness := _fed(settlement, centre + Vector3(-30, 0, 0), "Bram")
	var near_tree := _tree_at(centre + Vector3(0, 0, 4))
	var far_tree := _tree_at(centre + Vector3(0, 0, 25))
	await tree.process_frame
	MiracleEffects.fireball_blast(settlement.get_parent(), centre)
	check(not victim.is_alive() and victim.cause_of_death == "burned", "the villager at the centre is burned to death")
	check(flung.is_alive() and flung.state == Villager.State.AIRBORNE, "one nearby is flung through the air")
	check(fire.is_burning(near_tree), "a tree in the blast catches fire")
	check(not fire.is_burning(far_tree), "one outside it doesn't")
	check(witness.fear > 0.2, "onlookers are terrified (%.2f)" % witness.fear)


func test_thrown_fireball_bursts_where_it_lands() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	var target := _tree_at(Vector3(-15, 5, -15))
	await tree.process_frame
	var ball := Fireball.new()
	add(ball)
	ball.global_position = Vector3(-15, 14, -12)
	ball.grab()
	ball.release(Vector3.ZERO)
	var frames := 0
	while is_instance_valid(ball) and frames < 300:
		await tree.physics_frame
		frames += 1
	check(not is_instance_valid(ball), "the fireball bursts on landing")
	check(fire.is_burning(target), "and sets the tree beside it alight")


func test_fireball_fizzles_in_the_sea() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	var ball := Fireball.new()
	add(ball)
	ball.global_position = Vector3(58, 2, 0)
	ball.grab()
	ball.release(Vector3.ZERO)
	var frames := 0
	while is_instance_valid(ball) and frames < 300:
		await tree.physics_frame
		frames += 1
	check(not is_instance_valid(ball), "a fireball in the sea goes out")
	check(fire.burning_count() == 0, "without setting anything alight")


func test_lightning_kills_and_ignites() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var at := Vector3(-10, 5, 10)
	var victim := _fed(settlement, at, "Ned")
	var safe := _fed(settlement, at + Vector3(12, 0, 0), "Peg")
	var tree_prop := _tree_at(at + Vector3(1.5, 0, 0))
	await tree.process_frame
	var rng := RandomNumberGenerator.new()
	MiracleEffects.lightning_strike(settlement.get_parent(), at, rng)
	check(not victim.is_alive() and victim.cause_of_death == "lightning", "lightning kills where it strikes")
	check(safe.is_alive(), "but not someone a few strides away")
	check(fire.is_burning(tree_prop), "and sets a tree beside it alight")


func _run_burning(fire: FireSystem, v: Villager, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		fire.step(0.1)
		if v.is_alive():
			v.tick(0.1)
		t += 0.1


func test_burning_villager_near_the_shore_runs_into_the_sea() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	var lucky := _fed(w.settlement, Vector3(38, 5, 0), "Kit")
	await tree.process_frame
	check(fire.ignite(lucky), "a villager catches fire")
	check(lucky.burning and lucky.fear > 0.5, "and is terrified")
	_run_burning(fire, lucky, 12.0)
	check(lucky.is_alive() and not lucky.burning, "near the shore they throw themselves in the sea and live")
	lucky.global_position = Vector3(30, 5, 0)
	check(fire.ignite(lucky), "and can catch fire again afterwards")


func test_burning_villager_far_inland_burns_to_death() -> void:
	var w := _world(110.0, 128)
	var fire: FireSystem = w.fire
	var doomed := _fed(w.settlement, Vector3(-4, 5, 6), "Hob")
	await tree.process_frame
	fire.ignite(doomed)
	_run_burning(fire, doomed, 12.0)
	check(not doomed.is_alive() and doomed.cause_of_death == "burned", "far inland they burn to death")


func test_buildings_burn() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var house := settlement.build_house(Vector3(20, 5, -10))
	var dweller := _fed(settlement, Vector3(20, 5, -4), "Mab")
	house.move_in(dweller)
	var field := settlement.build_field(Vector3(-20, 5, -20))
	settlement.stock["food"] = 100
	await tree.process_frame
	check(fire.ignite(house), "a house catches fire")
	check(fire.ignite(field), "so does a field")
	check(fire.ignite(settlement.storehouse), "and the storehouse")
	_burn(fire)
	await tree.process_frame
	check(not is_instance_valid(house), "the house burns down")
	check(not dweller.has_home(), "leaving its family homeless")
	check(not field.can_be_worked() and field.fallow_time > 0.0, "the field lies fallow")
	field._physics_process(Balance.FIELD_REGROW_TIME + 1.0)
	check(field.can_be_worked(), "and grows back in time")
	check(is_instance_valid(settlement.storehouse), "the storehouse survives")
	check(settlement.stock.food == 60, "but loses some of the stock (%d food left)" % settlement.stock.food)
	check(not fire.ignite(settlement.storehouse), "and can't burn again straight away")


func test_casting_costs_belief_and_needs_influence() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var caster := MiracleCaster.new()
	caster.settlement = settlement
	add(caster)
	await tree.process_frame
	settlement.belief = 20.0
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.LIGHTNING))
	check(caster.selected_kind() == MiracleDefs.Kind.LIGHTNING, "lightning is in hand")
	check(caster.cast(Vector3(10, 5, 10)) == true, "it strikes inside the god's influence")
	check_near(settlement.belief, 20.0 - Balance.LIGHTNING_COST, 0.01, "and costs belief")
	check(caster.cast(Vector3(10, 5, 10)) == null, "with too little belief it fails")
	settlement.belief = 100.0
	check(caster.cast(Vector3(200, 0, 200)) == null, "it can't strike outside the god's influence")
	check_near(settlement.belief, 100.0, 0.01, "and a failed cast costs nothing")
	caster.select(caster.selected)
	check(caster.selected == -1, "choosing it again puts it away")
	# The plague alone goes beyond the god's influence, at twice the price.
	var pest := Pestilence.new()
	add(pest)
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.PESTILENCE))
	check_near(caster.cost_at(Vector3(200, 0, 200)), Balance.PESTILENCE_COST * Balance.FAR_CAST_COST, 0.01, "Pestilence costs more far away")
	check(caster.cast(Vector3(200, 0, 200)) != null, "but it can be sent there")
	check_near(settlement.belief, 100.0 - Balance.PESTILENCE_COST * Balance.FAR_CAST_COST, 0.01, "at twice the price")


func test_switching_miracle_stops_repeat_strikes() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var caster := MiracleCaster.new()
	caster.settlement = settlement
	add(caster)
	await tree.process_frame
	settlement.belief = 200.0
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.LIGHTNING))
	caster._striking = true  # As if the button were held.
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.FIREBALL))
	for _k: int in 5:
		caster._process(0.5)
	check_near(settlement.belief, 200.0, 0.01, "taking up another miracle mid-strike casts nothing")


func test_a_burning_villager_keeps_running_whatever_happens() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var fire: FireSystem = w.fire
	var v := _fed(settlement, Vector3(-10, 5, 0), "Hob")
	var tree_prop := _tree_at(Vector3(-30, 5, 10))
	await tree.process_frame
	fire.ignite(v)
	v.set_job(Jobs.Job.WOODCUTTER, tree_prop.global_position)
	check(v.state == Villager.State.MOVING and v.work_target == null, "a new job doesn't stop them panicking")
	v.knock(Vector3(0, 4, 0))
	v._stand_up()
	check(v.burning and v.state == Villager.State.MOVING and v.work_target == null, "nor does landing after being knocked down")


func test_villagers_at_the_waters_edge_dont_catch_fire() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	var fisher := _fed(w.settlement, Vector3(48, 5, 0), "Kit")
	await tree.process_frame
	check(not fire.ignite(fisher), "someone with a foot in the sea won't burn")


func test_fire_goes_out_in_the_sea_and_doesnt_jump_up() -> void:
	var w := _world()
	var fire: FireSystem = w.fire
	var log_prop := _tree_at(Vector3(-20, 5, -20))
	var torch := _tree_at(Vector3(10, 5, -20))
	var below := _tree_at(Vector3(10, 5, -18))
	await tree.process_frame
	fire.ignite(log_prop)
	log_prop.global_position = Vector3(60, -4, 0)
	fire.step(0.25)
	check(not fire.is_burning(log_prop) and not log_prop.charred, "a burning log thrown in the sea goes out")
	fire.ignite(torch)
	torch.global_position = Vector3(10, 30, -20)
	for _k: int in 40:
		fire.step(0.25)
	check(not below.charred and not fire.is_burning(below), "a burning tree held high doesn't set fire to what's below")


func test_every_miracle_with_a_place_shows_its_reach() -> void:
	var island_wide := [MiracleDefs.Kind.HEATWAVE, MiracleDefs.Kind.FOG, MiracleDefs.Kind.COLD_SNAP]
	for kind: MiracleDefs.Kind in MiracleDefs.PICK:
		var reach := MiracleDefs.reach(kind)
		if MiracleDefs.cast_style(kind) == MiracleDefs.Cast.DRAG or kind in island_wide:
			check(reach == 0.0, "%s has no ring" % MiracleDefs.display_name(kind))
		else:
			check(reach > 0.0, "%s shows its reach" % MiracleDefs.display_name(kind))
	check(MiracleDefs.reach(MiracleDefs.Kind.HELLFIRE) == Balance.HELLFIRE_RADIUS, "Hellfire's ring is as wide as the stones fall")


func test_the_targeting_ring_follows_the_hand_and_says_why_not() -> void:
	var w := _world()
	var settlement: Settlement = w.settlement
	var caster := MiracleCaster.new()
	caster.settlement = settlement
	add(caster)
	await tree.process_frame
	settlement.belief = 100.0
	caster.select(MiracleDefs.PICK.find(MiracleDefs.Kind.LIGHTNING))
	caster.update_aim(Vector3(10, 5, 10), 0.1)
	var ring: TargetRing = caster._ring
	check(ring.visible and ring.radius == Balance.LIGHTNING_IGNITE_RADIUS, "lightning shows a small ring under the hand")
	check(ring.ok and caster.aim_reason() == "", "in its own colour where it can strike")
	check(ring.color == MiracleDefs.color(MiracleDefs.Kind.LIGHTNING), "the miracle's colour")
	var faces := (ring.mesh as ImmediateMesh).get_surface_count()
	check(faces == 2, "a band and a wash inside it (%d surfaces)" % faces)
	caster.update_aim(Vector3(200, 0, 200), 0.1)
	check(caster.aim_reason() == "", "the reason isn't looked at again every frame")
	caster.update_aim(Vector3(200, 0, 200), MiracleCaster.AIM_CHECK)
	check(caster.aim_reason() == Quips.out_of_reach() and not ring.ok, "out of reach, it greys and says why")
	check(caster._why.visible and caster._why.text == Quips.out_of_reach(), "over the hint")
	caster.select(MiracleDefs.PICK.find(MiracleDefs.Kind.RAISE_DEAD))
	caster.update_aim(Vector3(5, 5, 5), 0.1)
	check(ring.radius == Balance.RAISE_RADIUS and caster.aim_reason() == Quips.no_corpses(), "a new miracle is looked at straight away: nobody here to raise")
	caster.select(MiracleDefs.PICK.find(MiracleDefs.Kind.HEATWAVE))
	caster.update_aim(Vector3(5, 5, 5), 0.1)
	check(not ring.visible, "the heatwave covers the island: no ring")
	caster.deselect()
	check(not ring.visible and not caster._why.visible, "putting the miracle away hides it all")


func test_blasts_shake_the_ground_and_scorch_it() -> void:
	var w := _world()
	var world: Node = w.terrain.get_parent()
	await tree.process_frame
	var shakes: Array = []
	var listen := func(point: Vector3, strength: float, _seconds: float) -> void: shakes.append([point, strength])
	Events.shake.connect(listen)
	var before := _scorches(world)
	MiracleEffects.fireball_blast(world, Vector3(0, 5, 20))
	check(shakes.size() == 1 and shakes[0][1] > 0.2, "a fireball shakes the ground")
	check(_scorches(world) == before + 1, "and leaves a burn")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	MiracleEffects.lightning_strike(world, Vector3(-20, 5, 0), rng)
	check(shakes.size() == 2 and shakes[1][1] < shakes[0][1], "lightning shakes it a little")
	check(_scorches(world) == before + 2, "and burns a smaller mark")
	MiracleEffects.fireball_blast(world, Vector3(0, -1, 90))
	check(_scorches(world) == before + 2, "nothing scorches the sea")
	Events.shake.disconnect(listen)


func _scorches(parent: Node) -> int:
	var n := 0
	for child in parent.get_children():
		var mark := child as MeshInstance3D
		if mark and mark.mesh is PlaneMesh and mark.get_meta(&"fx", false):
			n += 1
	return n
