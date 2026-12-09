class_name MiracleDefs
## The god's miracles: what they cost and how they are cast. The miracle
## caster reads from here; tuning lives in Balance.

enum Kind { FIREBALL, LIGHTNING, RAIN, STORM, WIND, HEATWAVE }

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
}

## The order of the miracle bar (number keys 1, 2, ...).
const BAR := [Kind.FIREBALL, Kind.LIGHTNING, Kind.RAIN, Kind.STORM, Kind.WIND, Kind.HEATWAVE]


static func display_name(kind: Kind) -> String:
	return DEFS[kind].name


static func cost(kind: Kind) -> float:
	return DEFS[kind].cost


static func cast_style(kind: Kind) -> Cast:
	return DEFS[kind].cast


static func color(kind: Kind) -> Color:
	return DEFS[kind].color
