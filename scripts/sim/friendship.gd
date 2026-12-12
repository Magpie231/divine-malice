class_name Friendship
extends RefCounted
## Friends and feuds (roadmap 80; designed by Claude). Grown-ups who work or
## rest near each other often become friends: they walk to and from work
## together, sit together at shows and mourn each other. People become
## enemies over a theft blamed on a neighbour, or a slap taken while the
## one beside them got off free; enemies mutter, and when a riot breaks out
## they go for each other first. See the design's roadmap 80.


## Whether [param v] counts for making friends just now: a grown-up, alive,
## outdoors, working or standing about.
static func _sociable(v: Villager) -> bool:
	return is_instance_valid(v) and v.is_alive() and not v.is_child and not v.undead and not v.indoors \
			and not v.is_held and (v.state == Villager.State.WORKING or v.state == Villager.State.IDLE)


## Adds [param dt] seconds of company to every pair of [param village]'s
## grown-ups working or resting within FRIEND_NEAR metres of each other, and
## makes friends of those who have had enough of it. Called every
## FRIEND_TICK seconds.
static func tick(village: Settlement, dt: float, rng: RandomNumberGenerator) -> void:
	var people: Array[Villager] = []
	for v in village.villagers:
		tidy(v)
		if _sociable(v):
			people.append(v)
	var near2 := Balance.FRIEND_NEAR * Balance.FRIEND_NEAR
	for i in people.size():
		var a := people[i]
		var pa := a.global_position
		for j in range(i + 1, people.size()):
			var b := people[j]
			var pb := b.global_position
			if (pa.x - pb.x) * (pa.x - pb.x) + (pa.z - pb.z) * (pa.z - pb.z) > near2:
				continue
			if a.friends.has(b) or a.enemies.has(b):
				continue
			# Kept on whichever of the two came first, by instance id.
			var lo := a if a.get_instance_id() < b.get_instance_id() else b
			var hi := b if lo == a else a
			var had: float = lo.company.get(hi, 0.0) + dt
			if had < Balance.FRIEND_TIME:
				lo.company[hi] = had
				continue
			lo.company.erase(hi)
			if rng.randf() < Balance.FRIEND_CHANCE and befriend(a, b) and not village.good:
				village.say(Quips.made_friends(a.villager_name, b.villager_name))


## Forgets the dead and the gone in [param v]'s friends, enemies and company.
static func tidy(v: Villager) -> void:
	for list: Array in [v.friends, v.enemies]:
		for k in range(list.size() - 1, -1, -1):
			if not is_instance_valid(list[k]) or not list[k].is_alive():
				list.remove_at(k)
	for key in v.company.keys():
		if not is_instance_valid(key) or not (key as Villager).is_alive():
			v.company.erase(key)


## Makes friends of [param a] and [param b] (who aren't enemies). Returns
## whether they became friends. The oldest friendship makes way past
## FRIENDS_MAX.
static func befriend(a: Villager, b: Villager) -> bool:
	if a == b or a.enemies.has(b) or b.enemies.has(a):
		return false
	if a.friends.has(b):
		return true
	for pair: Array in [[a, b], [b, a]]:
		var who: Villager = pair[0]
		who.friends.append(pair[1] as Villager)
		if who.friends.size() > Balance.FRIENDS_MAX:
			var gone: Villager = who.friends.pop_front()
			if is_instance_valid(gone):
				gone.friends.erase(who)
	return true


## Makes enemies of [param a] and [param b]: a friendship between them is
## over. The oldest feud is forgotten past ENEMIES_MAX.
static func make_enemies(a: Villager, b: Villager) -> void:
	if a == b or a.enemies.has(b):
		return
	a.friends.erase(b)
	b.friends.erase(a)
	a.company.erase(b)
	b.company.erase(a)
	for pair: Array in [[a, b], [b, a]]:
		var who: Villager = pair[0]
		who.enemies.append(pair[1] as Villager)
		if who.enemies.size() > Balance.ENEMIES_MAX:
			var gone: Villager = who.enemies.pop_front()
			if is_instance_valid(gone):
				gone.enemies.erase(who)


## A fox has stolen [param village]'s food: one time in three somebody
## blames a neighbour, and they fall out. Returns the accuser, or null.
static func blame_theft(village: Settlement, rng: RandomNumberGenerator) -> Villager:
	if village == null or rng.randf() >= Balance.THEFT_BLAME_CHANCE:
		return null
	var grown: Array[Villager] = []
	for v in village.villagers:
		if is_instance_valid(v) and v.is_alive() and not v.is_child and not v.undead:
			grown.append(v)
	if grown.size() < 2:
		return null
	var accuser: Villager = grown[rng.randi() % grown.size()]
	# The nearest neighbour who isn't a housemate or a friend gets the blame.
	var accused: Villager = null
	var best := INF
	for v in grown:
		if v == accuser or (v.home != null and v.home == accuser.home) or accuser.friends.has(v):
			continue
		var d := v.global_position.distance_squared_to(accuser.global_position)
		if d < best:
			best = d
			accused = v
	if accused == null:
		return null
	make_enemies(accuser, accused)
	if not village.good:
		village.say(Quips.blamed_for_theft(accuser.villager_name, accused.villager_name))
	return accuser


## [param slapped], slapped at work, blames whoever was working beside them
## and got off free. Returns the one blamed, or null.
static func slapped_at_work(slapped: Villager) -> Villager:
	var village := slapped.settlement
	if village == null:
		return null
	var blamed: Villager = null
	var best := Balance.SLAP_GRUDGE_REACH
	for v in village.villagers:
		if v == slapped or not is_instance_valid(v) or not v.is_alive() or v.is_child or v.undead or v.state != Villager.State.WORKING:
			continue
		var d := v.global_position.distance_to(slapped.global_position)
		if d < best:
			best = d
			blamed = v
	if blamed == null or slapped.enemies.has(blamed):
		return null
	make_enemies(slapped, blamed)
	if not village.good:
		village.say(Quips.slap_grudge(slapped.villager_name, blamed.villager_name))
	return blamed


## The nearest living enemy of [param v] within [param reach] metres, or
## null.
static func nearest_enemy(v: Villager, reach: float) -> Villager:
	var found: Villager = null
	var best := reach
	for e in v.enemies:
		if not is_instance_valid(e) or not e.is_alive() or e.is_held or e.indoors:
			continue
		var d := e.global_position.distance_to(v.global_position)
		if d < best:
			best = d
			found = e
	return found
