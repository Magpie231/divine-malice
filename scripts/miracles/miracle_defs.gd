class_name MiracleDefs
## The god's miracles: what they cost and how they are cast. The miracle
## caster reads from here; tuning lives in Balance.

enum Kind { FIREBALL, LIGHTNING, RAIN, STORM, WIND, HEATWAVE, PESTILENCE, RAISE_DEAD, HELLFIRE, OPEN_GRAVES, BLOODLUST, FOG, COLD_SNAP, SOUL_HOST, EARTHQUAKE, VOLCANO, CURSE_BARREN, CURSE_ILL_LUCK, CURSE_MADNESS, AVATAR, RAISE_ISLAND, DROWNING, TIDAL_WAVE, LOCUST_SWARM, PLAGUE_OF_RATS, NIGHT_TERRORS, CALL_OF_THE_WILD }

## How a miracle is cast with the hand.
enum Cast {
	## Appears in the hand; throw it like anything else.
	THROWN,
	## Strikes where the hand points; hold the button to keep striking.
	AIMED,
	## Happens once where the hand points.
	PLACED,
	## Drag across the land: the drag gives a direction and strength.
	DRAG,
}

const DEFS := {
	Kind.FIREBALL: {"name": "Fireball", "cost": Balance.FIREBALL_COST, "cast": Cast.THROWN, "color": Color(1.0, 0.45, 0.1)},
	Kind.LIGHTNING: {"name": "Lightning", "cost": Balance.LIGHTNING_COST, "cast": Cast.AIMED, "color": Color(0.7, 0.78, 1.0)},
	Kind.RAIN: {"name": "Rain", "cost": Balance.RAIN_COST, "cast": Cast.PLACED, "color": Color(0.55, 0.68, 0.85)},
	Kind.STORM: {"name": "Storm", "cost": Balance.STORM_COST, "cast": Cast.PLACED, "color": Color(0.55, 0.50, 0.80)},
	Kind.WIND: {"name": "Wind", "cost": Balance.WIND_COST, "cast": Cast.DRAG, "color": Color(0.80, 0.85, 0.80)},
	Kind.HEATWAVE: {"name": "Heatwave", "cost": Balance.HEATWAVE_COST, "cast": Cast.PLACED, "color": Color(1.0, 0.75, 0.3)},
	# The plague goes wherever it is sent, influence or not (at a price).
	Kind.PESTILENCE: {"name": "Pestilence", "cost": Balance.PESTILENCE_COST, "cast": Cast.PLACED, "color": Color(0.62, 0.70, 0.22), "far": true},
	Kind.RAISE_DEAD: {"name": "Raise the Dead", "cost": Balance.RAISE_DEAD_COST, "cast": Cast.PLACED, "color": Color(0.45, 0.85, 0.55)},
	# Great miracles also consume a ring of celebrants kneeling at an altar.
	Kind.HELLFIRE: {"name": "Hellfire", "cost": Balance.HELLFIRE_COST, "cast": Cast.PLACED, "color": Color(0.95, 0.25, 0.15), "souls": Balance.RITUAL_SIZE},
	Kind.OPEN_GRAVES: {"name": "Open the Graves", "cost": Balance.OPEN_GRAVES_COST, "cast": Cast.PLACED, "color": Color(0.35, 0.75, 0.45), "souls": Balance.RITUAL_SIZE},
	Kind.BLOODLUST: {"name": "Bloodlust", "cost": Balance.BLOODLUST_COST, "cast": Cast.PLACED, "color": Color(0.95, 0.20, 0.30), "souls": Balance.RITUAL_SIZE},
	# Weather over the whole island, like the heatwave.
	Kind.FOG: {"name": "Fog", "cost": Balance.FOG_COST, "cast": Cast.PLACED, "color": Color(0.74, 0.76, 0.76)},
	Kind.COLD_SNAP: {"name": "Cold Snap", "cost": Balance.COLD_SNAP_COST, "cast": Cast.PLACED, "color": Color(0.78, 0.86, 1.0)},
	# Paid in banked souls as well as belief: HOST_SOULS a shade.
	Kind.SOUL_HOST: {"name": "Soul Host", "cost": Balance.HOST_COST, "cast": Cast.PLACED, "color": Color(0.86, 0.80, 1.0), "harvest": Balance.HOST_SOULS, "each": true},
	# Drag the fault across the land. Paid in belief and banked souls.
	Kind.EARTHQUAKE: {"name": "Earthquake", "cost": Balance.QUAKE_COST, "cast": Cast.DRAG, "color": Color(0.85, 0.45, 0.25), "harvest": Balance.QUAKE_SOULS},
	Kind.VOLCANO: {"name": "Volcano", "cost": Balance.VOLCANO_COST, "cast": Cast.PLACED, "color": Color(1.0, 0.42, 0.12), "souls": Balance.RITUAL_SIZE, "harvest": Balance.VOLCANO_SOULS},
	# The god's own body, made of banked souls.
	Kind.AVATAR: {"name": "Avatar", "cost": Balance.AVATAR_COST, "cast": Cast.PLACED, "color": Color(0.95, 0.2, 0.3), "souls": Balance.RITUAL_SIZE, "harvest": Balance.AVATAR_SOULS},
	# Islands raised and drowned (roadmap 69): cast on open sea or on an
	# island, so they reach past the god's influence ("beyond", metres).
	Kind.RAISE_ISLAND: {"name": "Raise an Island", "cost": Balance.ISLAND_COST, "cast": Cast.PLACED, "color": Color(0.42, 0.40, 0.44), "souls": Balance.RITUAL_SIZE, "harvest": Balance.ISLAND_SOULS, "beyond": Balance.ISLAND_REACH},
	Kind.DROWNING: {"name": "The Drowning", "cost": Balance.DROWN_COST, "cast": Cast.PLACED, "color": Color(0.20, 0.42, 0.62), "souls": Balance.RITUAL_SIZE, "harvest": Balance.DROWN_SOULS, "beyond": Balance.ISLAND_REACH},
	# Roadmap 81. The wave is dragged from the sea, so it may start out
	# past the god's influence.
	Kind.TIDAL_WAVE: {"name": "Tidal Wave", "cost": Balance.TIDE_COST, "cast": Cast.DRAG, "color": Color(0.36, 0.66, 0.68), "beyond": Balance.TIDE_BEYOND},
	Kind.LOCUST_SWARM: {"name": "Locust Swarm", "cost": Balance.LOCUST_COST, "cast": Cast.PLACED, "color": Color(0.65, 0.54, 0.25)},
	Kind.PLAGUE_OF_RATS: {"name": "Plague of Rats", "cost": Balance.RATS_COST, "cast": Cast.PLACED, "color": Color(0.62, 0.50, 0.44)},
	Kind.NIGHT_TERRORS: {"name": "Night Terrors", "cost": Balance.TERROR_COST, "cast": Cast.PLACED, "color": Color(0.56, 0.34, 0.86)},
	Kind.CALL_OF_THE_WILD: {"name": "Call of the Wild", "cost": Balance.WILD_COST, "cast": Cast.PLACED, "color": Color(0.82, 0.36, 0.24)},
	# Curses: taken up from the curse menu (V), not the bar.
	Kind.CURSE_BARREN: {"name": "Barrenness", "cost": Balance.CURSE_BARREN_COST, "cast": Cast.PLACED, "color": Color(0.62, 0.55, 0.40)},
	Kind.CURSE_ILL_LUCK: {"name": "Ill Luck", "cost": Balance.CURSE_ILL_LUCK_COST, "cast": Cast.PLACED, "color": Color(0.55, 0.70, 0.35)},
	Kind.CURSE_MADNESS: {"name": "Madness", "cost": Balance.CURSE_MADNESS_COST, "cast": Cast.PLACED, "color": Color(0.72, 0.35, 1.0)},
}

