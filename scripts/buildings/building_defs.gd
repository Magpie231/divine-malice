class_name BuildingDefs
## Everything the player can build: name, footprint, cost and how much
## work it takes. Construction sites, the build menu and the settlement's
## placement checks all read from here. Tuning numbers live in Balance.

enum Kind { HOUSE, FIELD, TEMPLE, ALTAR, BARRACKS, NURSERY, PEST_HOUSE, WELL, IDOL, CAMP, QUARRY, PEN, RANGE, BRAZIER, GRANARY, MORGUE, WATCHTOWER, GIBBET, FISHING_HUT, SHIPYARD, LANDING, PIT, ARENA, PRISON, MONUMENT, TENEMENT, GRAVEYARD, LODGE }

const DEFS := {
	Kind.HOUSE: {
		"name": "House",
		"size": Vector2(6.0, 5.0),
		"height": 4.6,
		"cost": {"wood": Balance.HOUSE_WOOD, "stone": Balance.HOUSE_STONE},
		"work": Balance.HOUSE_BUILD_TIME,
		"blocks": true,
	},
	Kind.FIELD: {
		"name": "Field",
		"size": Vector2(14.0, 10.0),
		"height": 0.4,
		"cost": {"wood": Balance.FIELD_WOOD},
		"work": Balance.FIELD_BUILD_TIME,
		"blocks": false,
	},
	Kind.TEMPLE: {
		"name": "Temple",
		"size": Vector2(10.0, 8.0),
		"height": 9.0,
		"cost": {"wood": Balance.TEMPLE_WOOD, "stone": Balance.TEMPLE_STONE},
		"work": Balance.TEMPLE_BUILD_TIME,
		"blocks": true,
		"unique": true,
	},
	Kind.ALTAR: {
		"name": "Altar",
		"size": Vector2(5.0, 5.0),
		"height": 2.0,
		"cost": {"wood": Balance.ALTAR_WOOD, "stone": Balance.ALTAR_STONE},
		"work": Balance.ALTAR_BUILD_TIME,
		"blocks": true,
	},
	Kind.BARRACKS: {
		"name": "Barracks",
		"size": Vector2(8.0, 6.0),
		"height": 4.5,
		"cost": {"wood": Balance.BARRACKS_WOOD, "stone": Balance.BARRACKS_STONE},
		"work": Balance.BARRACKS_BUILD_TIME,
		"blocks": true,
	},
	Kind.NURSERY: {
		"name": "Nursery",
		"size": Vector2(7.0, 5.0),
		"height": 4.0,
		"cost": {"wood": Balance.NURSERY_WOOD, "stone": Balance.NURSERY_STONE},
		"work": Balance.NURSERY_BUILD_TIME,
		"blocks": true,
	},
	Kind.PEST_HOUSE: {
		"name": "Pest house",
		"size": PestHouse.SIZE,
		"height": 3.0,
		"cost": {"wood": Balance.PEST_HOUSE_WOOD, "stone": Balance.PEST_HOUSE_STONE},
		"work": Balance.PEST_HOUSE_BUILD_TIME,
		"blocks": false,  # A yard to walk into; only the hut is solid.
	},
	Kind.WELL: {
		"name": "Well",
		"size": Well.SIZE,
		"height": 2.6,
		"cost": {"wood": Balance.WELL_WOOD, "stone": Balance.WELL_STONE},
		"work": Balance.WELL_BUILD_TIME,
		"blocks": true,
	},
	Kind.IDOL: {
		"name": "Idol",
		"size": Idol.SIZE,
		"height": 2.6,
		"cost": {"wood": Balance.IDOL_WOOD, "stone": Balance.IDOL_STONE},
		"work": Balance.IDOL_BUILD_TIME,
		"blocks": true,
	},
	Kind.CAMP: {
		"name": "Woodcutter's camp",
		"size": Vector2(LumberCamp.SIZE.x, LumberCamp.SIZE.z),
		"height": LumberCamp.SIZE.y,
		"cost": {"wood": Balance.CAMP_WOOD, "stone": Balance.CAMP_STONE},
		"work": Balance.CAMP_BUILD_TIME,
		"blocks": true,
	},
	Kind.QUARRY: {
		"name": "Quarry",
		"size": Vector2(Quarry.SIZE.x, Quarry.SIZE.z),
		"height": Quarry.SIZE.y,
		"cost": {"wood": Balance.QUARRY_WOOD},
		"work": Balance.QUARRY_BUILD_TIME,
		"blocks": false,  # Quarriers work inside it, at the foot of the face.
	},
	Kind.PEN: {
		"name": "Goat pen",
		"size": Vector2(GoatPen.SIZE.x, GoatPen.SIZE.z),
		"height": GoatPen.SIZE.y,
		"cost": {"wood": Balance.PEN_WOOD},
		"work": Balance.PEN_BUILD_TIME,
		"blocks": false,  # A yard to walk through.
	},
	Kind.RANGE: {
		"name": "Archery range",
		"size": Vector2(ArcheryRange.SIZE.x, ArcheryRange.SIZE.z),
		"height": ArcheryRange.SIZE.y,
		"cost": {"wood": Balance.RANGE_WOOD, "stone": Balance.RANGE_STONE},
		"work": Balance.RANGE_BUILD_TIME,
		"blocks": true,
	},
	Kind.BRAZIER: {
		"name": "Brazier",
		"size": Vector2(Brazier.SIZE.x, Brazier.SIZE.z),
		"height": Brazier.SIZE.y,
		"cost": {"wood": Balance.BRAZIER_WOOD, "stone": Balance.BRAZIER_STONE},
		"work": Balance.BRAZIER_BUILD_TIME,
		"blocks": true,
	},
	Kind.GRANARY: {
		"name": "Granary",
		"size": Vector2(Granary.SIZE.x, Granary.SIZE.z),
		"height": Granary.SIZE.y,
		"cost": {"wood": Balance.GRANARY_WOOD, "stone": Balance.GRANARY_STONE},
		"work": Balance.GRANARY_BUILD_TIME,
		"blocks": true,
	},
	Kind.MORGUE: {
		"name": "Morgue",
		"size": Vector2(Morgue.SIZE.x, Morgue.SIZE.z),
		"height": Morgue.SIZE.y,
		"cost": {"wood": Balance.MORGUE_WOOD, "stone": Balance.MORGUE_STONE},
		"work": Balance.MORGUE_BUILD_TIME,
		"blocks": true,
	},
	Kind.WATCHTOWER: {
		"name": "Watchtower",
		"size": Vector2(Watchtower.SIZE.x, Watchtower.SIZE.z),
		"height": Watchtower.SIZE.y,
		"cost": {"wood": Balance.WATCHTOWER_WOOD, "stone": Balance.WATCHTOWER_STONE},
		"work": Balance.WATCHTOWER_BUILD_TIME,
		"blocks": true,
	},
	Kind.GIBBET: {
		"name": "Gibbet",
		"size": Vector2(Gibbet.SIZE.x, Gibbet.SIZE.z),
		"height": Gibbet.SIZE.y,
		"cost": {"wood": Balance.GIBBET_WOOD, "stone": Balance.GIBBET_STONE},
		"work": Balance.GIBBET_BUILD_TIME,
		"blocks": true,
	},
	Kind.FISHING_HUT: {
		"name": "Fishing hut",
		"size": Vector2(FishingHut.SIZE.x, FishingHut.SIZE.z),
		"height": FishingHut.SIZE.y,
		"cost": {"wood": Balance.FISHING_HUT_WOOD, "stone": Balance.FISHING_HUT_STONE},
		"work": Balance.FISHING_HUT_BUILD_TIME,
		"blocks": true,
	},
	Kind.SHIPYARD: {
		"name": "Shipyard",
		"size": Vector2(Shipyard.SIZE.x, Shipyard.SIZE.z),
		"height": Shipyard.SIZE.y,
		"cost": {"wood": Balance.SHIPYARD_WOOD, "stone": Balance.SHIPYARD_STONE},
		"work": Balance.SHIPYARD_BUILD_TIME,
		"blocks": true,
	},
	Kind.PIT: {
		"name": "Torture pit",
		"size": Vector2(TorturePit.SIZE.x, TorturePit.SIZE.z),
		"height": TorturePit.SIZE.y,
		"cost": {"wood": Balance.PIT_WOOD, "stone": Balance.PIT_STONE},
		"work": Balance.PIT_BUILD_TIME,
		"blocks": true,
	},
	Kind.ARENA: {
		"name": "Arena",
		"size": Vector2(Arena.SIZE.x, Arena.SIZE.z),
		"height": Arena.SIZE.y,
		"cost": {"wood": Balance.ARENA_WOOD, "stone": Balance.ARENA_STONE},
		"work": Balance.ARENA_BUILD_TIME,
		"blocks": false,
		"level": true,  # Walked into, but the ring wants a flat floor.
	},
	Kind.PRISON: {
		"name": "Prison",
		"size": Vector2(Prison.SIZE.x, Prison.SIZE.z),
		"height": Prison.SIZE.y,
		"cost": {"wood": Balance.PRISON_WOOD, "stone": Balance.PRISON_STONE},
		"work": Balance.PRISON_BUILD_TIME,
		"blocks": false,  # A yard to walk into; only the huts are solid.
	},
	Kind.MONUMENT: {
		"name": "Monument",
		"size": Vector2(Monument.SIZE.x, Monument.SIZE.z),
		"height": Monument.TOPS[0],
		"cost": {"wood": Balance.MONUMENT_WOOD, "stone": Balance.MONUMENT_STONE},
		"work": Balance.MONUMENT_BUILD_TIME,
		"blocks": true,
		"unique": true,
		"level": true,
	},
	Kind.TENEMENT: {
		"name": "Tenement",
		"size": Tenement.FOOTPRINT,
		"height": Tenement.PLINTH + Tenement.STOREY + 1.6,
		"cost": {"wood": Balance.TENEMENT_WOOD, "stone": Balance.TENEMENT_STONE},
		"work": Balance.TENEMENT_BUILD_TIME,
		"blocks": true,
	},
	Kind.LODGE: {
		"name": "Hunting lodge",
		"size": Vector2(HuntingLodge.SIZE.x, HuntingLodge.SIZE.z),
		"height": HuntingLodge.SIZE.y,
		"cost": {"wood": Balance.HUNTING_LODGE_WOOD, "stone": Balance.HUNTING_LODGE_STONE},
		"work": Balance.HUNTING_LODGE_BUILD_TIME,
		"blocks": true,
	},
	Kind.GRAVEYARD: {
		"name": "Graveyard",
		"size": Vector2(Graveyard.SIZE.x, Graveyard.SIZE.z),
		"height": Graveyard.SIZE.y,
		"cost": {"wood": Balance.GRAVEYARD_WOOD, "stone": Balance.GRAVEYARD_STONE},
		"work": Balance.GRAVEYARD_BUILD_TIME,
		"blocks": false,
	},
	# Not in the menu: a boat's landing plants it (Fleet.make_landing).
	Kind.LANDING: {
		"name": "Landing camp",
		"size": Vector2(LandingCamp.SIZE.x, LandingCamp.SIZE.z),
		"height": LandingCamp.SIZE.y,
		"cost": {},
		"work": 1.0,
		"blocks": false,
	},
}

