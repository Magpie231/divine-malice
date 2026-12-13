extends Node3D
## Root of a running game: places the sun, founds the player's village on
## the starting plain and a good god's village across the island,
## populates the island with trees and boulders, and points the camera at
## the player's village.

@export var tree_attempts := 3600
@export var boulder_count := 90
## Screes: heaps of stones lying under steep slopes (environment pass).
@export var scree_count := 16
## Kept clear of trees and rocks for the player's first village.
@export var village_clearing_radius := 30.0
@export var hide_os_cursor := true

@onready var terrain: Terrain = $Terrain
@onready var props: Node3D = $Props
var _yard_pieces: Array[Node3D] = []
@onready var god_camera: GodCamera = $GodCamera
@onready var sun: DirectionalLight3D = $Sun
@onready var settlement: Settlement = $Settlement

## The opening workforce: two of each trade, plus a few idle hands.
const STARTING_JOBS := [
	Jobs.Job.WOODCUTTER, Jobs.Job.WOODCUTTER, Jobs.Job.QUARRIER, Jobs.Job.QUARRIER,
	Jobs.Job.FARMER, Jobs.Job.FARMER, Jobs.Job.FISHER, Jobs.Job.NONE, Jobs.Job.NONE, Jobs.Job.NONE,
]
## The good village's people: farmers, a fisher, a woodcutter, and two
## at prayer.
const RIVAL_JOBS := [
	Jobs.Job.FARMER, Jobs.Job.FARMER, Jobs.Job.FISHER, Jobs.Job.WOODCUTTER, Jobs.Job.QUARRIER,
	Jobs.Job.WORSHIPPER, Jobs.Job.WORSHIPPER, Jobs.Job.NONE, Jobs.Job.NONE,
]
## The good villages in the order their gods land (see [Succession]).
const GOOD_VILLAGE_NAMES := ["Olumbeni", "Ademora", "Kesuwe"]
## The trades of the extra founders a later good village brings.
const SUCCESSOR_JOBS := [Jobs.Job.FARMER, Jobs.Job.WOODCUTTER, Jobs.Job.NONE]

## The first good god's village (Olumbeni), and the good god looking
## after it. Later good gods are in [member good_gods].
var rival: Settlement
var good_god: GoodGod
## Every good god that has landed, in order.
var good_gods: Array[GoodGod] = []
var _clearings: Array[Vector3] = []


func _enter_tree() -> void:
	# Before the interface's controls are made, so they all wear the look.
	UiTheme.install()


func _ready() -> void:
	sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
	var fleet := Fleet.new()
	fleet.name = "Fleet"
	add_child(fleet)
	if not SaveGame.pending.is_empty():
		var data := SaveGame.pending
		SaveGame.pending = {}
		SaveGame.restore(self, data)
		for village: Settlement in get_tree().get_nodes_in_group("settlements"):
			if village.terrain == terrain:
				_lay_first_paths(village, false)
		_start_systems(data.camera.home)
		SaveGame.restore_late(data)
		(get_node("GameMenu") as GameMenu).reset_autosave()
		Events.say("The game is as you left it. So are they.")
		return
	var start := find_start_point()
	_found_village(start)
	_clearings.append(start)
	# A rival is the whole point of the game: if the island has no room far
	# enough away, settle for nearer.
	var rival_start := Vector3.INF
	for share: float in [1.0, 0.75, 0.5]:
		if rival_start == Vector3.INF:
			rival_start = find_rival_point(start, Balance.RIVAL_MIN_DISTANCE * share)
	if rival_start != Vector3.INF:
		_found_rival(rival_start)
		_clearings.append(rival_start)
	_populate()
	god_camera.snap(start, 35.0, 50.0, 75.0)
	_start_systems(start)
	(get_node("Herds") as Herds).populate(_clearings)
	(get_node("Wildlife") as Wildlife).populate(_clearings)
	Succession.current.arrivals = good_gods.size()
	var rules := Quips.island_rules(IslandRules.good_gods, IslandRules.raids, IslandRules.start, IslandRules.arrival)
	if not IslandRules.usual() and rules != "":
		Events.say(rules)


