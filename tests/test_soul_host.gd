extends TestCase
## The Soul Host: banked souls spent on shades that fight for the god.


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
	player.build_storehouse(Vector3(-30, 5, 0))
	var rival := Settlement.new()
	rival.good = true
	rival.village_name = "Olumbeni"
	rival.terrain = terrain
	rival.set_physics_process(false)
	add(rival)
	rival.build_storehouse(Vector3(40, 5, 0))
	var caster := MiracleCaster.new()
	caster.settlement = player
	add(caster)
	return {"terrain": terrain, "player": player, "rival": rival, "caster": caster}


func _person(settlement: Settlement, at: Vector3, villager_name: String, female := 0) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, false, female)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _shades(settlement: Settlement) -> Array[Villager]:
	var out: Array[Villager] = []
	for v in settlement.villagers:
		if v.spectral:
			out.append(v)
	return out


func test_the_host_spends_banked_souls_on_named_shades() -> void:
	var w := _world()
	var player: Settlement = w.player
	var caster: MiracleCaster = w.caster
	await tree.process_frame
	caster.select(MiracleDefs.BAR.find(MiracleDefs.Kind.SOUL_HOST))
	check(MiracleCaster.key_label(MiracleDefs.BAR.find(MiracleDefs.Kind.SOUL_HOST)) == "\\", "the Soul Host is on the \\ key")
	player.belief = 100.0
	player.souls = 3
	var at := Vector3(-30, 5, 12)
	check(caster.check(at) != "", "three souls won't pay for a shade")
	player.souls = 0
	for soul_name: String in ["Kofi", "Ama", "Esi", "Yaw", "Abena", "Kwame", "Afua", "Kojo", "Akua", "Yaa", "Ato", "Efua"]:
		player.bank_soul(soul_name)
	check(player.souls == 12, "twelve souls banked")
	check(caster.check(at) == "", "twelve will do")
	var before := player.living_count()
	caster.cast(at)
	var shades := _shades(player)
	check(shades.size() == 2, "five souls a shade: two shades (%d)" % shades.size())
	check(player.souls == 2, "and two souls left over (%d)" % player.souls)
	check(player.living_count() == before + 2, "they count among the village")
	check(player.shade_count() == 2 and player.undead_count() == 0, "as shades, not undead")
	check_near(player.belief, 100.0 - Balance.HOST_COST, 0.01, "the belief is paid too")
	var names := [shades[0].villager_name, shades[1].villager_name]
	check(names.has("Shade of Efua") and names.has("Shade of Ato"), "they wear the faces of the latest dead (%s)" % str(names))
	for shade in shades:
		check(shade.job == Jobs.Job.SOLDIER and not shade.female, "%s is a soldier, and nobody's wife" % shade.villager_name)
		check(shade.undead and shade.spectral, "undead, and a shade")
		check(shade.global_position.distance_to(at) <= Balance.HOST_SPREAD + 0.5, "standing round the spot")
	check(shades[0].raid(Vector3(40, 5, 0)), "a shade marches like any soldier")
	# The hoard runs dry.
	player.souls = 4
	check(caster.check(at) != "", "four souls won't pay for another")


func test_a_shade_shrugs_off_what_kills_the_living() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	player.souls = Balance.HOST_SOULS
	await tree.process_frame
	check(MiracleEffects.soul_host(tree.root, player, Vector3(-30, 5, 12)) == 1, "one shade")
	var shade: Villager = _shades(player)[0]
	shade.set_physics_process(false)
	for cause: String in ["burned", "splat", "plague", "lightning", "starved", "cold", "crushed"]:
		shade.die(cause)
	check(shade.is_alive(), "fire, falls, plague, hunger and cold pass through it")
	check(shade.flammability() == 0.0, "it doesn't burn")
	# A defender's blows: the first is shrugged off, the second undoes it.
	var defender := _person(rival, shade.global_position + Vector3(1, 0, 0), "Defender")
	check(shade.shrug_off_blow(), "the first killing blow is spent on it")
	check(not shade.shrug_off_blow(), "the second isn't")
	var flying := Souls.new()
	add(flying)
	shade.die("slain")
	check(not shade.is_alive(), "it is undone")
	check(shade.is_queued_for_deletion(), "and leaves nothing to bury")
	check(flying.in_flight() == 0, "no soul comes out: it was one")
	check(not player.villagers.has(shade), "the village has lost it")
	defender.queue_free()


func test_a_shade_frightens_and_fades() -> void:
	var w := _world()
	var player: Settlement = w.player
	var rival: Settlement = w.rival
	player.souls = Balance.HOST_SOULS
	await tree.process_frame
	MiracleEffects.soul_host(tree.root, player, Vector3(-30, 5, 12))
	var shade: Villager = _shades(player)[0]
	shade.set_physics_process(false)
	var neighbour := _person(player, shade.global_position + Vector3(3, 0, 0), "Neighbour")
	var stranger := _person(rival, shade.global_position + Vector3(0, 0, 4), "Stranger")
	neighbour.fear = 0.0
	stranger.fear = 0.0
	# Let the summoning's fright pass, then let it haunt.
	shade._haunt = 0.0
	shade.haunt(0.1)
	check(neighbour.fear > 0.0, "its own people are frightened of it (%.3f)" % neighbour.fear)
	check(stranger.fear > 0.0, "and so is everyone else (%.3f)" % stranger.fear)
	shade.undead_time = 0.0
	shade.die("decayed")
	check(not shade.is_alive() and shade.is_queued_for_deletion(), "in the end it wears through")
