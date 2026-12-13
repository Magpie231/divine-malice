extends TestCase
## The good god's army: defenders trained from the village's adults, who
## stand guard and fight off armed intruders.


## Flat ground at 5 m, 120 m across. The player's store at (-45, 0) and
## the good village's at (45, 0), with a barracks for the player.
func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 64
	terrain.cell_size = 2.0
	terrain.verts_per_side = 65
	terrain.half_extent = 64.0
	terrain.heights.resize(65 * 65)
	for j: int in 65:
		for i: int in 65:
			var p := Vector2(i * 2.0 - 64.0, j * 2.0 - 64.0)
			terrain.heights[j * 65 + i] = 5.0 if absf(p.x) < 60.0 and absf(p.y) < 60.0 else -10.0
	add(terrain)
	var player := Settlement.new()
	player.terrain = terrain
	player.set_physics_process(false)
	add(player)
	Settlement.player = player
	player.build_storehouse(Vector3(-45, 5, 0))
	var site := player.place_site(BuildingDefs.Kind.BARRACKS, Vector3(-30, 5, -20))
	var barracks := BuildingDefs.create(BuildingDefs.Kind.BARRACKS, terrain) as Barracks
	site.completed.emit(site, barracks)
	site.queue_free()
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(45, 5, 0))
	var god := GoodGod.new()
	god.settlement = rival
	god.set_physics_process(false)
	add(god)
	# Processing comes back on when a node is ready; these tests step by hand.
	for node: Node in [player, rival, god]:
		node.set_physics_process(false)
	return {"terrain": terrain, "player": player, "rival": rival, "god": god, "barracks": barracks}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := -1) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _run(people: Array, seconds: float, step := 0.1) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in people:
			if is_instance_valid(v) and v.is_alive() and not v.is_held:
				v.tick(step)
		t += step


func _armed(w: Dictionary, count: int) -> Array[Villager]:
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	god.set_physics_process(false)
	rival.add_resource("food", 200)
	rival.belief = 200.0
	for k: int in count + 3:
		_person(rival, Vector3(45 + k * 2, 5, 6), "Good%d" % k)
	var trained: Array[Villager] = []
	for _k: int in count:
		var d := god.train_defender()
		if d:
			trained.append(d)
	return trained


func test_the_good_god_trains_an_army() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	god.set_physics_process(false)
	for k: int in 8:
		_person(rival, Vector3(45 + k * 2, 5, 6), "Good%d" % k)
	var praying := _person(rival, Vector3(40, 5, 8), "Pious")
	praying.set_job(Jobs.Job.WORSHIPPER, Vector3(40, 5, 8))
	rival.belief = 0.0
	rival.add_resource("food", 200)
	check(god.train_defender() == null, "no belief, no army")
	rival.belief = 200.0
	var target := god.army_target()
	check(target >= 3, "a village of nine wants a few defenders (%d)" % target)
	for _k: int in 20:
		god.train_defender()
	check(god.defenders().size() == target, "it trains up to its target and stops (%d)" % god.defenders().size())
	check(praying.job == Jobs.Job.WORSHIPPER, "worshippers keep praying")
	check(rival.belief < 200.0, "and the army costs belief")


func test_no_army_while_food_runs_short() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	god.set_physics_process(false)
	for k: int in 6:
		_person(rival, Vector3(45 + k * 2, 5, 6), "Good%d" % k)
	rival.belief = 200.0
	check(god.train_defender() == null, "nobody is taken off the fields while the store is bare")