## The order of the build menu.
const MENU := [Kind.HOUSE, Kind.FIELD, Kind.TEMPLE, Kind.ALTAR, Kind.BARRACKS, Kind.NURSERY, Kind.PEST_HOUSE, Kind.WELL, Kind.IDOL, Kind.CAMP, Kind.QUARRY, Kind.PEN, Kind.RANGE, Kind.BRAZIER, Kind.GRANARY, Kind.MORGUE, Kind.WATCHTOWER, Kind.GIBBET, Kind.FISHING_HUT, Kind.SHIPYARD, Kind.PIT, Kind.ARENA, Kind.PRISON, Kind.MONUMENT, Kind.TENEMENT, Kind.GRAVEYARD, Kind.LODGE]
## The key shown beside each menu entry (actions build_choice_1 and on).


static func display_name(kind: Kind) -> String:
	return DEFS[kind].name


static func size(kind: Kind) -> Vector2:
	return DEFS[kind].size


static func height(kind: Kind) -> float:
	return DEFS[kind].height


static func cost(kind: Kind) -> Dictionary:
	return DEFS[kind].cost


static func work(kind: Kind) -> float:
	return DEFS[kind].work


## Whether the finished building is solid to walkers.
static func blocks(kind: Kind) -> bool:
	return DEFS[kind].blocks


