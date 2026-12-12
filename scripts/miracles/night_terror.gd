class_name NightTerror
extends RefCounted
## Night Terrors (roadmap 81), cast on a village at night. Everyone asleep
## within TERROR_RADIUS wakes screaming and runs outside, more afraid
## (TERROR_FEAR), and nobody sleeps or makes a child there for the rest of
## the night. The good god's people lose hope (TERROR_HOPE) as well.


## Who is asleep (or abed) within the terror's reach of [param point].
static func sleepers(scene_tree: SceneTree, point: Vector3) -> Array[Villager]:
	var found: Array[Villager] = []
	for node in scene_tree.get_nodes_in_group("villagers"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.state != Villager.State.SLEEPING:
			continue
		if Vector2(v.global_position.x - point.x, v.global_position.z - point.z).length() <= Balance.TERROR_RADIUS:
			found.append(v)
	return found


## Why it can't be cast at [param point]: "day" (only at night), "nobody"
## (nobody asleep in reach) or "" (it can).
static func refusal(scene_tree: SceneTree, point: Vector3) -> String:
	if DayNight.current == null or not DayNight.current.is_night():
		return "day"
	if sleepers(scene_tree, point).is_empty():
		return "nobody"
	return ""


## Wakes them all. Returns how many woke.
static func cast(parent: Node, point: Vector3) -> int:
	var woken := sleepers(parent.get_tree(), point)
	MiracleEffects.night_terror(parent, point)
	Sound.play(&"night_terror", point)
	var shrieks := 0
	for v: Villager in woken:
		v.terrorise(point)
		if shrieks < 4 and v.is_alive():
			shrieks += 1
			v.say(&"shriek")
	Events.say(Quips.night_terrors(woken.size()))
	return woken.size()