## Shadows only as far as the camera needs them, so the shadow map's detail
## goes where the player is looking: crisp close in, still covering the
## island from high up.
func _process(_delta: float) -> void:
	if sun and god_camera:
		sun.directional_shadow_max_distance = clampf(god_camera.distance * 2.6 + 60.0, 140.0, 900.0)


## The woodland, the game's rules and the menu, for a new game or a loaded one.
func _start_systems(home: Vector3) -> void:
	var grass := Grass.new()
	grass.name = "Grass"
	grass.terrain = terrain
	grass.god_camera = god_camera
	add_child(grass)
	var woodland := Woodland.new()
	woodland.name = "Woodland"
	woodland.terrain = terrain
	woodland.props = props
	add_child(woodland)
	var herds := Herds.new()
	herds.name = "Herds"
	herds.terrain = terrain
	herds.props = props
	add_child(herds)
	var wildlife := Wildlife.new()
	wildlife.name = "Wildlife"
	wildlife.terrain = terrain
	wildlife.props = props
	add_child(wildlife)
	var life := VillageLife.new()
	life.name = "VillageLife"
	add_child(life)
	var zealotry := Zealotry.new()
	zealotry.name = "Zealotry"
	add_child(zealotry)
	var petitions := Petitions.new()
	petitions.name = "Petitions"
	add_child(petitions)
	var island_events := IslandEvents.new()
	island_events.name = "IslandEvents"
	add_child(island_events)
	var alliance := Alliance.new()
	alliance.name = "Alliance"
	add_child(alliance)
	var ledger := Ledger.new()
	ledger.name = "Ledger"
	add_child(ledger)
	var spies := Spies.new()
	spies.name = "Spies"
	add_child(spies)
	var corruption := Corruption.new()
	corruption.name = "Corruption"
	corruption.terrain = terrain
	add_child(corruption)
	var mood := VillageMood.new()
	mood.name = "VillageMood"
	mood.terrain = terrain
	add_child(mood)
	var souls := Souls.new()
	souls.name = "Souls"
	add_child(souls)
	var thoughts_layer := CanvasLayer.new()
	thoughts_layer.name = "Thoughts"
	thoughts_layer.layer = 0
	add_child(thoughts_layer)
	var thoughts := ThoughtBubbles.new()
	thoughts.name = "ThoughtBubbles"
	thoughts_layer.add_child(thoughts)
	var sky := DayNight.new()
	sky.name = "DayNight"
	sky.sun = sun
	sky.world_environment = $WorldEnvironment
	add_child(sky)
	var chronicle := Chronicle.new()
	chronicle.name = "Chronicle"
	add_child(chronicle)
	var seasons := Seasons.new()
	seasons.name = "Seasons"
	seasons.terrain = terrain
	add_child(seasons)
	var shaper := LandShaper.new()
	shaper.name = "LandShaper"
	shaper.terrain = terrain
	add_child(shaper)
	var succession := Succession.new()
	succession.name = "Succession"
	succession.founder = found_good_village
	GoodGod.daughter_founder = found_daughter
	add_child(succession)
	var game := GameState.new()
	game.name = "GameState"
	game.settlement = settlement
	add_child(game)
	var director := MusicDirector.new()
	director.name = "MusicDirector"
	add_child(director)
	var menu := GameMenu.new()
	menu.name = "GameMenu"
	add_child(menu)
	var ceremonies := CeremonyMenu.new()
	ceremonies.name = "CeremonyMenu"
	ceremonies.settlement = settlement
	add_child(ceremonies)
	var curses := CurseMenu.new()
	curses.name = "CurseMenu"
	curses.settlement = settlement
	curses.caster = $MiracleCaster as MiracleCaster
	add_child(curses)
	god_camera.home_focus = home
	if hide_os_cursor and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## The flattest low plain near the middle of the island.
