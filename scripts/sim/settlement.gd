class_name Settlement
extends Node3D
## One village: its storehouse, its stock of goods, its buildings, the
## construction sites the player has placed, and its people. It also runs
## the village's life: meals from the store, homes, births and growing up,
## and keeps the god's belief and the reach of its influence.

signal stock_changed(kind: String, total: int)
signal villager_died(villager: Villager, cause: String)
signal building_finished(building: Node3D)
signal villager_born(villager: Villager)
## The area of influence grew or shrank.
signal influence_changed

## Gap kept between footprints (metres), so there is room to walk.
const BUILDING_GAP := 1.5
## Seconds between checks that everyone has a home.
const HOUSING_INTERVAL := 2.0

@export var terrain: Terrain

var storehouse: Storehouse
var stock := {"wood": 0, "stone": 0, "food": 0}
var villagers: Array[Villager] = []
var buildings: Array[Node3D] = []
var sites: Array[ConstructionSite] = []
## The god's mana, spent on miracles.
var belief := 0.0

var _footprints := {}  # building or site -> Rect2
var _last_shortage := {}  # resource -> msec
var _housing_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _terrified := false
var _despairing := false


func _ready() -> void:
	Events.terror.connect(terrify)


func _physics_process(delta: float) -> void:
	simulate_life(delta)


## Meals, growing up, homes and births, advanced by [param delta] seconds.
func simulate_life(delta: float) -> void:
	for villager in villagers.duplicate():
		if not is_instance_valid(villager) or not villager.is_alive():
			continue
		if villager.undead:
			# No meals, no feelings: just the slow business of falling apart.
			villager.undead_time -= delta
			if villager.undead_time <= 0.0:
				villager.die("decayed")
			continue
		_feed(villager, delta)
		_feel(villager, delta)
		if villager.is_child:
			villager.age += delta
			if villager.age >= Balance.CHILD_GROWTH_TIME:
				villager.grow_up()
				Events.say(Quips.grown_up(villager.villager_name))
	_housing_timer -= delta
	if _housing_timer <= 0.0:
		_housing_timer = HOUSING_INTERVAL
		assign_homes()
	for house in houses():
		_breed(house, delta)
	add_belief(float(adult_count()) * Balance.BELIEF_PASSIVE * delta)
	_report_mood()


# --- Fear and despair ---------------------------------------------------

## Frightens everyone within [param radius] of [param point]: up to
## [param amount] fear, less towards the edge.
func terrify(point: Vector3, amount: float, radius: float) -> void:
	for villager in villagers:
		if not villager.is_alive():
			continue
		var d := villager.global_position.distance_to(point)
		if d <= radius:
			villager.add_fear(amount * (1.0 - 0.5 * d / radius))


func average_fear() -> float:
	return _average("fear")


func average_despair() -> float:
	return _average("despair")


func broken_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.broken:
			n += 1
	return n


## Fear fades; fear held too long turns into despair, and despair breaks
## people.
func _feel(villager: Villager, delta: float) -> void:
	var over := villager.fear - Balance.DESPAIR_THRESHOLD
	if over > 0.0:
		villager.despair = minf(villager.despair + over * Balance.DESPAIR_RATE * delta, 1.0)
	else:
		villager.despair = maxf(villager.despair - Balance.DESPAIR_RECOVERY * delta, 0.0)
	villager.fear = maxf(villager.fear - Balance.FEAR_DECAY * delta, 0.0)
	if not villager.broken and villager.despair >= Balance.BROKEN_DESPAIR:
		villager.set_broken(true)
		Events.say(Quips.broken(villager.villager_name))
	elif villager.broken and villager.despair <= Balance.BROKEN_RECOVERY:
		villager.set_broken(false)


func _report_mood() -> void:
	if villagers.is_empty():
		return
	var fear := average_fear()
	if not _terrified and fear >= 0.5:
		_terrified = true
		Events.say(Quips.terrified())
	elif _terrified and fear < 0.2:
		_terrified = false
		Events.say(Quips.calm())
	var despair := average_despair()
	if not _despairing and despair >= 0.4:
		_despairing = true
		Events.say(Quips.despairing())
	elif _despairing and despair < 0.2:
		_despairing = false


