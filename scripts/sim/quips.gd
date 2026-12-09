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
		"Builder":
			return "%s sent to build." % who
	return "%s on the move." % who


static func built(building_name: String) -> String:
	match building_name:
		"House":
			return "A house is finished. Somebody will have to live in it."
		"Field":
			return "A new field is ready. The soil has no idea what's coming."
	return "%s finished." % building_name


static func site_placed(building_name: String, builders: int) -> String:
	if builders <= 0:
		return "%s planned. Nobody is free to build it; assign some builders." % building_name
	var who := "1 idle follower is" if builders == 1 else "%d idle followers are" % builders
	return "%s planned. %s now a builder." % [building_name, who]


static func shortage(kind: String) -> String:
	return "Construction has stalled: no %s in the store." % kind


static func site_delivery(kind: String, amount: int) -> String:
	return "Building materials delivered by hand. +%d %s on site." % [amount, kind]
