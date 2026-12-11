extends TestCase
## Thought bubbles (roadmap 54): villagers think what they are doing or
## feeling; the hand held over someone makes them think, and a thought
## fades when the hand moves on.


func _world() -> Dictionary:
	var terrain := Terrain.new()
	terrain.cells = 32
	terrain.cell_size = 2.0
	terrain.verts_per_side = 33
	terrain.half_extent = 32.0
	terrain.heights.resize(33 * 33)
	terrain.heights.fill(5.0)
	add(terrain)
	var settlement := Settlement.new()
	settlement.terrain = terrain
	settlement.set_physics_process(false)
	add(settlement)
	settlement.build_storehouse(Vector3(-20, 5, 0))
	settlement.stock = {"wood": 200, "stone": 200, "food": 500}
	var bubbles := ThoughtBubbles.new()
	add(bubbles)
	bubbles.set_process(false)
	bubbles.enabled = true
	return {"terrain": terrain, "settlement": settlement, "bubbles": bubbles}


func _person(settlement: Settlement, at: Vector3, villager_name: String, child := false) -> Villager:
	var v := settlement.spawn_villager(at, Jobs.Job.NONE, villager_name, child)
	v.hunger = -1000.0
	v.set_physics_process(false)
	return v


func _key(v: Villager) -> String:
	return ThoughtBubbles.thought_of(v).key


func test_villagers_think_what_they_are_doing_or_feeling() -> void:
	var w := _world()
	var s: Settlement = w.settlement
	var ama := _person(s, Vector3(0, 5, 0), "Ama")
	var kid := _person(s, Vector3(2, 5, 0), "Small", true)
	await tree.process_frame
	check(_key(ama) == "idle", "the idle think idle thoughts (%s)" % _key(ama))
	check(_key(kid) == "child", "children think like children (%s)" % _key(kid))
	ama.fear = 0.8
	check(_key(ama) == "terrified", "the frightened think about the hand (%s)" % _key(ama))
	ama.fear = 0.0
	var site := s.place_site(BuildingDefs.Kind.HOUSE, Vector3(10, 5, 10))
	ama.set_job(Jobs.Job.BUILDER, site.global_position, site)
	var t := ThoughtBubbles.thought_of(ama)
	check(t.key == "building" and t.text.contains("house"), "a builder thinks of the house (%s)" % t.text)
	ama.is_held = true
	check(_key(ama) == "held", "held in the hand, only one thing is on their mind")
	ama.is_held = false
	ama.set_job(Jobs.Job.NONE, ama.global_position)
	ama.bereaved.append("Kofi")
	ama.state = Villager.State.MOURNING
	t = ThoughtBubbles.thought_of(ama)
	check(t.key == "mourning" and t.text.contains("Kofi"), "mourners think of who they lost (%s)" % t.text)
	ama.state = Villager.State.IDLE
	kid.begin_leisure(Villager.Leisure.PLAY, null, kid.global_position)
	check(_key(kid) == "play", "children at play think of the game (%s)" % _key(kid))
	s.good = true
	ama.hope = 0.9
	check(_key(ama) == "hopeful", "the good god's hopeful are smug about it (%s)" % _key(ama))


func test_every_thought_has_lines() -> void:
	for key: String in ["held", "burning", "sick", "undead", "broken", "rioting", "mourning", "terrified", "firefighting", "building", "woodcutter", "quarrier", "farmer", "fisher", "soldier", "worshipper", "celebrant", "mortician", "carrying", "hungry", "despair", "perform", "watch", "play", "explore", "prophet", "missionary", "hopeful", "good", "child", "elder", "idle"]:
		var lines: Array = Quips.THOUGHTS.get(key, [])
		check(lines.size() >= 2, "%s has lines (%d)" % [key, lines.size()])
	for line: String in Quips.THOUGHTS.mourning + Quips.THOUGHTS.building:
		check(line.contains("%s"), "'%s' names who or what it's about" % line)


func test_the_hand_makes_someone_think_and_the_thought_fades_after() -> void:
	var w := _world()
	var bubbles: ThoughtBubbles = w.bubbles
	var ama := _person(w.settlement, Vector3(0, 5, 0), "Ama")
	await tree.process_frame
	bubbles.hover(ama, 0.3)
	check(bubbles.bubble_of(ama) == null, "a passing hand doesn't make them think")
	bubbles.hover(ama, 0.3)
	var b := bubbles.bubble_of(ama)
	check(b != null and b.pinned and b.text != "", "held over them a moment, they think (%s)" % (b.text if b else ""))
	bubbles.step(10.0)
	check(bubbles.bubble_of(ama) == b, "and keep thinking while the hand stays")
	bubbles.hover(null, 0.1)
	check(not b.pinned, "the hand moves on")
	bubbles.step(ThoughtBubbles.HOVER_LINGER + 0.1)
	check(bubbles.bubble_of(ama) == null, "and the thought fades")


func test_thoughts_come_and_go_and_can_be_turned_off() -> void:
	var w := _world()
	var bubbles: ThoughtBubbles = w.bubbles
	var ama := _person(w.settlement, Vector3(0, 5, 0), "Ama")
	var kofi := _person(w.settlement, Vector3(3, 5, 0), "Kofi")
	await tree.process_frame
	bubbles.show_thought(ama)
	bubbles.show_thought(kofi)
	check(bubbles.bubbles.size() == 2, "two think at once")
	kofi.die("mishap")
	bubbles.step(0.1)
	check(bubbles.bubble_of(kofi) == null, "the dead stop thinking")
	bubbles.step(ThoughtBubbles.AMBIENT_LIFE)
	check(bubbles.bubbles.is_empty(), "a thought passes")
	bubbles.show_thought(ama)
	bubbles.enabled = false
	bubbles.step(0.1)
	check(bubbles.bubbles.is_empty(), "turned off, nobody thinks out loud")