## The order of the miracle bar (number keys 1, 2, ...).
const BAR := [Kind.FIREBALL, Kind.LIGHTNING, Kind.RAIN, Kind.STORM, Kind.WIND, Kind.HEATWAVE, Kind.PESTILENCE, Kind.RAISE_DEAD, Kind.HELLFIRE, Kind.OPEN_GRAVES, Kind.BLOODLUST, Kind.FOG, Kind.COLD_SNAP, Kind.SOUL_HOST, Kind.EARTHQUAKE, Kind.VOLCANO, Kind.AVATAR, Kind.RAISE_ISLAND, Kind.DROWNING, Kind.TIDAL_WAVE, Kind.LOCUST_SWARM, Kind.PLAGUE_OF_RATS, Kind.NIGHT_TERRORS, Kind.CALL_OF_THE_WILD]
## The curses, in the curse menu's order (V, then 1, 2, 3).
const CURSES := [Kind.CURSE_BARREN, Kind.CURSE_ILL_LUCK, Kind.CURSE_MADNESS]
## Everything the caster can take up: the bar, then the curses. The caster's
## selected index counts through this.
const PICK := [Kind.FIREBALL, Kind.LIGHTNING, Kind.RAIN, Kind.STORM, Kind.WIND, Kind.HEATWAVE, Kind.PESTILENCE, Kind.RAISE_DEAD, Kind.HELLFIRE, Kind.OPEN_GRAVES, Kind.BLOODLUST, Kind.FOG, Kind.COLD_SNAP, Kind.SOUL_HOST, Kind.EARTHQUAKE, Kind.VOLCANO, Kind.AVATAR, Kind.RAISE_ISLAND, Kind.DROWNING, Kind.TIDAL_WAVE, Kind.LOCUST_SWARM, Kind.PLAGUE_OF_RATS, Kind.NIGHT_TERRORS, Kind.CALL_OF_THE_WILD, Kind.CURSE_BARREN, Kind.CURSE_ILL_LUCK, Kind.CURSE_MADNESS]