func find_start_point() -> Vector3:
	var best := Vector3.ZERO
	var best_score := INF
	var step := terrain.cell_size * 4.0
	var r := minf(terrain.half_extent * 0.6, terrain.home_radius * 0.75)
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			var h := terrain.height_at(x, z)
			if h > 2.5 and h < 12.0 and terrain.landmass_at(x, z) == 0:
				var roughness := 0.0
				for o: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]:
					roughness += absf(terrain.height_at(x + o.x, z + o.y) - h)
				var score := roughness + Vector2(x, z).length() * 0.02
				if score < best_score:
					best_score = score
					best = Vector3(x, h, z)
			z += step
		x += step
	return best

## The flattest low plain at least [constant Balance.RIVAL_MIN_DISTANCE]
## from [param start], preferring the nearer ones; INF if there is none.
func find_rival_point(start: Vector3, min_distance := Balance.RIVAL_MIN_DISTANCE) -> Vector3:
	return find_clear_point([Vector3(start.x, start.z, 0.0)], min_distance)


## The flattest low plain at least [param clearance] beyond the edge of
## every circle in [param avoid] (each x, z and radius), preferring the
## nearer ones; INF if there is none. [param on_islet] looks on the
## offshore islands instead of the home island.
func find_clear_point(avoid: Array[Vector3], clearance: float, on_islet := false) -> Vector3:
	var best := Vector3.INF
	var best_score := INF
	var step := terrain.cell_size * 4.0
	var r := terrain.half_extent * 0.92 if on_islet else minf(terrain.half_extent * 0.75, terrain.home_radius * 0.94)
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			var d := INF
			for c in avoid:
				d = minf(d, Vector2(x - c.x, z - c.y).length() - c.z)
			var h := terrain.height_at(x, z)
			var mass := terrain.landmass_at(x, z) if h > 2.5 else -1
			if d >= clearance and h > 2.5 and h < 12.0 and (mass > 0 if on_islet else mass == 0):
				var roughness := 0.0
				for o: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12), Vector2(20, 20), Vector2(-20, -20)]:
					var oh := terrain.height_at(x + o.x, z + o.y)
					roughness += absf(oh - h) + (20.0 if oh < 1.0 else 0.0)
				var score := roughness + minf(d - clearance, 200.0) * 0.05
				if score < best_score:
					best_score = score
					best = Vector3(x, h, z)
			z += step
		x += step
	return best


func _found_village(start: Vector3) -> void:
	# Lean, usual or rich, as chosen for this island (roadmap 71).
	_lay_out(settlement, start, IslandRules.start_jobs(STARTING_JOBS), IslandRules.start_houses(), 505)
	var share := IslandRules.start_share()
	settlement.add_resource("wood", roundi(Balance.STARTING_WOOD * share))
	settlement.add_resource("stone", roundi(Balance.STARTING_STONE * share))
	settlement.add_resource("food", roundi(Balance.STARTING_FOOD * share))
	settlement.add_belief(Balance.STARTING_BELIEF * share)


## Good village number [param index] (0 is Olumbeni), landed by
## [Succession]: on clear ground far from everyone's influence, stronger
## for each good god before it. Returns it, or null if there's no room.
func found_good_village(index: int) -> Settlement:
	var avoid: Array[Vector3] = []
	for node in get_tree().get_nodes_in_group("settlements"):
		var village := node as Settlement
		if village and not village.is_queued_for_deletion():
			avoid.append_array(village.influence_circles())
	if avoid.is_empty():
		return null
	# Every other good god after the first lands on an island offshore, if
	# one is free, and comes with a shipyard and a boat to cross back.
	if index % 2 == 1:
		var landing := find_clear_point(avoid, Balance.ISLET_CLEARANCE, true)
		if landing != Vector3.INF:
			_clear_ground(landing, village_clearing_radius * 0.7)
			var islanders := _found_rival(landing, index)
			if islanders:
				Shipyard.found_for(islanders, landing)
			return islanders
	for share: float in [1.0, 0.6, 0.3, 0.2]:
		var at := find_clear_point(avoid, Balance.SUCCESSION_CLEARANCE * share)
		if at != Vector3.INF:
			_clear_ground(at, village_clearing_radius)
			return _found_rival(at, index)
	return null