## The average of [param property] over the living (the undead feel nothing).
func _average(property: String) -> float:
	var total := 0.0
	var n := 0
	for villager in villagers:
		if not villager.undead:
			total += villager.get(property)
			n += 1
	return total / n if n > 0 else 0.0


# --- Faith --------------------------------------------------------------

func add_belief(amount: float) -> void:
	belief += amount


## Spends [param amount] belief if there is enough. Returns whether it did.
func spend_belief(amount: float) -> bool:
	if belief < amount:
		return false
	belief -= amount
	return true


## How much harder [param villager] prays than a calm villager would.
func worship_multiplier(villager: Villager) -> float:
	return 1.0 + villager.fear * Balance.FEAR_WORSHIP_BONUS


## How much faster [param villager] works and walks than a calm villager.
func work_multiplier(villager: Villager) -> float:
	return 1.0 + villager.fear * Balance.FEAR_WORK_BONUS


func temple() -> Temple:
	for building in buildings:
		if building is Temple and is_instance_valid(building):
			return building
	return null


func altars() -> Array[Altar]:
	var out: Array[Altar] = []
	for building in buildings:
		if building is Altar and is_instance_valid(building) and not building.is_queued_for_deletion():
			out.append(building)
	return out


## The altar whose slab is under [param point], or null.
func altar_under(point: Vector3) -> Altar:
	for altar in altars():
		if altar.is_on_slab(point) and absf(point.y - altar.global_position.y) < 4.0:
			return altar
	return null


## The altar with the most celebrants kneeling around it, or null if
## there are none.
func ritual_altar() -> Altar:
	var best: Altar = null
	var most := 0
	for altar in altars():
		var n := altar.celebrants().size()
		if n > most:
			most = n
			best = altar
	return best


## Circles (Vector3: x, z, radius) that together make up the influence.
func influence_circles() -> Array[Vector3]:
	var circles: Array[Vector3] = []
	var sources: Array[Node3D] = buildings.duplicate()
	if storehouse:
		sources.append(storehouse)
	for building in sources:
		if not is_instance_valid(building) or building.is_queued_for_deletion():
			continue
		var r := Balance.TEMPLE_INFLUENCE_RADIUS if building is Temple else Balance.INFLUENCE_RADIUS
		circles.append(Vector3(building.global_position.x, building.global_position.z, r))
	return circles


## Whether the god's influence reaches [param point].
func in_influence(point: Vector3) -> bool:
	for c in influence_circles():
		if Vector2(point.x - c.x, point.z - c.y).length() <= c.z:
			return true
	return false


## Living adults (the undead don't count: they don't pray or breed).
func adult_count() -> int:
	var n := 0
	for villager in villagers:
		if not villager.is_child and not villager.undead:
			n += 1
	return n


## Villagers visibly sick with the plague.
func sick_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.health == Villager.Health.SICK:
			n += 1
	return n


func undead_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.undead:
			n += 1
	return n


func houses() -> Array[House]:
	var list: Array[House] = []
	for building in buildings:
		if building is House and is_instance_valid(building) and not building.is_queued_for_deletion():
			list.append(building)
	return list


func housing_capacity() -> int:
	var total := 0
	for house in houses():
		total += house.capacity
	return total


func housed_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.has_home():
			n += 1
	return n


func hungry_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.hunger >= 1.0:
			n += 1
	return n


func child_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.is_child:
			n += 1
	return n


## Gives every homeless villager a bed in the nearest house with room.
func assign_homes() -> void:
	for house in houses():
		house.prune()
	for villager in villagers:
		if villager.has_home() or not villager.is_alive() or villager.undead:
			continue
		var best: House = null
		var best_d := INF
		for house in houses():
			if house.has_room():
				var d := _flat_distance(house.global_position, villager.global_position)
				if d < best_d:
					best_d = d
					best = house
		if best == null:
			break
		best.move_in(villager)
	_match_lonely()