static func display_name(kind: Kind) -> String:
	return DEFS[kind].name


static func cost(kind: Kind) -> float:
	return DEFS[kind].cost


## Whether [param kind] can be cast beyond the god's influence (costing
## Balance.FAR_CAST_COST times as much out there).
static func casts_far(kind: Kind) -> bool:
	return DEFS[kind].get("far", false)


## How far (m) past the god's influence [param kind] can still be cast, at
## its usual price (0 for most: only inside it).
static func beyond(kind: Kind) -> float:
	return DEFS[kind].get("beyond", 0.0)


static func cast_style(kind: Kind) -> Cast:
	return DEFS[kind].cast


static func color(kind: Kind) -> Color:
	return DEFS[kind].color


## How far round the hand a miracle reaches, in metres: the targeting ring
## drawn under the hand while it is in hand. 0 for miracles with no reach
## to show: the weather that covers the whole island, and the ones dragged
## across the land (the drag shows itself). A rain or storm cloud's size
## varies; the ring shows a middling one.
static func reach(kind: Kind) -> float:
	match kind:
		Kind.FIREBALL:
			return Balance.FIREBALL_RADIUS
		Kind.LIGHTNING:
			return Balance.LIGHTNING_IGNITE_RADIUS
		Kind.RAIN, Kind.STORM:
			return 14.0
		Kind.PESTILENCE:
			return Balance.MIASMA_RADIUS
		Kind.RAISE_DEAD:
			return Balance.RAISE_RADIUS
		Kind.HELLFIRE:
			return Balance.HELLFIRE_RADIUS
		Kind.OPEN_GRAVES:
			return Balance.OPEN_GRAVES_RADIUS
		Kind.BLOODLUST:
			return Balance.BLOODLUST_RADIUS
		Kind.SOUL_HOST:
			return Balance.HOST_SPREAD
		Kind.VOLCANO:
			return Balance.VOLCANO_RADIUS
		Kind.AVATAR:
			return Balance.AVATAR_STOMP_RADIUS
		Kind.RAISE_ISLAND, Kind.DROWNING:
			return Balance.ISLAND_RADIUS  # The Drowning's ring marks an island-sized mark under the hand.
		Kind.LOCUST_SWARM:
			return Balance.LOCUST_RADIUS
		Kind.PLAGUE_OF_RATS:
			return Balance.RATS_REACH
		Kind.NIGHT_TERRORS:
			return Balance.TERROR_RADIUS
		Kind.CALL_OF_THE_WILD:
			return Balance.WILD_FIGHT  # The ring shows where they will fight; they come from much further.
		Kind.CURSE_BARREN:
			return Balance.CURSE_BARREN_RADIUS
		Kind.CURSE_ILL_LUCK, Kind.CURSE_MADNESS:
			return Balance.CURSE_REACH
	return 0.0


## Banked souls a miracle spends (for the Soul Host, the price of one
## shade; 0 for miracles paid in belief alone).
static func harvest(kind: Kind) -> int:
	return DEFS[kind].get("harvest", 0)


## Whether the banked souls are paid for each of something (the Soul
## Host's shades) rather than once.
static func harvest_each(kind: Kind) -> bool:
	return DEFS[kind].get("each", false)


## Celebrants a great miracle consumes (0 for ordinary miracles).
static func souls(kind: Kind) -> int:
	return DEFS[kind].get("souls", 0)