func test_defenders_go_for_soldiers_on_their_land_and_stand_their_ground() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	var guards := _armed(w, 3)
	check(guards.size() == 3, "three defenders (%d)" % guards.size())
	var visitor := _person(player, Vector3(40, 5, -6), "Visitor")
	check(god.call_to_arms() == 0, "an unarmed visitor raises no alarm")
	var raider := _person(player, Vector3(-30, 5, -20), "Spear", 0)
	raider.set_job(Jobs.Job.SOLDIER, raider.global_position, w.barracks)
	raider.set_recruit(false)  # Trained already.
	check(god.call_to_arms() == 0, "soldiers at home are no business of theirs")
	raider.global_position = Vector3(36, 5, -4)
	var called := god.call_to_arms()
	check(called == 3, "a soldier on their land calls out every defender (%d; intruder %s; states %s)" % [called, raider.is_armed_intruder_in(rival), guards.map(func(g: Villager) -> String: return Villager.State.keys()[g.state])])
	for g in guards:
		check(g.is_defending(), "%s goes to fight" % g.villager_name)
	raider.raid(Vector3(45, 5, 0))
	god.scatter_from_raiders()
	for g in guards:
		check(g.is_defending(), "%s doesn't run" % g.villager_name)
	_run(guards, 0.5)
	for g in guards:
		check(g._foe == raider, "%s goes for the soldier, not the visitor" % g.villager_name)
	check(is_instance_valid(visitor) and visitor.is_alive(), "who is left alone")


func test_defenders_win_a_fair_fight_with_their_god_behind_them() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var guards := _armed(w, 3)
	var raiders: Array[Villager] = []
	for k: int in 3:
		var r := _person(player, Vector3(30, 5, -4 + k * 3), "Raider%d" % k, 0)
		r.set_job(Jobs.Job.SOLDIER, r.global_position, w.barracks)
		r.set_recruit(false)  # Trained already.
		r.raid(Vector3(45, 5, 0))
		raiders.append(r)
	var god: GoodGod = w.god
	god.call_to_arms()
	var everyone: Array = []
	everyone.append_array(guards)
	everyone.append_array(raiders)
	_run(everyone, 40.0)
	var raiders_left := raiders.filter(func(v: Villager) -> bool: return v.is_alive()).size()
	var guards_left := guards.filter(func(v: Villager) -> bool: return v.is_alive()).size()
	check(raiders_left == 0, "the raiders are beaten (%d left)" % raiders_left)
	check(guards_left >= 2, "the shields keep most defenders alive (%d left)" % guards_left)


## An army of [param count], with enough villagers behind it that the
## good god wants that many.
func _big_army(w: Dictionary, count: int) -> Array[Villager]:
	for k: int in ceili(count / Balance.GOOD_ARMY_SHARE):
		_person(w.rival, Vector3(40 + k * 1.5, 5, -8), "Extra%d" % k)
	return _armed(w, count)


func test_the_good_god_sends_raiding_parties() -> void:
	var w := _world()
	var god: GoodGod = w.god
	var rival: Settlement = w.rival
	var player: Settlement = w.player
	await tree.process_frame
	var army := _big_army(w, 6)
	check(army.size() >= 5, "an army to send (%d)" % army.size())
	var belief := rival.belief
	var party := god.send_raid()
	check(party.size() == Balance.GOOD_RAID_FIRST_PARTY, "the first party is small (%d)" % party.size())
	check_near(rival.belief, belief - Balance.GOOD_RAID_COST, 0.01, "and costs belief")
	for v in party:
		check(v.is_raiding() and not v.is_defending() and v._raid_target == player, "%s is off to raid the evil village" % v.villager_name)
	check(god.defenders_at_home().size() == army.size() - party.size(), "the rest stay on guard")
	var second := god.send_raid()
	check(second.size() == mini(Balance.GOOD_RAID_FIRST_PARTY + 1, (army.size() - party.size()) / 2), "each party is bigger, but never more than half the guard (%d)" % second.size())
	_run(party, 30.0)
	check(player.in_influence(party[0].global_position), "they reach the evil god's land")


func test_no_raid_without_an_army_or_belief() -> void:
	var w := _world()
	var god: GoodGod = w.god
	var rival: Settlement = w.rival
	await tree.process_frame
	_armed(w, Balance.GOOD_RAID_MIN_ARMY - 1)
	check(god.send_raid().is_empty(), "too few defenders to spare any")
	_armed(w, 3)
	rival.belief = Balance.GOOD_RAID_COST - 1.0
	check(god.send_raid().is_empty(), "nor without the belief to bless them")


