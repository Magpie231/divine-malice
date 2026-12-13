extends TestCase
## The torture pit and the arena (roadmap 57 and 58): someone set down in
## the pit suffers there until they die of it, the village crowds round to
## watch, and the god drinks it in; a captive is turned once their hope is
## gone. Two men set down in the arena fight until one is dead, and the one
## who walks out is a champion: three soldiers in one, in his own look,
## who does nothing but fight from then on.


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
	player.build_storehouse(Vector3(-40, 5, 0))
	var pit := player.build_now(BuildingDefs.Kind.PIT, Vector3(-20, 5, -20)) as TorturePit
	pit.set_physics_process(false)
	var arena := player.build_now(BuildingDefs.Kind.ARENA, Vector3(-20, 5, 20)) as Arena
	arena.set_physics_process(false)
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	add(rival)
	rival.set_physics_process(false)
	rival.build_storehouse(Vector3(40, 5, 0))
	_person(rival, Vector3(44, 5, 6), "Keeper")  # An empty village would be taken over.
	var life := VillageLife.new()
	add(life)
	life.set_physics_process(false)
	return {"terrain": terrain, "player": player, "rival": rival, "pit": pit, "arena": arena, "life": life}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	v.idle_for = 5.0
	return v


## The hand setting [param v] down gently at [param point], and the drop
## playing out.
func _set_down(v: Villager, point: Vector3) -> void:
	Jobs.assign_from_drop(v, point)
	v.drop_at(point)
	for k: int in 20:
		v.tick(0.1)


## Runs the people and the gatherings for [param seconds].
func _run(people: Array, seconds: float, life: VillageLife) -> void:
	var t := 0.0
	while t < seconds:
		for v: Villager in people:
			if is_instance_valid(v) and v.is_alive():
				v.tick(0.1)
		for g in life.gatherings.duplicate():
			life._tick_gathering(g, 0.1)
		t += 0.1


func _spectacles(life: VillageLife) -> Array:
	return life.gatherings.filter(func(g: VillageLife.Gathering) -> bool: return g.kind == VillageLife.Gathering.Kind.SPECTACLE)


func test_the_pit_and_the_arena_are_built_from_the_menu() -> void:
	var w := _world()
	await tree.process_frame
	for pair: Array in [[BuildingDefs.Kind.PIT, "T", w.pit, "torture pit", "pit"], [BuildingDefs.Kind.ARENA, "X", w.arena, "arena", "arena"]]:
		var at := BuildingDefs.MENU.find(pair[0])
		check(at >= 0 and BuildPlacer.menu_key(at) == pair[1], "%s is in the build menu on %s" % [pair[3], pair[1]])
		check(InputMap.has_action("build_choice_%d" % (at + 1)), "with an action to match")
		check(Settlement.building_word(pair[2]) == pair[3] and SaveGame._type_of(pair[2]) == pair[4], "named for the feed and the save")
	check(SfxSynth.NAMES.has(&"arena_cheer") and Sound.MIX.has(&"arena_cheer"), "the crowd's roar has a sound slot")