## Whether the ground is levelled under it: under anything solid, and
## under an open building that needs a flat floor (the arena's ring).
static func levels(kind: Kind) -> bool:
	return DEFS[kind].get("level", DEFS[kind].blocks)


## Whether a settlement can only have one.
static func unique(kind: Kind) -> bool:
	return DEFS[kind].get("unique", false)


## The finished building's look, for the construction site to raise.
static func make_visual(kind: Kind, whitewashed := false) -> Node3D:
	match kind:
		Kind.HOUSE:
			return House.make_visual()
		Kind.TEMPLE:
			return Temple.make_visual()
		Kind.ALTAR:
			return Altar.make_visual()
		Kind.BARRACKS:
			return Barracks.make_visual()
		Kind.NURSERY:
			return Nursery.make_visual()
		Kind.PEST_HOUSE:
			return PestHouse.make_visual(whitewashed)
		Kind.WELL:
			return Well.make_visual()
		Kind.IDOL:
			return Idol.make_visual()
		Kind.CAMP:
			return LumberCamp.make_visual()
		Kind.QUARRY:
			return Quarry.make_visual()
		Kind.PEN:
			return GoatPen.make_visual()
		Kind.RANGE:
			return ArcheryRange.make_visual()
		Kind.BRAZIER:
			return Brazier.make_visual()
		Kind.GRANARY:
			return Granary.make_visual()
		Kind.MORGUE:
			return Morgue.make_visual()
		Kind.WATCHTOWER:
			return Watchtower.make_visual()
		Kind.GIBBET:
			return Gibbet.make_visual()
		Kind.FISHING_HUT:
			return FishingHut.make_visual()
		Kind.SHIPYARD:
			return Shipyard.make_visual()
		Kind.LANDING:
			return LandingCamp.make_visual(whitewashed)
		Kind.PIT:
			return TorturePit.make_visual()
		Kind.ARENA:
			return Arena.make_visual()
		Kind.PRISON:
			return Prison.make_visual()
		Kind.MONUMENT:
			return Monument.make_visual(0)
		Kind.TENEMENT:
			return Tenement.make_visual(1)
		Kind.GRAVEYARD:
			return Graveyard.make_visual(whitewashed)
		Kind.LODGE:
			return HuntingLodge.make_visual()
	return null