## The good village's shrine, facing its store at [param start] across a
## forecourt.
func _raise_shrine(village: Settlement, start: Vector3) -> void:
	for ring: float in [20.0, 24.0, 16.0]:
		for k: int in 8:
			var a := k * TAU / 8.0 + PI * 0.25
			var p := start + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = terrain.height_at(p.x, p.z)
			if village.can_place(BuildingDefs.Kind.TEMPLE, p) == "":
				village.build_temple(p)
				return


## Takes the trees and rocks off the ground a new village is laid out on.
func _clear_ground(at: Vector3, radius: float) -> void:
	for group: String in ["trees", "boulders"]:
		for node in get_tree().get_nodes_in_group(group):
			var prop := node as Node3D
			if prop and Vector2(prop.global_position.x - at.x, prop.global_position.z - at.z).length() < radius:
				prop.queue_free()


## A good god's village: a store, a field, houses, a shrine and devoted
## people in bleached cloth. Olumbeni ([param index] 0) has three houses
## and nine people, two at prayer; each later village brings more people,
## some already armed, another house, more belief, food and devotion, and
## raids sooner (Balance, "A longer game").
func _found_rival(start: Vector3, index := 0) -> Settlement:
	var village := Settlement.new()
	village.name = "Rival" if index == 0 else "Rival%d" % (index + 1)
	village.good = true
	village.village_name = GOOD_VILLAGE_NAMES[index] if index < GOOD_VILLAGE_NAMES.size() else "%s %d" % [GOOD_VILLAGE_NAMES[-1], index]
	village.devotion = minf(Balance.DEVOTION_START + index * Balance.SUCCESSOR_DEVOTION, Balance.DEVOTION_MAX)
	village.terrain = terrain
	add_child(village)
	var jobs := RIVAL_JOBS.duplicate()
	for k: int in index * Balance.SUCCESSOR_PEOPLE:
		jobs.append(SUCCESSOR_JOBS[k % SUCCESSOR_JOBS.size()])
	_lay_out(village, start, jobs, 3 + index, 606 + 101 * index)
	_raise_shrine(village, start)
	village.add_resource("food", Balance.RIVAL_STARTING_FOOD + index * Balance.SUCCESSOR_FOOD)
	village.add_resource("wood", Balance.STARTING_WOOD)
	village.add_resource("stone", Balance.RIVAL_STARTING_STONE)
	village.add_belief(Balance.RIVAL_STARTING_BELIEF + index * Balance.SUCCESSOR_BELIEF)
	# The worshippers go to the shrine now that it stands.
	var shrine := village.temple()
	for villager in village.villagers:
		if villager.job == Jobs.Job.WORSHIPPER and shrine:
			villager.set_job(Jobs.Job.WORSHIPPER, shrine.global_position, shrine)
	var god := GoodGod.new()
	god.name = "GoodGod" if index == 0 else "GoodGod%d" % (index + 1)
	god.settlement = village
	god._raid_timer = Balance.GOOD_RAID_FIRST / (1.0 + index) * IslandRules.raid_delay()
	god.archer_share = Balance.SUCCESSOR_ARCHERS[mini(index, Balance.SUCCESSOR_ARCHERS.size() - 1)]
	add_child(god)
	# Later gods come armed: men who aren't praying take up spears at once.
	var armed := 0
	for villager in village.villagers:
		if armed >= index * Balance.SUCCESSOR_DEFENDERS:
			break
		if villager.female or villager.is_child or villager.is_elder() or villager.job == Jobs.Job.WORSHIPPER:
			continue
		villager.set_job(Jobs.Job.SOLDIER, god.guard_post(armed))
		villager.arm_with(god.next_arms())
		armed += 1
	good_gods.append(god)
	if index == 0:
		rival = village
		good_god = god
	return village


