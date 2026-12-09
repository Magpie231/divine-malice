class_name MiracleDefs
## The god's miracles: what they cost and how they are cast. The miracle
## caster reads from here; tuning lives in Balance.

enum Kind { FIREBALL, LIGHTNING }

## How a miracle is cast with the hand.
enum Cast {
	## Appears in the hand; throw it like anything else.
	THROWN,
	## Strikes where the hand points; hold the button to keep striking.
	AIMED,
}

const DEFS := {
	Kind.FIREBALL: {"name": "Fireball", "cost": Balance.FIREBALL_COST, "cast": Cast.THROWN, "color": Color(1.0, 0.45, 0.1)},
	Kind.LIGHTNING: {"name": "Lightning", "cost": Balance.LIGHTNING_COST, "cast": Cast.AIMED, "color": Color(0.7, 0.78, 1.0)},
}

## The order of the miracle bar (number keys 1, 2, ...).
const BAR := [Kind.FIREBALL, Kind.LIGHTNING]


static func display_name(kind: Kind) -> String:
	return DEFS[kind].name


static func cost(kind: Kind) -> float:
	return DEFS[kind].cost


static func cast_style(kind: Kind) -> Cast:
	return DEFS[kind].cast


static func color(kind: Kind) -> Color:
	return DEFS[kind].color