func test_soldiers_at_home_rally_and_raiders_spare_women_and_children() -> void:
	var w := _world()
	var player: Settlement = w.player
	var barracks: Barracks = w.barracks
	await tree.process_frame
	var guard := _person(player, Vector3(-30, 5, -12), "Guard")
	guard.female = false
	guard.set_job(Jobs.Job.SOLDIER, barracks.global_position, barracks)
	guard.set_recruit(false)  # Trained already.
	var child := _person(player, Vector3(-44, 5, 8), "Small")
	child.is_child = true
	child.age = 0.0
	var woman := _person(player, Vector3(-46, 5, 8), "Woman")
	woman.female = true
	var man := _person(player, Vector3(-40, 5, 20), "Man")
	man.female = false
	_big_army(w, 4)
	var raider: Villager = (w.god as GoodGod).send_raid()[0]
	raider.global_position = Vector3(-45, 5, 6)
	check(raider.is_armed_intruder_in(player), "a raider on the evil god's land")
	check(player.call_to_arms() == 1 and guard.is_defending(), "the soldier at the barracks goes to meet them")
	var foe := raider._pick_foe()
	check(foe == man or foe == guard, "the raiders pass over the woman and the child beside them for a man (%s)" % (foe.villager_name if foe else "nobody"))
	check(player.scatter_from_raiders() >= 1, "and the evil god's people run from them")
	man.die("splat")
	guard.die("splat")
	check(raider._pick_foe() == null, "with only a woman and a child left, nobody is struck")
	var extra := _person(player, Vector3(-44, 5, 4), "Last")
	extra.female = false
	check(raider._pick_foe() == null, "nor the last man in a village of three")


func test_the_evil_gods_soldiers_go_for_women_and_children_first() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var player: Settlement = w.player
	await tree.process_frame
	var soldier := _person(player, Vector3(40, 5, 0), "Brute")
	soldier.set_job(Jobs.Job.SOLDIER, Vector3(40, 5, 0))
	var man := _person(rival, Vector3(43, 5, 0), "Near")
	man.female = false
	var woman := _person(rival, Vector3(52, 5, 0), "Further")
	woman.female = true
	soldier.raid(Vector3(45, 5, 0))
	check(soldier._pick_foe() == woman, "a woman a little further off is chosen over the man beside them")
	woman.global_position = Vector3(40 + Balance.PREY_PREFERENCE + 10.0, 5, 0)
	check(soldier._pick_foe() == man, "but not one far out of the way")


func test_defenders_walk_back_to_their_posts() -> void:
	var w := _world()
	var god: GoodGod = w.god
	await tree.process_frame
	var army := _armed(w, 2)
	var d := army[0]
	d.global_position = Vector3(-20, 5, 0)
	d.state = Villager.State.IDLE
	god.recall_soldiers()
	check(d.state == Villager.State.MOVING and d.job == Jobs.Job.SOLDIER, "an idle defender far from their post heads back, still a defender")
	_run([d], 40.0)
	# The post is near this test island's cliff edge, so the path stops a little short.
	check(d._flat(d.global_position, d.work_center) < 6.0, "and gets there (%.1f m off, state %d)" % [d._flat(d.global_position, d.work_center), d.state])


func test_good_raiders_save_two_souls_each_then_go_home() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	_big_army(w, 4)
	var raider: Villager = (w.god as GoodGod).send_raid()[0]
	var victim := _person(player, Vector3(-45, 5, 6), "Victim")
	raider.global_position = Vector3(-45, 5, 5)
	var heard: Array[String] = []
	var on_message := func(text: String) -> void: heard.append(text)
	tree.root.get_node("Events").message.connect(on_message)
	for _k: int in 60:
		if not victim.is_alive():
			break
		raider._strike(victim)
	tree.root.get_node("Events").message.disconnect(on_message)
	check(not victim.is_alive() and victim.cause_of_death == "saved", "a blow from the faithful saves a soul")
	var about := heard.filter(func(t: String) -> bool: return t.contains("Victim"))
	check(about.size() == 1, "and the village hears of it once (%d)" % about.size())
	check(victim.can_rise(), "the saved can still be raised")
	raider._raid_kills = Balance.GOOD_RAID_KILLS
	raider.tick(0.1)
	check(not raider.is_raiding() and raider.job == Jobs.Job.SOLDIER, "two souls saved, the raider heads home")