func test_one_set_down_in_the_pit_suffers_while_the_village_watches() -> void:
	var w := _world()
	var pit: TorturePit = w.pit
	var player: Settlement = w.player
	var life: VillageLife = w.life
	await tree.process_frame
	var crowd: Array = []
	for k: int in 4:
		crowd.append(_person(player, pit.global_position + Vector3(10 + k, 0, 6), "Watcher%d" % k))
	var far := _person(player, pit.global_position + Vector3(0, 0, Balance.PIT_RADIUS + 12.0), "Far")
	far.idle_for = 0.0  # Not idle long enough to wander over.
	var kofi := _person(player, pit.global_position + Vector3(5, 0, 3), "Kofi")
	check(Jobs.nearest_pen(kofi, pit.global_position) == pit, "the hand over the pit puts him in it")
	_set_down(kofi, pit.global_position)
	check(kofi.state == Villager.State.TORMENTED and kofi.pen == pit and pit.victim == kofi, "set down in the pit, he's in it")
	check(kofi.global_position.y < pit.global_position.y - 0.5, "down in the hole")
	check(kofi.is_alive() and kofi.fear >= 0.9, "alive, and terrified")
	var shows := _spectacles(life)
	check(shows.size() == 1 and shows[0].source == pit, "the idle gather round to watch")
	_run(crowd + [kofi], 12.0, life)
	check(pit.watchers().size() == crowd.size(), "and stand round it looking on (%d)" % pit.watchers().size())
	for v: Villager in crowd:
		check(v.global_position.distance_to(pit.global_position) >= TorturePit.CROWD_RING - 0.6, "%s stands at the rim, not in the pit" % v.villager_name)
	var other := _person(player, pit.global_position + Vector3(-5, 0, 3), "Kwame")
	_set_down(other, pit.global_position)
	check(other.state != Villager.State.TORMENTED and pit.victim == kofi, "one at a time: the next is set down on the ground")
	var near := crowd[0] as Villager
	near.fear = 0.0
	far.fear = 0.0
	near.awe = 0.0
	var belief := player.belief
	pit.step(1.5)
	check(near.fear >= Balance.PIT_FEAR and far.fear < Balance.PIT_FEAR, "those near it stay afraid; those out of earshot don't")
	check(near.awe > 0.0, "the god's people grow in awe")
	check(player.belief > belief, "the crowd wrings belief out of it")
	var t := 0.0
	while kofi.is_alive() and t < Balance.PIT_TIME + 5.0:
		pit.step(0.5)
		t += 0.5
	check(not kofi.is_alive() and kofi.cause_of_death == "tormented", "in the end it kills him")
	check(t >= Balance.PIT_TIME - 5.0, "but it takes its time (%.0f s)" % t)
	check(not pit.is_occupied() and _spectacles(life).is_empty(), "the pit is empty again and the crowd goes home")


func test_the_hand_can_lift_someone_out_of_the_pit() -> void:
	var w := _world()
	var pit: TorturePit = w.pit
	var player: Settlement = w.player
	var life: VillageLife = w.life
	await tree.process_frame
	_person(player, pit.global_position + Vector3(10, 0, 6), "Watcher")
	var kofi := _person(player, pit.global_position + Vector3(5, 0, 3), "Kofi")
	_set_down(kofi, pit.global_position)
	check(pit.is_occupied(), "in the pit")
	kofi.grab()
	check(not pit.is_occupied() and kofi.pen == null, "lifted out, he's out")
	check(_spectacles(life).is_empty(), "and there's nothing left to watch")
	var child := player.spawn_villager(pit.global_position + Vector3(4, 0, 4), Jobs.Job.NONE, "Small", true) as Villager
	child.set_physics_process(false)
	check(not pit.can_take(child), "the pit takes no children")
	_set_down(kofi, pit.global_position)
	check(pit.victim == kofi, "set down again, back he goes")
	pit.knock_down()
	check(kofi.is_alive() and not kofi.confined() and kofi.global_position.y > 4.5, "the pit knocked flat, he climbs out")


func test_a_captive_in_the_pit_is_turned_when_hope_runs_out() -> void:
	var w := _world()
	var pit: TorturePit = w.pit
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var captive := _person(rival, pit.global_position + Vector3(4, 0, 4), "Captive")
	captive.hope = 0.3
	_set_down(captive, pit.global_position)
	check(pit.victim == captive, "a captive from the good village can be thrown in too")
	var t := 0.0
	while pit.is_occupied() and t < Balance.PIT_TIME:
		pit.step(0.5)
		t += 0.5
	check(captive.is_alive() and captive.settlement == player, "their hope gone, they are turned, alive, and ours")
	check(t >= Balance.PIT_TURN_TIME, "after a while in there (%.0f s)" % t)
	check(not captive.confined() and captive.global_position.y > 4.5, "let out onto the edge")
	check(captive.awe >= 0.99 and captive.despair >= 0.7, "in awe of the god, and broken in")