## A daughter village of [param mother] at [param spot], founded by the
## settlers [param people] it sent (GoodGod.send_settlers): a store, a field,
## two houses, a well and a shrine, with its own good god. Returns it.
func found_daughter(mother: Settlement, spot: Vector3, people: Array) -> Settlement:
	if mother == null or not is_instance_valid(mother) or people.is_empty():
		return null
	spot.y = terrain.height_at(spot.x, spot.z)
	_clear_ground(spot, village_clearing_radius * 0.6)
	var taken: Array = []
	for node in get_tree().get_nodes_in_group("settlements"):
		taken.append((node as Settlement).village_name)
	var index := good_gods.size()
	var village := Settlement.new()
	village.name = "Daughter%d" % index
	village.good = true
	village.village_name = Names.village(taken)
	village.devotion = mother.devotion
	village.terrain = terrain
	add_child(village)
	_lay_out(village, spot, [], 2, 707 + 37 * index)
	_raise_shrine(village, spot)
	village.add_resource("food", Balance.GOOD_DAUGHTER_FOOD)
	village.add_resource("wood", Balance.GOOD_DAUGHTER_WOOD)
	village.add_resource("stone", Balance.GOOD_DAUGHTER_STONE)
	village.add_belief(Balance.GOOD_DAUGHTER_BELIEF)
	var shrine := village.temple()
	var farmers := 0
	var prays := false
	for v: Villager in people:
		if not is_instance_valid(v) or not v.is_alive():
			continue
		village.adopt(v)
		if not prays and shrine:
			v.set_job(Jobs.Job.WORSHIPPER, shrine.global_position, shrine)
			prays = true
		elif farmers < Balance.FIELD_WORKERS:
			for b in village.buildings:
				if b is Field:
					v.set_job(Jobs.Job.FARMER, b.global_position)
					farmers += 1
					break
	village.assign_homes()
	var god := GoodGod.new()
	god.name = "GoodGod%d" % (index + 1)
	god.settlement = village
	god._raid_timer = Balance.GOOD_DAUGHTER_FIRST_RAID * IslandRules.raid_delay()
	var mother_god := mother.guardian as GoodGod
	god.archer_share = mother_god.archer_share if mother_god else 0.0
	add_child(god)
	good_gods.append(god)
	return village


## A store at [param start], a field beside it, [param house_count]
## houses and a villager for each of [param jobs].
func _lay_out(village: Settlement, start: Vector3, jobs: Array, house_count: int, seed_offset: int) -> void:
	village.terrain = terrain
	terrain.flatten(start, 6.0, start.y)
	village.build_storehouse(start)
	# The field goes on whichever nearby side of the storehouse is flattest.
	var best := start + Vector3(18.0, 0.0, 0.0)
	var best_rough := INF
	for k: int in 8:
		var a := k * TAU / 8.0
		var p := start + Vector3(cos(a), 0.0, sin(a)) * 18.0
		var h := terrain.height_at(p.x, p.z)
		var rough := absf(h - start.y)
		for o: Vector2 in [Vector2(7, 5), Vector2(-7, 5), Vector2(7, -5), Vector2(-7, -5)]:
			rough += absf(terrain.height_at(p.x + o.x, p.z + o.y) - h)
		if h > 1.0 and rough < best_rough:
			best_rough = rough
			best = Vector3(p.x, h, p.z)
	terrain.flatten(best, 7.0, best.y)
	village.build_field(best)
	# Three houses for ten people: a couple of spare beds, so the first
	# children arrive without the player having to build first.
	_build_starting_houses(village, start, house_count)
	_build_starting_well(village, start)
	_lay_first_paths(village)
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.map_seed + seed_offset
	var founders: Array[Villager] = []
	for k: int in jobs.size():
		var a := k * TAU / jobs.size()
		var p := start + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(6.5, 9.0)
		founders.append(village.spawn_villager(p, jobs[k], Names.pick(rng)))
	Settlement.mix_generations(founders, rng)


