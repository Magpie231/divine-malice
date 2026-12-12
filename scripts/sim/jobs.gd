class_name Jobs
## Jobs, what they produce, where they are done, and how the player's
## orders (a right-click command or a villager dropped by the hand) become
## a job.

enum Job { NONE, WOODCUTTER, QUARRIER, FARMER, FISHER, BUILDER, WORSHIPPER, CELEBRANT, SOLDIER, MORTICIAN, JAILER, MASON, GRAVEDIGGER, BOATWRIGHT, HUNTER, FORAGER, HEALER }
## Trades a child can learn at a parent's side (roadmap 80): the plain,
## everyday ones, not the temple's, the army's or the dead's.
const TAUGHT: Array[Job] = [Job.WOODCUTTER, Job.QUARRIER, Job.FARMER, Job.FISHER, Job.BUILDER, Job.MASON, Job.BOATWRIGHT, Job.HUNTER, Job.FORAGER]
## What a soldier fights with, which says how they fight: a spear up close
## (the barracks), a bow from a distance (the archery range), or a torch for
## setting buildings alight (the brazier).
enum Arms { SPEAR, BOW, TORCH }

const ARMS_NAMES := {
	Arms.SPEAR: "Soldier",
	Arms.BOW: "Archer",
	Arms.TORCH: "Torchbearer",
}

const NAMES := {
	Job.NONE: "Idle",
	Job.WOODCUTTER: "Woodcutter",
	Job.QUARRIER: "Quarrier",
	Job.FARMER: "Farmer",
	Job.FISHER: "Fisher",
	Job.BUILDER: "Builder",
	Job.WORSHIPPER: "Worshipper",
	Job.CELEBRANT: "Celebrant",
	Job.SOLDIER: "Soldier",
	Job.MORTICIAN: "Mortician",
	Job.JAILER: "Jailer",
	Job.MASON: "Mason",
	Job.GRAVEDIGGER: "Gravedigger",
	Job.BOATWRIGHT: "Boatwright",
	Job.HUNTER: "Hunter",
	Job.FORAGER: "Forager",
	Job.HEALER: "Healer",
}

## Groups whose members can be worked, by job.
const SITE_GROUPS := {
	Job.WOODCUTTER: "trees",
	Job.QUARRIER: ["boulders", "quarries"],
	Job.FARMER: "fields",
	Job.BUILDER: "sites",
	Job.WORSHIPPER: "temples",
	Job.CELEBRANT: "altars",
	Job.SOLDIER: ["barracks", "ranges", "braziers", "watchtowers"],
	Job.MORTICIAN: "morgues",
	Job.JAILER: "prisons",
	Job.MASON: "monuments",
	Job.GRAVEDIGGER: "graveyards",
	Job.BOATWRIGHT: "shipyards",
	Job.HUNTER: "hunting_lodges",
	Job.HEALER: "pest_houses",
}

## How close to a work site a dropped villager must land to take that job.
const DROP_SNAP_RADIUS := 5.0


static func job_name(job: Job) -> String:
	return NAMES[job]


## What a soldier takes up at [param site]: a spear at the barracks, a bow
## at the archery range, a torch at the brazier; -1 where no arms are
## handed out.
static func arms_at(site: Node) -> int:
	if site is Barracks:
		return Arms.SPEAR
	if site is ArcheryRange or site is Watchtower:
		return Arms.BOW
	if site is Brazier:
		return Arms.TORCH
	return -1


static func resource_of(job: Job) -> String:
	match job:
		Job.WOODCUTTER:
			return "wood"
		Job.QUARRIER:
			return "stone"
		Job.FARMER, Job.FISHER, Job.FORAGER:
			return "food"
	return ""


static func work_time(job: Job) -> float:
	match job:
		Job.WOODCUTTER:
			return Balance.CHOP_TIME
		Job.QUARRIER:
			return Balance.MINE_TIME
		Job.FARMER:
			return Balance.FARM_TIME
		Job.FISHER:
			return Balance.FISH_TIME
		Job.FORAGER:
			return Balance.FORAGE_TIME
	return 1.0