func test_women_never_join_an_army() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var woman := _person(player, Vector3(-30, 5, -20), "Ama", 1)
	check(Jobs.give_order(woman, w.barracks, w.barracks.global_position) == Jobs.Job.NONE, "the barracks turn a woman away")
	check(woman.job != Jobs.Job.SOLDIER, "she is no soldier")
	woman.set_job(Jobs.Job.SOLDIER, woman.global_position, w.barracks)
	woman.set_recruit(false)  # Trained already.
	check(woman.job != Jobs.Job.SOLDIER, "however she is told")
	Jobs.assign_from_drop(woman, w.barracks.global_position)
	check(woman.job != Jobs.Job.SOLDIER, "even set down at the door")
	var man := _person(player, Vector3(-30, 5, -18), "Kofi", 0)
	check(Jobs.give_order(man, w.barracks, w.barracks.global_position) == Jobs.Job.SOLDIER, "a man is taken")
	var trained := _armed(w, 6)
	check(trained.size() > 0, "the good god arms some of its people (%d)" % trained.size())
	check(trained.all(func(v: Villager) -> bool: return not v.female), "and only its men")
	var spawned := player.spawn_villager(Vector3(-30, 5, -16), Jobs.Job.SOLDIER, "Drafted", false, 1)
	check(not spawned.female, "a soldier is always a man")


func test_raids_grow_with_the_evil_village() -> void:
	var w := _world()
	var god: GoodGod = w.god
	var rival: Settlement = w.rival
	var player: Settlement = w.player
	await tree.process_frame
	var army := _big_army(w, 8)
	check(god.threat_level() == 0.0, "a small village is no threat (%.1f)" % god.threat())
	var calm_party := god.raid_party_size(army.size())
	var calm_wait := god.raid_interval()
	var calm_army := god.army_target()
	for k: int in 30:
		var v := _person(player, Vector3(-50 + (k % 10) * 2.0, 5, -30 + (k / 10) * 2.0), "Follower%d" % k, 0 if k < 10 else -1)
		if k < 6:
			v.set_job(Jobs.Job.SOLDIER, w.barracks.global_position, w.barracks)
			v.set_recruit(false)  # Trained already.
	check(god.threat_level() >= 2.0, "thirty more people and six soldiers are a threat (%.1f)" % god.threat_level())
	check(god.raid_interval() < calm_wait, "raids come sooner (%.0f s, from %.0f)" % [god.raid_interval(), calm_wait])
	check(god.raid_party_size(army.size()) > calm_party, "in bigger parties (%d, from %d)" % [god.raid_party_size(army.size()), calm_party])
	var party := god.send_raid()
	check(not party.is_empty() and party[0].raid_quota > Balance.GOOD_RAID_KILLS, "who stay to save more souls each")
	check(party[0].raid_time_limit > Balance.GOOD_RAID_TIME, "and stay longer")
	var houses := rival.houses().size()
	var people := rival.villagers.size()
	god._notice_threat()
	check(rival.houses().size() == houses + 2, "the good god raises a house for each level (%d)" % (rival.houses().size() - houses))
	check(rival.villagers.size() == people + Balance.THREAT_VOLUNTEERS * 2, "volunteers arrive for each level noticed (%d)" % (rival.villagers.size() - people))
	check(rival.villagers.slice(people).all(func(v: Villager) -> bool: return not v.female), "men, ready for spears")
	check(god.army_target() > calm_army, "and the good god wants a bigger army (%d, from %d)" % [god.army_target(), calm_army])
	god._notice_threat()
	check(rival.villagers.size() == people + Balance.THREAT_VOLUNTEERS * 2, "but only once per level")


