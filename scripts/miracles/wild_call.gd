class_name WildCall
extends RefCounted
## The Call of the Wild (roadmap 81): the god howls, and for WILD_TIME
## seconds every wolf, bear and fox within WILD_REACH comes running to where
## it was cast, enraged, and attacks whoever is there.


## The beasts that would answer a call from [param point].
static func listeners(scene_tree: SceneTree, point: Vector3) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for group: StringName in [&"wolves", &"foxes", &"bears"]:
		for node in scene_tree.get_nodes_in_group(group):
			var beast := node as Node3D
			if beast == null or beast.is_queued_for_deletion() or not beast.call(&"is_alive"):
				continue
			if Vector2(beast.global_position.x - point.x, beast.global_position.z - point.z).length() <= Balance.WILD_REACH:
				found.append(beast)
	return found


## Calls them. Returns how many answered.
static func cast(parent: Node, point: Vector3) -> int:
	MiracleEffects.wild_call(parent, point)
	Sound.play(&"god_howl", point)
	Events.terrify(point, Balance.FEAR_OF_MIRACLE * 0.5, Balance.MIRACLE_FEAR_RADIUS)
	var answered := 0
	for beast in listeners(parent.get_tree(), point):
		if beast.call(&"answer_call", point, Balance.WILD_TIME):
			answered += 1
	Events.say(Quips.wild_call(answered))
	return answered
