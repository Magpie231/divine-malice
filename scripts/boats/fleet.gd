class_name Fleet
extends Node
## Every boat on the sea, and who is waiting for one (roadmap 55; designed
## by Claude). Crossing is transparent to the rest of the game: a walker
## whose way lies over the water (Villager._walk) asks for a crossing, walks
## to the shore and waits; the village's next free boat comes for them,
## carries them over and sets them down, and they walk on as before. With
## no boats they can't cross, and the feed says so. Landing outside the
## village's influence plants a landing camp, so the god can build there.

static var current: Fleet

var boats: Array[Boat] = []
## Crossings asked for, oldest first: {who, village, dest, from_mass,
## to_mass, pickup, drop}.
var requests: Array[Dictionary] = []

var _clock := 0.0
var _warned := {}


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	step(delta)


func step(dt: float) -> void:
	_clock += dt
	_prune()
	for boat: Boat in boats.duplicate():
		if is_instance_valid(boat):
			boat.step(dt, self)
		else:
			boats.erase(boat)


# --- Boats --------------------------------------------------------------

## A new boat at [param yard]'s dock: a war canoe if [param war], blessed
## (blood on the bow) if [param blessed].
func launch(yard: Shipyard, war := false, blessed := false) -> Boat:
	var boat: Boat = WarCanoe.new() if war else Boat.new()
	boat.blessed = blessed
	boat.yard = yard
	boat.village = yard.village()
	add_child(boat)
	var dock := yard.dock_point()
	boat.global_position = dock if dock != Vector3.INF else yard.global_position
	boats.append(boat)
	return boat


func forget(boat: Boat) -> void:
	boats.erase(boat)


## The crossing boats still afloat that [param yard] built.
func boats_of(yard: Shipyard) -> Array[Boat]:
	var out: Array[Boat] = []
	for boat in boats:
		if is_instance_valid(boat) and boat.yard == yard and boat.afloat() and not boat is WarCanoe:
			out.append(boat)
	return out


## The war canoes still afloat that [param yard] built.
func war_canoes_of(yard: Shipyard) -> Array[Boat]:
	var out: Array[Boat] = []
	for boat in boats:
		if is_instance_valid(boat) and boat.yard == yard and boat.afloat() and boat is WarCanoe:
			out.append(boat)
	return out


## Whether [param village] has a war canoe afloat.
func has_war_canoe(village: Settlement) -> bool:
	for boat in boats:
		if is_instance_valid(boat) and boat.village == village and boat.afloat() and boat is WarCanoe:
			return true
	return false


## Whether the crossing [param r] is [param boat]'s to serve: a village
## with a war canoe sends its soldiers in it and everyone else in its boats
## (roadmap 79).
func _serves(boat: Boat, r: Dictionary) -> bool:
	if r.village != boat.village:
		return false
	var who := r.who as Villager
	var soldier := who != null and is_instance_valid(who) and (who.job == Jobs.Job.SOLDIER or who.is_raiding())
	if boat is WarCanoe:
		return soldier
	return not (soldier and has_war_canoe(boat.village))


## The boats still afloat that belong to [param village].
func boats_of_village(village: Settlement) -> Array[Boat]:
	var out: Array[Boat] = []
	for boat in boats:
		if is_instance_valid(boat) and boat.village == village and boat.afloat():
			out.append(boat)
	return out


# --- Crossings ----------------------------------------------------------

## Where [param v], at [param from] and bound for [param to], must wait
## for a boat, or Vector3.INF if their way doesn't cross the sea (or it
## does and their village has no boats: then they can't).
func crossing(v: Villager, from: Vector3, to: Vector3) -> Vector3:
	var terrain := v.terrain
	# Asked on every walk: labels a moment old will do while the coast moves.
	if terrain == null or v.settlement == null or terrain.landmass_count(true) < 2:
		return Vector3.INF
	var a := terrain.landmass_at(from.x, from.z, true)
	var b := terrain.landmass_at(to.x, to.z, true)
	if a < 0 or b < 0 or a == b:
		cancel(v)
		return Vector3.INF
	if boats_of_village(v.settlement).is_empty():
		# The last boat is gone: nobody waits for it, however long they have.
		cancel(v)
		_warn(v.settlement)
		return Vector3.INF
	var mine := request_of(v)
	if not mine.is_empty() and mine.from_mass == a and mine.to_mass == b and (mine.dest as Vector3).distance_to(to) < 0.5:
		return mine.pickup
	cancel(v)
	# Share the crossing others are already waiting for.
	var pickup := Vector3.INF
	var drop := Vector3.INF
	for r: Dictionary in requests:
		if r.village == v.settlement and r.from_mass == a and r.to_mass == b:
			pickup = r.pickup
			drop = r.drop
			break
	if pickup == Vector3.INF:
		for boat in boats_of_village(v.settlement):
			if boat.state in [Boat.State.TO_PICKUP, Boat.State.LOADING] and boat.from_mass == a and boat.to_mass == b:
				pickup = boat.pickup
				drop = boat.drop
				break
	if pickup == Vector3.INF:
		pickup = terrain.shore_of(a, to)
		drop = terrain.shore_of(b, pickup) if pickup != Vector3.INF else Vector3.INF
		var sea := terrain.sea_grid()
		if drop == Vector3.INF or sea.nearest_water(pickup) == Vector3.INF or sea.nearest_water(drop) == Vector3.INF:
			return Vector3.INF
		pickup = terrain.inland_of(pickup)
		drop = terrain.inland_of(drop)
	requests.append({"who": v, "village": v.settlement, "dest": to, "from_mass": a, "to_mass": b, "pickup": pickup, "drop": drop})
	return pickup