## The village's first routes, already worn: from the store's door to each
## home's, to the well and to the field (the WI-56 review: a village should
## read from above as places joined by paths, not huts on a patch of dirt).
func _lay_first_paths(village: Settlement, lay_paths := true) -> void:
	var store := village.storehouse
	if store == null:
		return
	var hub := store.to_global(Vector3(0.0, 0.0, 4.2))
	var routes: Array[Vector3] = []
	for building in village.buildings:
		if building == store or not is_instance_valid(building):
			continue
		var end: Vector3
		if building.has_method("door_point"):
			end = building.door_point()
		elif building is Field:
			# To the near edge of the crops, not into them.
			var toward := (hub - building.global_position)
			toward.y = 0.0
			end = building.global_position + toward.normalized() * minf(6.5, toward.length())
		else:
			# The well and the rest: to their rim, on the store's side.
			var toward := (hub - building.global_position)
			toward.y = 0.0
			end = building.global_position + toward.normalized() * minf(2.2, toward.length())
		if lay_paths:
			terrain.lay_path(hub, end)
		routes.append(end)
	_dress_yard(village, hub, routes)


## No collisions or simulation RNG. Keep doorways, footprints and paths clear.
func _dress_yard(village: Settlement, hub: Vector3, routes: Array[Vector3]) -> void:
	var occupied := village.all_footprints()
	var placed: Array[Vector3] = []
	for end in routes:
		var along := end - hub
		along.y = 0.0
		if along.length() < 5.0:
			continue
		var side := along.normalized().cross(Vector3.UP)
		for k in 4:
			var stone := k < 2
			var p := hub + along * (0.56 if stone else 0.72)
			p += side * (2.5 if stone else 3.9) * (1.0 if k % 2 == 0 else -1.0)
			var at := Vector2(p.x, p.z)
			if terrain.path_at(p.x, p.z) > 0.45:
				continue
			if occupied.any(func(r: Rect2) -> bool: return r.grow(1.0).has_point(at)):
				continue
			p.y = terrain.height_at(p.x, p.z)
			if placed.any(func(q: Vector3) -> bool: return q.distance_to(p) < 1.9):
				continue
			var piece := Assets.instance_or_null(Assets.PATH_EDGE if stone else Assets.YARD_CLUMP)
			if not piece:
				continue
			props.add_child(piece)
			piece.global_position = p
			piece.rotation.y = -atan2(along.z, along.x)
			for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
				mesh.visibility_range_end = Balance.LOD_NEAR
				mesh.visibility_range_end_margin = Balance.LOD_MARGIN
			placed.append(p)
			_yard_pieces.append(piece)
	if not terrain.reshaped.is_connected(_clear_yard):
		terrain.reshaped.connect(_clear_yard)


## Retire decorations when construction or reshaping takes their ground.
func _clear_yard(region: Rect2) -> void:
	for i in range(_yard_pieces.size() - 1, -1, -1):
		var piece := _yard_pieces[i]
		if not is_instance_valid(piece):
			_yard_pieces.remove_at(i)
		elif region.grow(0.8).has_point(Vector2(piece.global_position.x, piece.global_position.z)):
			_yard_pieces.remove_at(i)
			piece.queue_free()


## A well near the store, so the village can fight its first fires.
func _build_starting_well(village: Settlement, start: Vector3) -> void:
	for ring: float in [9.0, 11.0, 14.0]:
		for k: int in 8:
			var a := k * TAU / 8.0 + PI * 0.4
			var p := start + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = terrain.height_at(p.x, p.z)
			if village.can_place(BuildingDefs.Kind.WELL, p) == "":
				village.build_well(p)
				return


## A couple of cottages on whichever spots near the store are free.
func _build_starting_houses(village: Settlement, start: Vector3, count: int) -> void:
	var built := 0
	for ring: float in [13.0, 17.0, 21.0]:
		for k: int in 12:
			if built >= count:
				return
			var a := k * TAU / 12.0 + PI * 0.75
			var p := start + Vector3(cos(a), 0.0, sin(a)) * ring
			p.y = terrain.height_at(p.x, p.z)
			if village.can_place(BuildingDefs.Kind.HOUSE, p) == "":
				village.build_house(p)
				built += 1