## Adults living alone move in together, so that a thinned-out village
## still has couples to breed.
func _match_lonely() -> void:
	var lonely: Array[House] = []
	for house in houses():
		if house.adult_count() == 1 and house.has_room():
			lonely.append(house)
	while lonely.size() >= 2:
		var host: House = lonely.pop_back()
		var other: House = lonely.pop_back()
		for resident in other.residents:
			if not resident.is_child:
				host.move_in(resident)
				break


## A new child, born at [param house]'s door.
func spawn_child(house: House) -> Villager:
	var at := house.door_point()
	var child := spawn_villager(at, Jobs.Job.NONE, Names.pick(_rng), true)
	house.move_in(child)
	villager_born.emit(child)
	Events.say(Quips.birth(child.villager_name))
	return child


func _feed(villager: Villager, delta: float) -> void:
	villager.hunger += delta / Balance.MEAL_INTERVAL
	if villager.hunger < 1.0:
		return
	if take_resource("food", Balance.FOOD_PER_MEAL) > 0:
		villager.hunger = maxf(villager.hunger - 1.0, 0.0)
		return
	report_shortage("food", Quips.hunger())
	if villager.hunger >= Balance.STARVE_AFTER_MEALS:
		villager.die("starved")


## A house with a couple and a free bed has a child now and then, as long
## as the store can spare the food.
func _breed(house: House, delta: float) -> void:
	if house.adult_count() < 2 or not house.has_room():
		return
	house.birth_timer -= delta * birth_rate(house)
	if house.birth_timer > 0.0:
		return
	house.birth_timer = Balance.BIRTH_INTERVAL * _rng.randf_range(0.7, 1.3)
	if stock.food < Balance.BIRTH_MIN_FOOD:
		return
	take_resource("food", Balance.BIRTH_FOOD)
	spawn_child(house)


## How fast [param house] produces children: slower the more its adults
## despair.
func birth_rate(house: House) -> float:
	var total := 0.0
	var adults := 0
	for villager in house.residents:
		if not villager.is_child:
			total += villager.despair
			adults += 1
	var despair := total / adults if adults > 0 else 0.0
	return maxf(1.0 - despair * Balance.DESPAIR_BIRTH_PENALTY, 0.0)


func add_resource(kind: String, amount: int) -> void:
	if amount <= 0:
		return
	stock[kind] = stock.get(kind, 0) + amount
	stock_changed.emit(kind, stock[kind])


## Takes up to [param amount] of [param kind] out of the store. Returns how
## much was actually there.
func take_resource(kind: String, amount: int) -> int:
	var got := mini(amount, stock.get(kind, 0))
	if got > 0:
		stock[kind] -= got
		stock_changed.emit(kind, stock[kind])
	return got


## Says that the store has run out of [param kind], but not too often.
func report_shortage(kind: String, text := "") -> void:
	var now := Time.get_ticks_msec()
	if now - _last_shortage.get(kind, -1000000) < Balance.SHORTAGE_MESSAGE_INTERVAL * 1000.0:
		return
	_last_shortage[kind] = now
	Events.say(text if text != "" else Quips.shortage(kind))


func build_storehouse(at: Vector3) -> Storehouse:
	storehouse = Storehouse.new()
	storehouse.settlement = self
	add_child(storehouse)
	storehouse.global_position = at
	var rect := BuildingDefs.footprint_rect(at, Vector2(Storehouse.SIZE.x, Storehouse.SIZE.z), 0)
	_register(storehouse, rect, true)
	return storehouse


func build_field(at: Vector3, size := Vector2(14.0, 10.0)) -> Field:
	var field := Field.new()
	field.size = size
	field.terrain = terrain
	add_child(field)
	field.global_position = at
	_register(field, BuildingDefs.footprint_rect(at, size, 0), false)
	return field


## A finished house, straight away (for the starting village and tests).
func build_house(at: Vector3, quarter := 0) -> House:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.HOUSE), quarter)
	var ground := _level_ground(at, rect)
	var house := House.new()
	add_child(house)
	house.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), Vector3(at.x, ground, at.z))
	_register(house, rect, true)
	return house