## Whether [param worker] may work [param site] right now.
static func can_work(site: Node, worker: Node) -> bool:
	if site == null or not is_instance_valid(site) or site.is_queued_for_deletion():
		return false
	if not belongs_to(site, worker.get("settlement")):
		return false  # Another village's building.
	if site.has_method("can_be_worked") and not site.can_be_worked():
		return false
	if site.has_method("takes") and not site.takes(worker):
		return false  # A soldier drills where their own arms are taught.
	var slots: WorkSlots = site.get("work_slots")
	return slots != null and slots.is_free_for(worker)


## Whether [param site] is free to [param settlement]: its own buildings,
## or things that belong to nobody (trees, rocks, the sea).
static func belongs_to(site: Node, settlement: Settlement) -> bool:
	var owner_settlement := Settlement.owner_of(site)
	return owner_settlement == null or owner_settlement == settlement


## The best free site for [param job] near [param center], or null.
static func find_site(tree: SceneTree, job: Job, center: Vector3, radius: float, worker: Node3D) -> Node3D:
	if not SITE_GROUPS.has(job):
		return null
	var best: Node3D = null
	var best_score := INF
	var groups: Array = SITE_GROUPS[job] if SITE_GROUPS[job] is Array else [SITE_GROUPS[job]]
	var sites: Array[Node] = []
	for group: String in groups:
		sites.append_array(tree.get_nodes_in_group(group))
	for node in sites:
		var site := node as Node3D
		var d := _flat_distance(site.global_position, center)
		if d > radius or not can_work(site, worker):
			continue
		# Mostly "nearest to where I was told to work", partly "nearest to me".
		var score := d + 0.5 * _flat_distance(site.global_position, worker.global_position)
		if score < best_score:
			best_score = score
			best = site
	return best


## Where a worker should stand to work [param site].
static func work_position(site: Node3D, from: Vector3, rng: RandomNumberGenerator) -> Vector3:
	if site.has_method("work_position"):
		return site.work_position(from, rng)
	return site.global_position


## The job an order on [param target] (or on the ground at [param point])
## gives. [param on_water] is true when the order was given on the sea.
static func job_for(target: Node, point: Vector3, on_water: bool, terrain: Terrain) -> Job:
	if target is TreeProp:
		return Job.WOODCUTTER
	if target is Boulder or target is Quarry:
		return Job.QUARRIER
	if target is LumberCamp:
		return Job.WOODCUTTER  # Round the camp: it has no axe slots of its own.
	if target is FishingHut:
		return Job.FISHER  # Along the shore round the hut.
	if target is Field:
		return Job.FARMER
	if target is ConstructionSite:
		return Job.BUILDER
	if target is Temple:
		return Job.WORSHIPPER
	if target is Altar:
		return Job.CELEBRANT
	if target is Barracks or target is ArcheryRange or target is Brazier or target is Watchtower:
		return Job.SOLDIER
	if target is Morgue:
		return Job.MORTICIAN
	if target is Prison:
		return Job.JAILER
	if target is Monument:
		return Job.MASON
	if target is Graveyard:
		return Job.GRAVEDIGGER
	if target is Shipyard:
		return Job.BOATWRIGHT
	if target is HuntingLodge:
		return Job.HUNTER
	if target is PestHouse:
		return Job.HEALER
	if target == null and not on_water and terrain and crab_beach_at(terrain.get_tree(), point) != null:
		return Job.FORAGER  # Set down among the crabs: pick them.
	if target == null and (on_water or (terrain and terrain.is_shore(point))):
		return Job.FISHER
	return Job.NONE


static var _turned_away_at := -100000