func test_two_men_in_the_arena_fight_and_one_walks_out_a_champion() -> void:
	var w := _world()
	var arena: Arena = w.arena
	var player: Settlement = w.player
	var life: VillageLife = w.life
	await tree.process_frame
	var crowd: Array = []
	for k: int in 3:
		crowd.append(_person(player, arena.global_position + Vector3(14 + k, 0, 6), "Watcher%d" % k))
	var ama := _person(player, arena.global_position + Vector3(8, 0, 2), "Ama", 1)
	check(not arena.can_take(ama), "no women in the ring")
	var kofi := _person(player, arena.global_position + Vector3(8, 0, -2), "Kofi")
	var kwame := _person(player, arena.global_position + Vector3(8, 0, 4), "Kwame")
	check(Jobs.nearest_pen(kofi, arena.global_position) == arena, "the hand over the ring puts him in it")
	_set_down(kofi, arena.global_position)
	check(kofi.state == Villager.State.FIGHTING and not arena.bout, "the first man waits in the ring")
	check(_spectacles(life).is_empty(), "with nothing to watch yet")
	_set_down(kwame, arena.global_position)
	check(arena.bout and arena.fighters.size() == 2, "the second one starts the fight")
	check(_spectacles(life).size() == 1, "and the village comes to watch")
	check(not arena.can_take(_person(player, arena.global_position + Vector3(8, 0, 8), "Late")), "two at a time")
	_run(crowd, 12.0, life)
	check(arena.watchers().size() == crowd.size(), "they stand round the ring (%d)" % arena.watchers().size())
	var belief := player.belief
	var t := 0.0
	while arena.bout and t < 300.0:
		arena.step(0.1)
		t += 0.1
	check(not arena.bout, "the fight ends (%.0f s)" % t)
	var winner := kofi if kofi.is_alive() else kwame
	var loser := kwame if winner == kofi else kofi
	check(not loser.is_alive() and loser.cause_of_death == "arena", "with one of them dead")
	check(winner.is_alive() and winner.champion, "and the other a champion")
	check(player.belief > belief + Balance.ARENA_KILL_BELIEF, "the crowd's blood-lust feeds the god")
	check(not winner.confined() and winner.pen == null, "he walks out of the ring")
	check(winner.job == Jobs.Job.SOLDIER and winner.arms == Jobs.Arms.SPEAR and not winner.recruit, "armed, a soldier")
	check(winner._model.is_champion_look(), "in his own look")
	check(winner.trade_name() == "Champion", "called a champion")
	winner.set_job(Jobs.Job.NONE, winner.global_position)
	winner.set_job(Jobs.Job.FARMER, winner.global_position)
	check(winner.job == Jobs.Job.SOLDIER, "and can't be put to any other work")
	check(not Jobs.can_take(winner, Jobs.Job.WORSHIPPER) and Jobs.can_take(winner, Jobs.Job.SOLDIER), "fighting is all he does now")
	check(not arena.can_take(winner), "nor does he go back in the ring")


func test_a_champion_is_three_soldiers_in_one() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var champ := _person(player, Vector3(-30, 5, 0), "Champ")
	champ.make_champion()
	check(Balance.CHAMPION_KILL * Balance.CHAMPION_SPEED >= 2.9 * Balance.STRIKE_KILL_CHANCE, "he kills three times as fast as a soldier")
	for k: int in Balance.CHAMPION_TOUGHNESS - 1:
		check(champ.shrug_off_blow(), "blow %d doesn't bring him down" % (k + 1))
	check(not champ.shrug_off_blow(), "the third does")
	champ.tick(Balance.CHAMPION_HEAL + 0.5)
	check(champ.champion_wounds == Balance.CHAMPION_TOUGHNESS - 2, "his wounds heal in time")
	champ.fear = 0.0
	var plain := _person(player, Vector3(-30, 5, 4), "Plain")
	plain.fear = 0.0
	champ.add_fear(0.5)
	plain.add_fear(0.5)
	check(champ.fear < plain.fear * 0.5, "and he frightens far less easily")


func test_a_blast_throws_the_victim_out_and_the_dead_lie_on_the_rim() -> void:
	var w := _world()
	var pit: TorturePit = w.pit
	var player: Settlement = w.player
	await tree.process_frame
	var kofi := _person(player, pit.global_position + Vector3(5, 0, 3), "Kofi")
	_set_down(kofi, pit.global_position)
	check(pit.is_occupied(), "in the pit")
	kofi.knock(Vector3(4, 6, 0))
	check(not pit.is_occupied() and kofi.pen == null, "blown out of it, he's out of it")
	var kwame := _person(player, pit.global_position + Vector3(-5, 0, 3), "Kwame")
	_set_down(kwame, pit.global_position)
	check(pit.victim == kwame, "and the pit takes the next")
	kwame.die("tormented")
	check(kwame.global_position.y > pit.global_position.y - 0.3, "a body is dragged out onto the rim, not left under the ground")
	check(kwame.global_position.distance_to(pit.global_position) > 3.0, "beside the pit")