func build_altar(at: Vector3, quarter := 0) -> Altar:
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(BuildingDefs.Kind.ALTAR), quarter)
	var ground := _level_ground(at, rect)
	var altar := Altar.new()
	add_child(altar)
	altar.global_transform = Transform3D(Basis(Vector3.UP, quarter * PI * 0.5), Vector3(at.x, ground, at.z))
	_register(altar, rect, true)
	return altar


# --- Construction -------------------------------------------------------

## Why a [param kind] can't go at [param at] turned by [param quarter]
## quarter-turns, or "" if it can.
func can_place(kind: BuildingDefs.Kind, at: Vector3, quarter := 0) -> String:
	if terrain == null:
		return "There is no land here."
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(kind), quarter)
	if BuildingDefs.unique(kind) and _has_kind(kind):
		return "You already have a %s." % BuildingDefs.display_name(kind).to_lower()
	var low := INF
	var high := -INF
	for u: float in [0.0, 0.5, 1.0]:
		for v: float in [0.0, 0.5, 1.0]:
			var p := rect.position + rect.size * Vector2(u, v)
			var h := terrain.height_at(p.x, p.y)
			low = minf(low, h)
			high = maxf(high, h)
	if low < 0.5:
		return "Your followers cannot build on water."
	if high - low > Balance.BUILD_MAX_RISE:
		return "Too steep to build on."
	if storehouse and not in_influence(at):
		return "Outside your influence."
	var spaced := rect.grow(BUILDING_GAP)
	for other: Node in _footprints:
		if is_instance_valid(other) and spaced.intersects(_footprints[other]):
			return "Something is already built there."
	var clear := rect.grow(0.5)
	for node in get_tree().get_nodes_in_group("trees"):
		var p := (node as Node3D).global_position
		if clear.has_point(Vector2(p.x, p.z)):
			return "Trees are in the way. Remove them first."
	for node in get_tree().get_nodes_in_group("boulders"):
		var p := (node as Node3D).global_position
		if clear.has_point(Vector2(p.x, p.z)):
			return "Rocks are in the way. Remove them first."
	return ""


## Places a construction site, levels its ground and drafts idle villagers
## to build it. Returns null if it can't go there.
func place_site(kind: BuildingDefs.Kind, at: Vector3, quarter := 0) -> ConstructionSite:
	if can_place(kind, at, quarter) != "":
		return null
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(kind), quarter)
	var ground := _level_ground(at, rect) if BuildingDefs.blocks(kind) else _average_height(rect)
	var site := ConstructionSite.new()
	site.kind = kind
	site.quarter = quarter
	site.settlement = self
	site.terrain = terrain
	add_child(site)
	site.global_position = Vector3(at.x, ground, at.z)
	site.completed.connect(_on_site_completed)
	sites.append(site)
	_register(site, rect, false)
	for villager in villagers:
		if villager.job == Jobs.Job.BUILDER:
			villager.poke()
	var drafted := _draft_builders(site)
	Events.say(Quips.site_placed(site.display_name(), drafted))
	return site


## Whether a finished building or a site of [param kind] exists.
func _has_kind(kind: BuildingDefs.Kind) -> bool:
	for site in sites:
		if is_instance_valid(site) and site.kind == kind:
			return true
	for building in buildings:
		if is_instance_valid(building) and BuildingDefs.is_kind(building, kind):
			return true
	return false


func builder_count() -> int:
	var n := 0
	for villager in villagers:
		if villager.job == Jobs.Job.BUILDER:
			n += 1
	return n


func _draft_builders(site: ConstructionSite) -> int:
	var wanted := Balance.AUTO_BUILDERS - builder_count()
	var drafted := 0
	for villager in villagers:
		if drafted >= wanted:
			break
		if villager.job != Jobs.Job.NONE or villager.is_child or villager.broken:
			continue
		if villager.is_alive() and not villager.is_held:
			villager.set_job(Jobs.Job.BUILDER, site.global_position, site)
			if villager.job == Jobs.Job.BUILDER:
				drafted += 1
	return drafted


func _on_site_completed(site: ConstructionSite, building: Node3D) -> void:
	sites.erase(site)
	_footprints.erase(site)
	add_child(building)
	building.global_transform = site.global_transform
	_register(building, site.footprint_rect(), BuildingDefs.blocks(site.kind))
	Events.say(Quips.built(site.display_name()))
	building_finished.emit(building)


