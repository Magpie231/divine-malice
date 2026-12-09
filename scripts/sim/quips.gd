class_name Quips
## The game's running commentary. Dry, short and deadpan (see the bible's
## tone section). The information always comes first.

const DEATHS := {
	"splat": [
		"%s has learned to fly. Briefly.",
		"%s landed badly. The rest look away.",
	],
	"drowned": [
		"%s has gone for a swim. Permanently.",
		"%s could not swim. Now we know.",
	],
	"crushed": [
		"%s was flattened. The others pretend not to notice.",
		"%s has been rearranged by a falling object.",
	],
	"bowled": [
		"%s was bowled over by a flying colleague.",
	],
}


static func death(villager_name: String, cause: String) -> String:
	var lines: Array = DEATHS.get(cause, ["%s has died."])
	return lines[randi() % lines.size()] % villager_name


static func delivery(kind: String, amount: int) -> String:
	match kind:
		"wood":
			return "A tree arrives at the storehouse, roots and all. +%d wood." % amount
		"stone":
			return "Stone delivered from on high. +%d stone." % amount
	return "+%d %s." % [amount, kind]


static func order(count: int, job_name: String) -> String:
	var who := "1 follower" if count == 1 else "%d followers" % count
	match job_name:
		"Woodcutter":
			return "%s sent to cut wood." % who
		"Quarrier":
			return "%s sent to break rocks." % who
		"Farmer":
			return "%s sent to the fields." % who
		"Fisher":
			return "%s sent fishing." % who
	return "%s on the move." % who