func request_of(v: Villager) -> Dictionary:
	for r: Dictionary in requests:
		if r.who == v:
			return r
	return {}


func cancel(v: Villager) -> void:
	for k: int in range(requests.size() - 1, -1, -1):
		if requests[k].who == v:
			requests.remove_at(k)


## The oldest crossing of [param boat]'s village that no boat is on its
## way to serve, or {}.
func next_request(boat: Boat) -> Dictionary:
	for r: Dictionary in requests:
		if not _serves(boat, r):
			continue
		var served := false
		for other in boats:
			if other != boat and is_instance_valid(other) and other.village == r.village and other.state in [Boat.State.TO_PICKUP, Boat.State.LOADING] and other.from_mass == r.from_mass and other.to_mass == r.to_mass and _serves(other, r):
				served = true
				break
		if not served:
			return r
	return {}


## Everyone waiting for [param boat]'s crossing, oldest first.
func waiting_at(boat: Boat) -> Array[Villager]:
	var out: Array[Villager] = []
	for r: Dictionary in requests:
		if r.from_mass == boat.from_mass and r.to_mass == boat.to_mass and _serves(boat, r):
			out.append(r.who)
	return out


func waiting_for(boat: Boat) -> int:
	return waiting_at(boat).size()


## Drops crossings nobody wants any more: the walker died, was grabbed,
## changed their mind or is already aboard. With no boat left in their
## village, those waiting give up at the water's edge.
func _prune() -> void:
	var no_boats := {}
	for k: int in range(requests.size() - 1, -1, -1):
		var r := requests[k]
		if not is_instance_valid(r.who):
			requests.remove_at(k)
			continue
		var v := r.who as Villager
		if not v.is_alive() or v.is_held or v.aboard != null or v.settlement != r.village or v._dest.distance_to(r.dest) > 0.5:
			requests.remove_at(k)
			continue
		if not no_boats.has(r.village):
			no_boats[r.village] = not is_instance_valid(r.village) or boats_of_village(r.village).is_empty()
		if no_boats[r.village]:
			requests.remove_at(k)
			v.came_ashore()  # Off the shore: their next step finds there is no crossing.


func _warn(village: Settlement) -> void:
	if village.good:
		return
	if _clock - float(_warned.get(village, -INF)) < 60.0:
		return
	_warned[village] = _clock
	village.say(Quips.cannot_cross(village.get_tree().get_nodes_in_group("shipyards").any(func(y: Node) -> bool: return (y as Shipyard).village() == village)))


# --- Landings -----------------------------------------------------------

## People set down at [param at] (from a boat at [param water]): if it's
## beyond [param village]'s influence, plant a landing camp so the god's
## reach follows them.
func make_landing(village: Settlement, at: Vector3, water: Vector3) -> LandingCamp:
	if village.in_influence(at):
		return null
	var inland := Vector3(at.x - water.x, 0.0, at.z - water.z)
	inland = inland.normalized() if inland.length() > 0.01 else Vector3.FORWARD
	for k: int in 8:
		var p := at + inland * (3.0 + k * 1.5)
		p.y = village.terrain.height_at(p.x, p.z)
		if village.can_place(BuildingDefs.Kind.LANDING, p, 0, true) == "":
			var camp := village.build_now(BuildingDefs.Kind.LANDING, p) as LandingCamp
			village.say(Quips.landing_camp(village.good))
			return camp
	return null


# --- Saving -------------------------------------------------------------

## Puts [param v] somewhere dry if they're aboard (for saving).
static func ashore_point(v: Villager) -> Vector3:
	if v.aboard and is_instance_valid(v.aboard):
		return v.aboard.safe_point()
	return v.global_position