## "20 wood, 10 stone"
static func cost_text(kind: Kind) -> String:
	var parts: Array[String] = []
	var c := cost(kind)
	for resource: String in c:
		if int(c[resource]) > 0:
			parts.append("%d %s" % [c[resource], resource])
	return ", ".join(parts)


## The world-space (x/z) rectangle covered by a footprint of [param footprint]
## centred on [param center], turned by [param quarter] quarter-turns.
static func footprint_rect(center: Vector3, footprint: Vector2, quarter: int) -> Rect2:
	var s := footprint if quarter % 2 == 0 else Vector2(footprint.y, footprint.x)
	return Rect2(Vector2(center.x, center.z) - s * 0.5, s)


## Whether [param building] is a finished building of [param kind].
static func is_kind(building: Node, kind: Kind) -> bool:
	match kind:
		Kind.HOUSE:
			return building is House and not building is Nursery and not building is Tenement
		Kind.FIELD:
			return building is Field
		Kind.TEMPLE:
			return building is Temple
		Kind.ALTAR:
			return building is Altar
		Kind.BARRACKS:
			return building is Barracks
		Kind.NURSERY:
			return building is Nursery
		Kind.PEST_HOUSE:
			return building is PestHouse
		Kind.WELL:
			return building is Well
		Kind.IDOL:
			return building is Idol
		Kind.CAMP:
			return building is LumberCamp
		Kind.QUARRY:
			return building is Quarry
		Kind.PEN:
			return building is GoatPen
		Kind.RANGE:
			return building is ArcheryRange
		Kind.BRAZIER:
			return building is Brazier
		Kind.GRANARY:
			return building is Granary
		Kind.MORGUE:
			return building is Morgue
		Kind.WATCHTOWER:
			return building is Watchtower
		Kind.GIBBET:
			return building is Gibbet
		Kind.FISHING_HUT:
			return building is FishingHut
		Kind.SHIPYARD:
			return building is Shipyard
		Kind.LANDING:
			return building is LandingCamp
		Kind.PIT:
			return building is TorturePit
		Kind.ARENA:
			return building is Arena
		Kind.PRISON:
			return building is Prison
		Kind.MONUMENT:
			return building is Monument
		Kind.TENEMENT:
			return building is Tenement
		Kind.GRAVEYARD:
			return building is Graveyard
		Kind.LODGE:
			return building is HuntingLodge
	return false


## A new, finished building of [param kind] (not yet in the tree).
static func create(kind: Kind, terrain: Terrain) -> Node3D:
	match kind:
		Kind.HOUSE:
			return House.new()
		Kind.FIELD:
			var field := Field.new()
			field.size = size(kind)
			field.terrain = terrain
			return field
		Kind.TEMPLE:
			return Temple.new()
		Kind.ALTAR:
			return Altar.new()
		Kind.BARRACKS:
			return Barracks.new()
		Kind.NURSERY:
			return Nursery.new()
		Kind.PEST_HOUSE:
			return PestHouse.new()
		Kind.WELL:
			return Well.new()
		Kind.IDOL:
			return Idol.new()
		Kind.CAMP:
			return LumberCamp.new()
		Kind.QUARRY:
			return Quarry.new()
		Kind.PEN:
			return GoatPen.new()
		Kind.RANGE:
			return ArcheryRange.new()
		Kind.BRAZIER:
			return Brazier.new()
		Kind.GRANARY:
			return Granary.new()
		Kind.MORGUE:
			return Morgue.new()
		Kind.WATCHTOWER:
			return Watchtower.new()
		Kind.GIBBET:
			return Gibbet.new()
		Kind.FISHING_HUT:
			return FishingHut.new()
		Kind.SHIPYARD:
			return Shipyard.new()
		Kind.LANDING:
			return LandingCamp.new()
		Kind.PIT:
			return TorturePit.new()
		Kind.ARENA:
			return Arena.new()
		Kind.PRISON:
			return Prison.new()
		Kind.MONUMENT:
			return Monument.new()
		Kind.TENEMENT:
			return Tenement.new()
		Kind.GRAVEYARD:
			return Graveyard.new()
		Kind.LODGE:
			return HuntingLodge.new()
	return null
