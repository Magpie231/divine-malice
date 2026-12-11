extends TestCase
## The miracle bar: icons for every miracle, prices, the belief gauge's
## takings, and fear shown on the land.


func test_every_miracle_has_an_icon() -> void:
	for kind: MiracleDefs.Kind in MiracleDefs.PICK:
		var texture := MiracleIcons.icon(kind)
		check(texture != null, "%s has an icon" % MiracleDefs.display_name(kind))
		if texture:
			check(texture.get_width() > 0, "%s's icon has a size" % MiracleDefs.display_name(kind))


func test_prices_read_belief_then_ring_then_souls() -> void:
	var fireball := MiracleCaster.price_text(MiracleDefs.Kind.FIREBALL, Balance.FIREBALL_COST)
	check(fireball == str(roundi(Balance.FIREBALL_COST)), "a plain miracle shows belief alone (%s)" % fireball)
	var avatar := MiracleCaster.price_text(MiracleDefs.Kind.AVATAR, Balance.AVATAR_COST)
	check(avatar == "%d+%d+%ds" % [roundi(Balance.AVATAR_COST), Balance.RITUAL_SIZE, Balance.AVATAR_SOULS], "the Avatar shows belief, ring and souls (%s)" % avatar)
	check(MiracleCaster.price_text(MiracleDefs.Kind.SOUL_HOST, Balance.HOST_COST).ends_with("s each"), "the Soul Host is priced per shade")


func test_bar_has_a_slot_for_each_miracle() -> void:
	var bar := MiracleBar.new()
	add(bar)
	check(bar.slots.size() == MiracleDefs.BAR.size(), "one slot per miracle on the bar")
	bar.show_slot(0, "1", "25", false, true)
	check(not bar.slots[0].affordable and bar.slots[0].selected, "a slot shows what it is told")


func test_belief_earned_counts_only_gains() -> void:
	var settlement := Settlement.new()
	add(settlement)
	settlement.set_physics_process(false)
	settlement.add_belief(10.0)
	settlement.add_belief(-4.0)
	check_near(settlement.belief_earned, 10.0, 0.001, "spending doesn't lower the takings")


func test_fear_shows_on_the_land_past_a_threshold() -> void:
	var settlement := Settlement.new()
	add(settlement)
	settlement.set_physics_process(false)
	var people: Array[Villager] = []
	for i: int in 4:
		var v := settlement.spawn_villager(Vector3(i, 0, 0), Jobs.Job.NONE, "V%d" % i)
		v.set_physics_process(false)
		people.append(v)
	check_near(VillageMood.fear_of(settlement), 0.0, 0.001, "a calm village's land is untouched")
	for v in people:
		v.fear = Balance.FEAR_SHOWS_FULL + 0.1
	check_near(VillageMood.fear_of(settlement), 1.0, 0.001, "a terrified village's land is fully darkened")


func test_the_gauge_never_stretches_a_few_seconds_to_a_minute() -> void:
	var settlement := Settlement.new()
	add(settlement)
	settlement.set_physics_process(false)
	var gauge := BeliefGauge.new()
	gauge.settlement = settlement
	add(gauge)
	gauge._process(1.1)
	settlement.add_belief(20.0)
	gauge._process(1.1)
	check_near(gauge.rate, 20.0, 0.001, "one sacrifice a second ago is 20 this minute, not 1200")