## Whether [param villager] may take up [param job]: the living armies are
## men only, on both sides, but the dead serve whatever they were (Magpie's
## call); and a prophet has a calling instead of a trade.
static func can_take(villager: Villager, job: Job) -> bool:
	if villager.prophet and job != Job.NONE:
		return false
	if villager.champion and job != Job.SOLDIER:
		return false  # A champion fights; that is all he does now.
	return not (job == Job.SOLDIER and villager.female and not villager.undead)


## A right-click order: work the target, idle at the storehouse, or walk to
## the point and wait there.
static func give_order(villager: Villager, target: Node, point: Vector3, on_water := false) -> Job:
	if villager.is_child:
		villager.order_move(point)
		return Job.NONE
	if target is Storehouse:
		villager.set_job(Job.NONE, (target as Node3D).global_position)
		villager.order_move((target as Storehouse).deposit_point(villager.global_position))
		return Job.NONE
	if not belongs_to(target, villager.settlement):
		target = null  # Another village's building: just walk there.
	var job := job_for(target, point, on_water, villager.terrain)
	if villager.undead and job in [Job.WORSHIPPER, Job.CELEBRANT]:
		job = Job.NONE  # The undead have nothing left to pray with.
	# A plain walk is no job: anyone may be sent somewhere, a champion too.
	if job != Job.NONE and not can_take(villager, job):
		# Turned away: they stay at whatever they were doing.
		var now := Time.get_ticks_msec()
		if villager.settlement == Settlement.player and now - _turned_away_at > 2000:
			_turned_away_at = now  # One word for a whole group sent at once.
			var why := Quips.no_women_soldiers(villager.villager_name)
			if villager.prophet:
				why = Quips.prophet_busy(villager.villager_name)
			elif villager.champion:
				why = Quips.champion_busy(villager.villager_name)
			Events.say(why)
		return Job.NONE
	if job == Job.NONE:
		villager.order_move(point)
	else:
		var site := target as Node3D
		villager.set_job(job, site.global_position if site else point, site)
	return job


## A villager dropped gently by the hand takes the job of whatever they
## land next to. Dropped on open ground they keep their job, but now look
## for work around the new spot. Dropped by an altar, they are laid on it.
static func assign_from_drop(villager: Villager, point: Vector3, on_water := false) -> Job:
	villager.hang_from(null)
	villager.send_to(null)
	var gibbet := nearest_gibbet(villager.get_tree(), point)
	if gibbet and not villager.is_child and not villager.undead:
		villager.hang_from(gibbet)  # Before any kidnapping: a captive stays a captive.
		return villager.job
	var pen := nearest_pen(villager, point)
	if pen:
		villager.send_to(pen)  # Into the pit or the ring, captive or not.
		return villager.job
	if Spies.on_drop(villager, point):
		return villager.job  # Sent to live among them, or called home.
	_kidnap(villager, point)
	var slipway := Shipyard.hull_at(villager.get_tree(), point, villager.settlement)
	if slipway and not villager.is_child and slipway.bless_with(villager):
		return Job.NONE  # Blood on the bow (roadmap 79).
	var monument := monument_at(villager.get_tree(), point, villager.settlement)
	if monument and not villager.is_child and monument.immure(villager):
		return Job.NONE  # Set down on the stone: walled into it.
	if villager.job == Job.SOLDIER and Settlement.hostile_at(villager.get_tree(), point):
		villager.raid(point)  # Set down among the enemy: get on with it.
		return Job.SOLDIER
	var site := nearest_site(villager.get_tree(), point, DROP_SNAP_RADIUS, villager.settlement)
	if site is Altar:
		villager.offer_to(site as Altar)  # Remembers their job, in case of a reprieve.
		villager.set_job(Job.NONE, site.global_position)
		return Job.NONE
	if villager.is_child:
		villager.set_job(Job.NONE, point)
		return Job.NONE
	if site is Storehouse:
		villager.set_job(Job.NONE, site.global_position)
		return Job.NONE
	var job := job_for(site, point, on_water, villager.terrain)
	if job != Job.NONE and can_take(villager, job):
		villager.set_job(job, site.global_position if site else point, site)
		return job
	villager.set_job(villager.job, point)
	return villager.job


