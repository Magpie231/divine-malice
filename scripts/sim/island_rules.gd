class_name IslandRules
## A new island, your way (roadmap 71; design, "Saving and options"): the
## choices made before a new island starts. They hold for the whole game,
## are kept with its saves and come back with them, and the next new island
## starts with the same ones unless they are changed on the game menu's
## "A new island". The numbers are in Balance.

enum Raids { GENTLE, USUAL, MERCILESS }
enum Start { LEAN, USUAL, RICH }

## How many good gods come to the island, one after another (1 to 3).
static var good_gods := Balance.GOOD_GODS
static var raids := Raids.USUAL
static var start := Start.USUAL


## Back to the rules the game was made with.
static func reset() -> void:
	good_gods = Balance.GOOD_GODS
	raids = Raids.USUAL
	start = Start.USUAL


static func capture() -> Dictionary:
	return {"good_gods": good_gods, "raids": raids, "start": start}


## The rules a save was played with. A save from before there were choices
## was played with the usual ones.
static func restore(data: Dictionary) -> void:
	good_gods = clampi(int(data.get("good_gods", Balance.GOOD_GODS)), 1, Balance.GOOD_GODS)
	raids = clampi(int(data.get("raids", Raids.USUAL)), Raids.GENTLE, Raids.MERCILESS) as Raids
	start = clampi(int(data.get("start", Start.USUAL)), Start.LEAN, Start.RICH) as Start


## Whether anything differs from the usual game.
static func usual() -> bool:
	return good_gods == Balance.GOOD_GODS and raids == Raids.USUAL and start == Start.USUAL


# --- The village's start ----------------------------------------------------

## The share of the usual wood, stone, food and belief the village starts with.
static func start_share() -> float:
	match start:
		Start.LEAN:
			return Balance.START_LEAN_SHARE
		Start.RICH:
			return Balance.START_RICH_SHARE
	return 1.0


## How many houses the village starts with.
static func start_houses() -> int:
	match start:
		Start.LEAN:
			return 2
		Start.RICH:
			return 4
	return 3


## The founders' trades, from the usual [param usual_jobs].
static func start_jobs(usual_jobs: Array) -> Array:
	var jobs := usual_jobs.duplicate()
	match start:
		Start.LEAN:
			for k: int in 2:
				var idle := jobs.rfind(Jobs.Job.NONE)
				if idle >= 0:
					jobs.remove_at(idle)
		Start.RICH:
			var more := [Jobs.Job.FARMER, Jobs.Job.WOODCUTTER, Jobs.Job.QUARRIER, Jobs.Job.NONE]
			for k: int in Balance.START_RICH_FOUNDERS:
				jobs.append(more[k % more.size()])
	return jobs


# --- The good gods' raids ---------------------------------------------------

## How much longer (or shorter) the waits before and between raids are.
static func raid_delay() -> float:
	match raids:
		Raids.GENTLE:
			return Balance.RAIDS_GENTLE_DELAY
		Raids.MERCILESS:
			return Balance.RAIDS_MERCILESS_DELAY
	return 1.0


## Raiders more (or fewer) in each party.
static func raid_party() -> int:
	match raids:
		Raids.GENTLE:
			return Balance.RAIDS_GENTLE_PARTY
		Raids.MERCILESS:
			return Balance.RAIDS_MERCILESS_PARTY
	return 0


## The most raiders in one party.
static func raid_max() -> int:
	return Balance.RAIDS_MERCILESS_MAX if raids == Raids.MERCILESS else Balance.GOOD_RAID_MAX


## Souls more (or fewer) each raider saves before going home (at least one).
static func raid_souls() -> int:
	match raids:
		Raids.GENTLE:
			return Balance.RAIDS_GENTLE_SOULS
		Raids.MERCILESS:
			return Balance.RAIDS_MERCILESS_SOULS
	return 0


## How much longer a raider stays out.
static func raid_time() -> float:
	return Balance.RAIDS_MERCILESS_TIME if raids == Raids.MERCILESS else 1.0


## Whether raiders spare women and children (the mercy floor holds whatever).
static func raiders_spare_the_weak() -> bool:
	return raids != Raids.MERCILESS


# --- Words ------------------------------------------------------------------

static func good_gods_text(n := good_gods) -> String:
	return ["one good god", "two good gods", "three good gods"][clampi(n, 1, 3) - 1]


static func raids_text(r := raids) -> String:
	return ["gentle raids", "raids as usual", "merciless raids"][r]


static func start_text(s := start) -> String:
	return ["a lean start", "the usual start", "a rich start"][s]


## "two good gods, merciless raids, a lean start"
static func summary() -> String:
	return "%s, %s, %s" % [good_gods_text(), raids_text(), start_text()]