func test_a_farmer_armed_leaves_his_field_to_a_woman() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	await tree.process_frame
	god.set_physics_process(false)
	rival.add_resource("food", 200)
	rival.belief = 200.0
	var farmer := _person(rival, Vector3(45, 5, 6), "Farmer", 0)
	farmer.set_job(Jobs.Job.FARMER, Vector3(50, 5, 10))
	var woodcutter := _person(rival, Vector3(47, 5, 6), "Woodcutter", 0)
	woodcutter.set_job(Jobs.Job.WOODCUTTER, Vector3(40, 5, 10))
	var wife := _person(rival, Vector3(49, 5, 6), "Wife", 1)
	var worshipper := _person(rival, Vector3(51, 5, 6), "Pious", 1)
	worshipper.set_job(Jobs.Job.WORSHIPPER, Vector3(45, 5, -4))
	for k: int in 4:
		var kid := _person(rival, Vector3(45 + k * 2, 5, 12), "Child%d" % k)
		kid.is_child = true
		kid.age = 0.0
	check(god.train_defender() == woodcutter, "the woodcutter is armed before the farmer")
	check(god.army_target() > 1, "room for two (%d of %d adults)" % [god.army_target(), rival.adult_count()])
	check(god.train_defender() == farmer, "then the farmer")
	check(wife.job == Jobs.Job.FARMER and wife.work_center.distance_to(Vector3(50, 5, 10)) < 0.5, "and his field passes to a woman")


func test_the_good_village_builds_a_pest_house_when_the_plague_comes() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	rival.add_resource("wood", 200)
	rival.add_resource("stone", 200)
	rival.add_resource("food", 200)
	var builder := _person(rival, Vector3(40, 5, 6), "Ayo")
	await tree.process_frame
	check(god.plan_pest_house() == null, "no plague, no pest house")
	var sick := _person(rival, Vector3(42, 5, 4), "Bisi")
	sick.health = Villager.Health.SICK
	sick.health_time = 1000.0
	var site := god.plan_pest_house()
	check(site != null and site.kind == BuildingDefs.Kind.PEST_HOUSE, "the plague comes, and they set out a pest house")
	if site == null:
		return
	check(site.global_position.distance_to(rival.storehouse.global_position) >= 25.0, "at a polite distance from the homes")
	check(god.plan_pest_house() == null, "one is enough")
	check(builder.job == Jobs.Job.BUILDER, "and someone is set to build it")
	var built := []
	site.completed.connect(func(_s: Variant, b: Node3D) -> void: built.append(b))
	check(sick.job != Jobs.Job.BUILDER, "though not the one who's sick")
	_run([builder, sick], 400.0, 0.25)
	check(rival.pest_houses().size() == 1, "which they do")
	if rival.pest_houses().is_empty():
		return
	var other := _person(rival, Vector3(44, 5, 4), "Chidi")
	other.health = Villager.Health.SICK
	other.health_time = 1000.0
	other.on_sicken()
	check(other.sickbed == rival.pest_houses()[0], "and the next to fall sick takes a mat there")


func test_awe_and_wrecked_buildings_bring_the_next_raid_forward() -> void:
	var w := _world()
	var rival: Settlement = w.rival
	var god: GoodGod = w.god
	var well := rival.build_well(Vector3(35, 5, -10))
	var house := rival.build_house(Vector3(35, 5, 10))
	god._raid_timer = 400.0
	check(not god._nurse_grievance(1.0), "a quiet village bears no grudge")
	rival.awe += Balance.GOOD_GRIEVANCE_RAID * 0.5
	check(not god._nurse_grievance(1.0), "a little awe is borne")
	check(god.grievance > 0.0, "but remembered (%.3f)" % god.grievance)
	rival.buildings.erase(well)
	rival.buildings.erase(house)
	check(god._nurse_grievance(1.0), "losing buildings as well is too much")
	check(is_equal_approx(god._raid_timer, Balance.GOOD_VENGEANCE_DELAY), "the next raid comes soon (%.0f s)" % god._raid_timer)
	check(god.grievance == 0.0, "and the grudge starts again")