## Records a building's footprint, and makes it solid to walkers if
## [param solid]. Footprints are forgotten when the building goes.
func _register(building: Node3D, rect: Rect2, solid: bool) -> void:
	_footprints[building] = rect
	if building != storehouse and not building is ConstructionSite:
		buildings.append(building)
		influence_changed.emit()
	if solid and terrain:
		# Every cell the walls overlap is blocked, so shrink the rectangle a
		# little: a wall that only grazes a cell shouldn't close it.
		terrain.nav().block_rect(building.get_instance_id(), rect.grow(-0.4))
	building.tree_exiting.connect(_on_building_gone.bind(building))


func _on_building_gone(building: Node3D) -> void:
	_footprints.erase(building)
	if building is ConstructionSite:
		sites.erase(building)
	if buildings.has(building):
		buildings.erase(building)
		influence_changed.emit()
	if terrain:
		terrain.nav().unblock(building.get_instance_id())


## Flattens the ground under [param rect] to its average height, and
## returns that height.
func _level_ground(at: Vector3, rect: Rect2) -> float:
	var ground := _average_height(rect)
	var reach := rect.size.length() * 0.5
	# Leave the ground under everything already built alone, out to the
	# next grid vertex so the slope between vertices doesn't tilt it either.
	var keep: Array[Rect2] = []
	for other: Node in _footprints:
		if is_instance_valid(other):
			keep.append((_footprints[other] as Rect2).grow(terrain.cell_size))
	terrain.flatten(Vector3(at.x, 0.0, at.z), reach, ground, 4.0, keep)
	_reseat(Vector3(at.x, 0.0, at.z), reach + 4.0)
	return ground


func _average_height(rect: Rect2) -> float:
	var total := 0.0
	for u: float in [0.0, 0.5, 1.0]:
		for v: float in [0.0, 0.5, 1.0]:
			var p := rect.position + rect.size * Vector2(u, v)
			total += terrain.height_at(p.x, p.y)
	return total / 9.0


## Puts rooted trees and standing villagers back on the ground after it
## has been reshaped around [param center].
func _reseat(center: Vector3, radius: float) -> void:
	for node in get_tree().get_nodes_in_group("trees"):
		var tree_prop := node as TreeProp
		var p := tree_prop.global_position
		if tree_prop.rooted and _flat_distance(p, center) < radius:
			tree_prop.global_position.y = terrain.height_at(p.x, p.z) - 0.2
	for villager in villagers:
		var p := villager.global_position
		if villager.freeze and not villager.is_held and _flat_distance(p, center) < radius:
			villager.global_position.y = terrain.height_at(p.x, p.z)


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func spawn_villager(at: Vector3, job: Jobs.Job, villager_name: String, child := false) -> Villager:
	var villager := Villager.new()
	villager.villager_name = villager_name
	villager.is_child = child
	villager.settlement = self
	villager.terrain = terrain
	villager.job = job
	villager.work_center = at
	add_child(villager)
	villager.global_position = Vector3(at.x, terrain.height_at(at.x, at.z) if terrain else at.y, at.z)
	villagers.append(villager)
	villager.died.connect(_on_villager_died)
	villager.risen.connect(_on_villager_risen)
	villager.tree_exiting.connect(_on_villager_gone.bind(villager))
	return villager


func living_count() -> int:
	return villagers.size()


func _on_villager_died(villager: Villager, cause: String) -> void:
	villagers.erase(villager)
	villager_died.emit(villager, cause)
	if cause == "ritual":
		return  # The ritual announces itself, once for the whole ring.
	var altar := altar_under(villager.global_position)
	if altar:
		# Died on the slab: whatever the cause, the god takes it.
		altar.receive(villager, self, cause != "sacrificed")
	else:
		Events.say(Quips.death(villager.villager_name, cause))


func _on_villager_risen(villager: Villager) -> void:
	if not villagers.has(villager):
		villagers.append(villager)


func _on_villager_gone(villager: Villager) -> void:
	villagers.erase(villager)