func _populate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.map_seed
	var extent := terrain.half_extent
	for _k: int in roundi(tree_attempts * terrain.map_scale()):
		var p := _random_land_point(rng, extent)
		if p == Vector3.INF or _in_clearing(p):
			continue
		# Woods: thick in their hearts, thinning to single trees at the edge
		# and the odd one standing alone in the open.
		var dense := Woodland.forest_at(terrain.map_seed, p.x, p.z)
		if rng.randf() > 0.035 + dense * 0.9:
			continue
		if p.y < 1.8 or p.y > 38.0 or terrain.normal_at(p.x, p.z).y < 0.86:
			continue
		var tree := TreeProp.new()
		tree.kind = TreeProp.Kind.PINE if p.y > 14.0 or rng.randf() < 0.35 else TreeProp.Kind.BROADLEAF
		# Old giants in the heart of a wood, young and stunted ones at its edge.
		tree.size = rng.randf_range(0.65, 1.1) + dense * rng.randf_range(0.0, 0.35)
		tree.position = p + Vector3.DOWN * 0.2
		# Each leans a little, more on a slope and in the open, away from the
		# wind off the sea.
		var lean := deg_to_rad(rng.randf_range(0.0, 3.0) + (1.0 - dense) * rng.randf_range(0.0, 3.5))
		var axis := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized()
		tree.basis = Basis(axis, lean) * Basis(Vector3.UP, rng.randf() * TAU)
		props.add_child(tree)
	var placed := 0
	var guard := 0
	var boulders := roundi(boulder_count * terrain.area_scale())
	while placed < boulders and guard < boulders * 20:
		guard += 1
		var p := _random_land_point(rng, extent)
		if p == Vector3.INF or p.y < 1.0 or _in_clearing(p):
			continue
		var boulder := Boulder.new()
		boulder.radius = rng.randf_range(0.6, 2.0)
		boulder.variant = rng.randi_range(0, Boulder.VARIANTS - 1)
		boulder.position = p + Vector3.UP * boulder.radius * 0.4
		boulder.rotation.y = rng.randf() * TAU
		props.add_child(boulder)
		boulder.sleeping = true
		placed += 1
	_scree(rng, extent)


## Heaps of fallen stones at the foot of the steepest slopes.
func _scree(rng: RandomNumberGenerator, extent: float) -> void:
	var heaps := 0
	var guard := 0
	var count := roundi(scree_count * terrain.area_scale())
	while heaps < count and guard < count * 60:
		guard += 1
		var p := _random_land_point(rng, extent)
		if p == Vector3.INF or p.y < 3.0 or _in_clearing(p):
			continue
		var n := terrain.normal_at(p.x, p.z)
		if n.y > 0.8:
			continue  # Only under steep ground.
		heaps += 1
		var downhill := Vector3(n.x, 0.0, n.z).normalized()
		for k: int in rng.randi_range(4, 8):
			var q := p + downhill * rng.randf_range(2.0, 9.0) + Vector3(rng.randf_range(-3.5, 3.5), 0.0, rng.randf_range(-3.5, 3.5))
			q.y = terrain.height_at(q.x, q.z)
			if q.y <= Terrain.SEA_LEVEL or _in_clearing(q):
				continue
			var boulder := Boulder.new()
			boulder.radius = rng.randf_range(0.45, 1.1)
			boulder.variant = rng.randi_range(0, Boulder.VARIANTS - 1)
			boulder.position = q + Vector3.UP * boulder.radius * 0.35
			boulder.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
			props.add_child(boulder)
			boulder.sleeping = true


func _random_land_point(rng: RandomNumberGenerator, extent: float) -> Vector3:
	var x := rng.randf_range(-extent, extent)
	var z := rng.randf_range(-extent, extent)
	var h := terrain.height_at(x, z)
	if h <= Terrain.SEA_LEVEL:
		return Vector3.INF
	return Vector3(x, h, z)


func _in_clearing(p: Vector3) -> bool:
	for start in _clearings:
		if Vector2(p.x - start.x, p.z - start.z).length() < village_clearing_radius:
			return true
	return false