## The unfinished monument of [param settlement] whose stone [param point]
## is on (within its core), or null.
static func monument_at(tree: SceneTree, point: Vector3, settlement: Settlement) -> Monument:
	for node in tree.get_nodes_in_group("monuments"):
		var m := node as Monument
		if m == null or m.is_finished() or (settlement and not belongs_to(m, settlement)):
			continue
		if _flat_distance(m.global_position, point) <= Monument.CORE:
			return m
	return null


## A good god's villager set down inside the player's influence, and
## outside their own village's, belongs to the player now. Terrified.
static func _kidnap(villager: Villager, point: Vector3) -> void:
	var home := villager.settlement
	var player := Settlement.player
	if home == null or not home.good or player == null or not is_instance_valid(player):
		return
	if player.in_influence(point) and not home.in_influence(point):
		player.adopt(villager)
		villager.add_fear(Balance.FEAR_OF_KIDNAP)
		Events.say(Quips.kidnapped(villager.villager_name, home.village_name))


## The player's free gibbet within DROP_SNAP_RADIUS of [param point], or null.
static func nearest_gibbet(tree: SceneTree, point: Vector3) -> Gibbet:
	var best: Gibbet = null
	var best_d := DROP_SNAP_RADIUS
	for node in tree.get_nodes_in_group("gibbets"):
		var g := node as Gibbet
		if g == null or g.is_queued_for_deletion() or g.is_occupied() or Settlement.owner_of(g) != Settlement.player:
			continue
		var d := Vector2(g.global_position.x - point.x, g.global_position.z - point.z).length()
		if d < best_d:
			best_d = d
			best = g
	return best


## The player's torture pit, arena or prison near [param point] that will take
## [param villager] (DROP_SNAP_RADIUS from its edge), or null.
static func nearest_pen(villager: Villager, point: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := DROP_SNAP_RADIUS
	for group: String in ["pits", "arenas", "prisons"]:
		for node in villager.get_tree().get_nodes_in_group(group):
			var pen := node as Node3D
			if pen == null or pen.is_queued_for_deletion() or Settlement.owner_of(pen) != Settlement.player:
				continue
			if not pen.call("can_take", villager):
				continue
			var d := _flat_distance(pen.global_position, point) - float(pen.call("footprint_radius"))
			if d < best_d:
				best_d = d
				best = pen
	return best


## The nearest work site or storehouse within [param radius] of [param point].
## With [param settlement], other villages' buildings are skipped.
static func nearest_site(tree: SceneTree, point: Vector3, radius: float, settlement: Settlement = null) -> Node3D:
	var best: Node3D = null
	var best_d := radius
	for group: String in ["trees", "boulders", "fields", "sites", "temples", "altars", "barracks", "storehouses", "camps", "quarries", "ranges", "braziers", "morgues", "watchtowers", "gibbets", "fishing_huts", "prisons", "monuments", "graveyards", "shipyards", "hunting_lodges", "pest_houses"]:
		for node in tree.get_nodes_in_group(group):
			var site := node as Node3D
			if site.get("is_held") == true:
				continue
			if site.has_method("is_grown") and not site.call("is_grown"):
				continue  # Saplings aren't worth anyone's time yet.
			if settlement and not belongs_to(site, settlement):
				continue
			# Distance to the site's edge, so big buildings are easy to hit.
			var d := _flat_distance(site.global_position, point)
			if site.has_method("footprint_radius"):
				d -= site.footprint_radius()
			if d < best_d:
				best_d = d
				best = site
	return best


## The crab beach whose sand [param point] is on, or null.
static func crab_beach_at(tree: SceneTree, point: Vector3) -> Node3D:
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("crab_beaches"):
		var beach := node as Node3D
		if beach and _flat_distance(beach.global_position, point) <= Balance.CRAB_BEACH_RADIUS:
			return beach
	return null


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
