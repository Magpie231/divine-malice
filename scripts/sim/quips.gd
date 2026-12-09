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
	"burned": [
		"%s caught fire and ran about a bit. Then stopped.",
		"%s has been cremated, slightly ahead of schedule.",
	],
	"lightning": [
		"%s was struck by lightning. It was not a coincidence.",
		"%s has been smitten.",
	],
	"starved": [
		"%s has starved. The store was empty and so, now, is %s's bed.",
		"%s starved to death. Food would have helped.",
	],
}

const BIRTHS := [
	"A child is born: %s. Mostly mouth, for now.",
	"%s is born. Another pair of hands, eventually.",
	"Welcome, %s. Nobody has told them yet.",
]


static func death(villager_name: String, cause: String) -> String:
	var lines: Array = DEATHS.get(cause, ["%s has died."])
	var line: String = lines[randi() % lines.size()]
	# Lines may name the villager more than once.
	return line.replace("%s", villager_name)


static func birth(villager_name: String) -> String:
	return BIRTHS[randi() % BIRTHS.size()] % villager_name


static func grown_up(villager_name: String) -> String:
	return "%s has grown up and is ready for work. Or whatever else you have in mind." % villager_name


static func no_belief(miracle_name: String, cost: int) -> String:
	return "Not enough belief for %s (%d). Your followers must pray harder." % [miracle_name, cost]


static func out_of_reach() -> String:
	return "Your influence does not reach that far."


static func burned_down(building_name: String) -> String:
	match building_name:
		"House":
			return "A house has burned down. Its family is now outdoors, and nervous."
		"Field":
			return "A field has burned. The ash will grow something, eventually."
		"Storehouse":
			return "The storehouse caught fire. Some of the stock is now smoke."
	return "%s has burned down." % building_name


static func blown_over(villager_name: String) -> String:
	return "%s has been blown over. The wind is not sorry." % villager_name


static func crops_failed() -> String:
	return "The crops are failing in the drought. The farmers are watering them with their tears, which is not enough."


static func wind_needs_drag() -> String:
	return "Drag across the land to show the wind which way to blow."


static func terrified() -> String:
	return "The village is terrified. Productivity has never been better."


static func calm() -> String:
	return "The village has calmed down. Standards are slipping."


static func despairing() -> String:
	return "Despair is setting in. Fewer children are being made."


static func broken(villager_name: String) -> String:
	return "%s has given up on life. Handy, if you need someone for the altar." % villager_name


static func hunger() -> String:
	return "The store has no food. Your followers are getting thin."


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
		"Worshipper":
			return "%s sent to pray. Loudly." % who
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