func test_a_handful_dropped_on_the_pit_fills_it_and_the_rest_stand_beside_it() -> void:
	var w := _world()
	var pit: TorturePit = w.pit
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	await tree.process_frame
	var a := _person(player, pit.global_position + Vector3(5, 0, 3), "First")
	var captive := _person(rival, pit.global_position + Vector3(-5, 0, 3), "Captive")
	for v: Villager in [a, captive]:
		Jobs.assign_from_drop(v, pit.global_position)
		v.drop_at(pit.global_position)
	for k: int in 20:
		a.tick(0.1)
		captive.tick(0.1)
	check(pit.victim == a, "the first goes in")
	check(not captive.confined() and captive.global_position.y > 4.5, "the next is set down beside it")
	check(captive.settlement == player, "and taken like any drop on the god's land: a captive kept")


func test_a_champion_stays_a_soldier_whatever_he_is_told() -> void:
	var w := _world()
	var player: Settlement = w.player
	await tree.process_frame
	var champ := _person(player, Vector3(-30, 5, 0), "Champ")
	champ.make_champion()
	Jobs.give_order(champ, player.storehouse, player.storehouse.global_position)
	check(champ.job == Jobs.Job.SOLDIER, "sent to the store, he's still a soldier")
	Jobs.give_order(champ, null, Vector3(-25, 5, 10))
	check(champ.job == Jobs.Job.SOLDIER and champ.champion, "sent anywhere, he's still a soldier")
	champ.set_selected(true)
	champ.frenzy(30.0)
	champ._rebuild_model()
	check(champ._model.is_champion_look(), "his look rebuilt")


func _undead_soldier(player: Settlement, at: Vector3, who: String) -> Villager:
	var v := _person(player, at, who)
	v._become_undead(Balance.UNDEAD_LIFETIME)
	v._model.set_undead()
	v.set_job(Jobs.Job.SOLDIER, at)
	return v


func test_an_undead_soldier_who_wins_in_the_arena_is_a_dread_champion() -> void:
	var w := _world()
	var arena: Arena = w.arena
	var player: Settlement = w.player
	await tree.process_frame
	var shambler := _person(player, arena.global_position + Vector3(8, 0, 6), "Shambler")
	shambler._become_undead(Balance.UNDEAD_LIFETIME)
	check(not arena.can_take(shambler), "the walking dead fight only if they are soldiers")
	var dead := _undead_soldier(player, arena.global_position + Vector3(8, 0, -2), "Oduya")
	check(dead.undead and dead.job == Jobs.Job.SOLDIER and arena.can_take(dead), "an undead soldier can be set in the ring")
	var living := _person(player, arena.global_position + Vector3(8, 0, 4), "Kwame")
	_set_down(dead, arena.global_position)
	_set_down(living, arena.global_position)
	check(arena.bout, "the dead fight the living")
	arena._finish(dead, living)  # The dead one lands the last blow.
	check(not living.is_alive() and not arena.bout, "the living one is killed")
	check(dead.champion and dead.is_dread(), "the undead winner is a dread champion")
	check(dead.trade_name() == "Dread champion", "and called one")
	check(dead.title_key == "dread" and Chronicle.full_name(dead).ends_with("the Dread"), "titled the Dread")
	check(dead._model.has_dread_aura() and dead._model.is_champion_look(), "a champion's look, wreathed in cold wisps")
	var left := dead.undead_time
	player._physics_process(5.0)
	check(is_equal_approx(dead.undead_time, left) and dead.is_alive(), "bound by the arena, it doesn't rot")
	for k: int in Balance.DREAD_TOUGHNESS - 1:
		check(dead.shrug_off_blow(), "shrugs off blow %d" % (k + 1))
	check(not dead.shrug_off_blow(), "but not one more than %d" % Balance.DREAD_TOUGHNESS)


func test_two_undead_soldiers_can_fight_it_out() -> void:
	var w := _world()
	var arena: Arena = w.arena
	var player: Settlement = w.player
	await tree.process_frame
	var a := _undead_soldier(player, arena.global_position + Vector3(8, 0, -2), "Oduya")
	var b := _undead_soldier(player, arena.global_position + Vector3(8, 0, 4), "Ekene")
	_set_down(a, arena.global_position)
	_set_down(b, arena.global_position)
	var t := 0.0
	while arena.bout and t < 300.0:
		arena.step(0.1)
		t += 0.1
	var winner := a if a.is_alive() else b
	check(not (a.is_alive() and b.is_alive()), "one of them stays down this time")
	check(winner.is_alive() and winner.is_dread(), "the other walks out a dread champion")
