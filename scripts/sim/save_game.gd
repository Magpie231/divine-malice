class_name SaveGame
extends RefCounted
## Saving and loading a whole game. [method capture] turns the running game
## into plain data (dictionaries, arrays, numbers, vectors); [method write]
## stores it compressed in user://saves/; loading reads it into
## [member pending] and reloads the main scene, which rebuilds the world
## from it with [method restore] instead of founding a new one.
##
## Everything that refers to something else (a villager's home, a worker's
## tree, a burning house) is saved as an id, and joined up again once every
## object exists. What's in the middle of happening is mostly let go: a
## villager in the hand or in the air lands where they were, couples and
## ceremonies start over, builders fetch their loads again, a missionary
## goes home. Everyone then picks up their work as if nothing happened.

const VERSION := 1
const DIR := "user://saves/"
const EXTENSION := ".dmsave"
const QUICK_SLOT := "quick"
const AUTO_SLOT := "auto"
## Manual slots offered in the menu.
const SLOTS := ["slot1", "slot2", "slot3", "slot4", "slot5"]

## A save waiting to be loaded into the next main scene.
static var pending: Dictionary = {}


# --- Files --------------------------------------------------------------

static func path_for(slot: String) -> String:
	return DIR + slot + EXTENSION


## Saves [param data] (from [method capture]) to [param slot].
static func write(slot: String, data: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(DIR)
	var tmp := path_for(slot) + ".tmp"
	var file := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(data)
	file.close()
	# Swap the finished file in, so a crash mid-save never spoils the old one.
	return DirAccess.rename_absolute(tmp, path_for(slot))


## The save in [param slot], or an empty dictionary if there is none or it
## can't be read.
static func read(slot: String) -> Dictionary:
	var path := path_for(slot)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return {}
	var data: Variant = file.get_var()
	file.close()
	if not data is Dictionary or int((data as Dictionary).get("version", 0)) != VERSION:
		return {}
	return data


static func exists(slot: String) -> bool:
	return FileAccess.file_exists(path_for(slot))


## A one-line description of the save in [param slot] for the menu, or ""
## if the slot is empty.
static func describe(slot: String) -> String:
	var data := read(slot)
	if data.is_empty():
		return ""
	var meta: Dictionary = data.get("meta", {})
	var line := "%s · %d min · %d followers" % [meta.get("saved_at", "?"), int(meta.get("minutes", 0)), int(meta.get("followers", 0))]
	var rules: Dictionary = data.get("rules", {})
	var parts: Array[String] = []
	if int(rules.get("good_gods", Balance.GOOD_GODS)) != Balance.GOOD_GODS:
		parts.append(IslandRules.good_gods_text(int(rules.good_gods)))
	if int(rules.get("raids", IslandRules.Raids.USUAL)) != IslandRules.Raids.USUAL:
		parts.append(IslandRules.raids_text(int(rules.raids)))
	if int(rules.get("start", IslandRules.Start.USUAL)) != IslandRules.Start.USUAL:
		parts.append(IslandRules.start_text(int(rules.start)))
	if int(rules.get("arrival", IslandRules.Arrival.ONE_BY_ONE)) != IslandRules.Arrival.TOGETHER and int(rules.get("good_gods", Balance.GOOD_GODS)) > 1:
		parts.append(IslandRules.arrival_text(int(rules.get("arrival", IslandRules.Arrival.ONE_BY_ONE))))
	if not parts.is_empty():
		line += " · " + ", ".join(parts)
	return line


## Saves the running game in [param main] to [param slot].
static func save(main: Node, slot: String) -> Error:
	return write(slot, capture(main))


## Loads [param slot]: the current scene is replaced by the saved game.
## Returns false if there's nothing there to load.
static func load_slot(tree: SceneTree, slot: String) -> bool:
	var data := read(slot)
	if data.is_empty():
		return false
	pending = data
	Terrain.pending_load = data.terrain
	tree.paused = false
	Engine.time_scale = 1.0
	tree.reload_current_scene()
	return true


# --- Capture ------------------------------------------------------------

## The running game in [param main] as plain data.
static func capture(main: Node) -> Dictionary:
	var ids := {}
	var next := [0]
	var id := func(node: Variant) -> int:
		if node == null or not is_instance_valid(node):
			return -1
		if not ids.has(node):
			ids[node] = next[0]
			next[0] += 1
		return ids[node]
	var terrain: Terrain = main.terrain
	var villages: Array = []
	for node in main.get_tree().get_nodes_in_group("settlements"):
		villages.append(node)
	# The player's village first, so it's always index 0.
	villages.erase(main.settlement)
	villages.push_front(main.settlement)
	var data := {
		"version": VERSION,
		"meta": {},
		"rules": IslandRules.capture(),
		"terrain": {"seed": terrain.map_seed, "cells": terrain.cells, "home_radius": terrain.home_radius, "heights": terrain.heights, "wear": terrain.wear, "paths": terrain.paths, "corruption": terrain.corruption, "basalt": terrain.basalt},
		"trees": [],
		"boulders": [],
		"villages": [],
		"graves": [],
	}
	for node in main.get_tree().get_nodes_in_group("trees"):
		var tree := node as TreeProp
		if tree.is_queued_for_deletion():
			continue
		data.trees.append({"id": id.call(tree), "kind": tree.kind, "size": tree.size, "at": tree.global_transform,
			"rooted": tree.rooted, "wood": tree.wood, "charred": tree.charred, "withered": tree.withered, "growth": tree.growth, "snag_age": tree.snag_age})
	for node in main.get_tree().get_nodes_in_group("boulders"):
		var boulder := node as Boulder
		if boulder.is_queued_for_deletion():
			continue
		data.boulders.append({"id": id.call(boulder), "radius": boulder.radius, "variant": boulder.variant,
			"at": boulder.global_transform, "stone": boulder.stone, "full": boulder._full_stone})
	for village: Settlement in villages:
		data.villages.append(_capture_village(village, id))
	for node in main.get_tree().get_nodes_in_group("graves"):
		var grave := node as Grave
		if grave.is_queued_for_deletion():
			continue
		data.graves.append({"village": villages.find(grave.get_parent()),
			"name": grave.buried_name, "female": grave.female, "risable": grave.risable, "age": grave._age, "at": grave.global_transform, "plot": grave.plot})
	# Villagers last: they refer to everything else.
	for k: int in villages.size():
		data.villages[k]["people"] = _capture_people(villages[k], villages, id)
	data["fire"] = _capture_fire(id)
	var abominations: Array = []
	for node in main.get_tree().get_nodes_in_group("abominations"):
		var abomination := node as Abomination
		if abomination and abomination.is_alive() and not abomination.is_queued_for_deletion():
			abominations.append(abomination.capture(villages))
	data["abominations"] = abominations
	data["curses"] = _capture_curses(main.get_tree(), id)
	data["plague"] = _capture_plague(id)
	data["weather"] = _capture_weather()
	var gods: Array = []
	for god: GoodGod in main.good_gods:
		if is_instance_valid(god) and villages.has(god.settlement):
			var g := _capture_good_god(god, id)
			g["village"] = villages.find(god.settlement)
			gods.append(g)
	data["good_gods"] = gods
	if Succession.current:
		data["succession"] = Succession.current.capture()
	var game := GameState.current
	if game:
		data["game"] = {"outcome": game.outcome, "won_by": game.won_by, "elapsed": game.elapsed, "deaths": game.deaths.duplicate(),
			"slain": game.enemies_slain, "speed": game.speed_index}
	if Corruption.current:
		data["corruption"] = {"souls": Corruption.current.souls, "timer": Corruption.current._timer}
	if LandShaper.current:
		data["land_shapings"] = LandShaper.current.capture()
	var fissures: Array = []
	for node in main.get_tree().get_nodes_in_group("fissures"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			fissures.append(node.capture())
	data["fissures"] = fissures
	# Islands rising or greening, and islands going under (roadmap 69).
	var islands: Array = []
	for node in main.get_tree().get_nodes_in_group("raised_islands"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			islands.append(node.capture())
	data["raised_islands"] = islands
	var drownings: Array = []
	for node in main.get_tree().get_nodes_in_group("drownings"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			drownings.append(node.capture())
	data["drownings"] = drownings
	if DayNight.current:
		data["day_night"] = DayNight.current.capture()
	if Seasons.current:
		data["seasons"] = Seasons.current.capture()
	if Chronicle.current:
		data["chronicle"] = Chronicle.current.capture()
	if IslandEvents.current:
		data["island_events"] = IslandEvents.current.capture()
	if Ledger.current:
		data["ledger"] = Ledger.current.capture()
	if Herds.current:
		data["animals"] = Herds.current.capture()
	if Wildlife.current:
		data["wildlife"] = Wildlife.current.capture()
	var woodland := Woodland.current
	if woodland:
		data["woodland"] = {"max": woodland.max_trees, "seed": woodland._seed_timer, "grow": woodland._grow_timer, "rain": woodland._rain_seed_timer}
	var cam: GodCamera = main.god_camera
	data["camera"] = {"focus": cam.focus, "yaw": cam.yaw, "pitch": cam.pitch, "distance": cam.distance, "home": cam.home_focus}
	var minutes := game.elapsed / 60.0 if game else 0.0
	data.meta = {"saved_at": Time.get_datetime_string_from_system(false, true), "minutes": minutes,
		"followers": (main.settlement as Settlement).living_count()}
	return data


static func _capture_village(village: Settlement, id: Callable) -> Dictionary:
	var out := {
		"name": village.village_name, "good": village.good, "converted": village.is_converted,
		"stock": village.stock.duplicate(), "belief": village.belief, "soul_names": village.soul_names.duplicate(), "feast_time": village.feast_time, "blood_night": village.blood_night, "souls": village.souls + (Souls.current.in_flight(village) if Souls.current else 0), "devotion": village.devotion, "awe": village.awe,
		"housing_timer": village._housing_timer,
		"buildings": [], "sites": [],
	}
	var all: Array = []
	all.append_array(village.stores)
	for b in village.buildings:
		if not all.has(b):
			all.append(b)
	for building: Node3D in all:
		if not is_instance_valid(building) or building.is_queued_for_deletion():
			continue
		var entry := {"id": id.call(building), "type": _type_of(building), "at": building.global_transform,
			"rect": village._footprints.get(building, Rect2())}
		if building is House:
			entry["birth_timer"] = (building as House).birth_timer
		if building is Tenement:
			entry["storeys"] = (building as Tenement).storeys
			entry["raising"] = (building as Tenement).raising
			entry["raise_progress"] = (building as Tenement).raise_progress
		if building is Field:
			var field := building as Field
			entry["size"] = field.size
			entry["fallow"] = field.fallow_time
			entry["moisture"] = field.moisture
		if building is Storehouse:
			entry["scorched"] = (building as Storehouse)._scorched
		if building is Altar:
			entry["glut"] = (building as Altar).glut
			entry["charge"] = (building as Altar).charge
		if building is Morgue:
			entry["humans"] = (building as Morgue).humans
			entry["beasts"] = (building as Morgue).beasts
			entry["progress"] = (building as Morgue).progress
		if building is Temple:
			entry["good"] = (building as Temple).good
		if building is PestHouse:
			entry["whitewashed"] = (building as PestHouse).whitewashed
		if building is FishingHut:
			entry["dried"] = (building as FishingHut).dried
		if building is HuntingLodge:
			entry["hung"] = (building as HuntingLodge).hung
		if building is Graveyard:
			entry["whitewashed"] = (building as Graveyard).whitewashed
			entry["bones"] = (building as Graveyard).bones
		if building is Monument:
			var m := building as Monument
			entry["stage"] = m.stage
			entry["progress"] = m.progress
			entry["immured"] = m.immured
			entry["fallen"] = m.fallen
		if building is Gibbet and (building as Gibbet).is_occupied():
			entry["hanged"] = id.call((building as Gibbet).body)
		if building is Shipyard:
			entry.merge((building as Shipyard).capture())
		var structure := Structure.of(building)
		if structure:
			entry["structure"] = structure.capture()
		out.buildings.append(entry)
	for site: ConstructionSite in village.sites:
		if not is_instance_valid(site) or site.is_queued_for_deletion():
			continue
		out.sites.append({"id": id.call(site), "kind": site.kind, "quarter": site.quarter, "at": site.global_position,
			"rect": village._footprints.get(site, Rect2()), "delivered": site.delivered.duplicate(), "work": site.work_done})
	return out


## The building's type, as [method _make_building] knows it.
static func _type_of(building: Node3D) -> String:
	if building is Storehouse: return "store"
	if building is Field: return "field"
	if building is Nursery: return "nursery"
	if building is Tenement: return "tenement"
	if building is Graveyard: return "graveyard"
	if building is HuntingLodge: return "hunting_lodge"
	if building is House: return "house"
	if building is PestHouse: return "pest_house"
	if building is Altar: return "altar"
	if building is Temple: return "temple"
	if building is Barracks: return "barracks"
	if building is Well: return "well"
	if building is Idol: return "idol"
	if building is LumberCamp: return "camp"
	if building is Quarry: return "quarry"
	if building is GoatPen: return "pen"
	if building is ArcheryRange: return "range"
	if building is Brazier: return "brazier"
	if building is Granary: return "granary"
	if building is Morgue: return "morgue"
	if building is Watchtower: return "watchtower"
	if building is Gibbet: return "gibbet"
	if building is FishingHut: return "fishing_hut"
	if building is Shipyard: return "shipyard"
	if building is LandingCamp: return "landing"
	if building is TorturePit: return "pit"
	if building is Arena: return "arena"
	if building is Prison: return "prison"
	if building is Monument: return "monument"
	return ""


static func _capture_people(village: Settlement, villages: Array, id: Callable) -> Array:
	var people: Array = []
	var seen := {}
	var everyone: Array = village.villagers.duplicate()
	# The dead stay where they fell, under the village they belonged to.
	for child in village.get_children():
		if child is Villager and not (child as Villager).is_alive() and not everyone.has(child):
			everyone.append(child)
	for v: Villager in everyone:
		if not is_instance_valid(v) or v.is_queued_for_deletion() or seen.has(v):
			continue
		seen[v] = true
		# Someone in the pit or the ring is saved standing on its edge.
		var p: Vector3 = v.pen.call("release_point", v) if v.confined() and is_instance_valid(v.pen) else Fleet.ashore_point(v)
		var entry := {
			"id": id.call(v), "name": v.villager_name, "female": v.female, "child": v.is_child, "age": v.age, "lifespan": v.lifespan, "bereaved": v.bereaved.duplicate(),
			"at": p, "yaw": v.rotation.y, "alive": v.is_alive(), "cause": v.cause_of_death, "dead_for": v.dead_for,
			"job": v.job, "arms": v.arms, "recruit": v.recruit, "center": v.work_center, "target": id.call(v.work_target),
			"home": id.call(v.home) if v.has_home() else -1, "sickbed": id.call(v.sickbed),
			"hunger": v.hunger, "rations": v.rations, "fear": v.fear, "despair": v.despair, "hope": v.hope, "broken": v.broken,
			"awe": v.awe, "devotion": v.devotion, "frenzy": v.frenzy_time, "smarting": v.smarting, "zealot": v.zealot, "champion": v.champion, "champion_wounds": v.champion_wounds,
			"prophet": (2 if Prophet.of(v).good else 1) if Prophet.of(v) else 0,
			"health": v.health, "health_time": v.health_time, "undead": v.undead, "undead_time": v.undead_time, "spectral": v.spectral, "spectre_hits": v.spectre_hits,
			"carrying": v.carrying, "carry_amount": v.carry_amount, "fear_before_hand": v.fear_before_hand,
			"since_handled": v._since_handled if is_finite(v._since_handled) else -1.0,
			"airborne": v.state in [Villager.State.AIRBORNE, Villager.State.HELD] or v.is_held,
		}
		if v.state == Villager.State.IMPRISONED and v.pen is Prison:
			var jail := v.pen as Prison
			entry["jailed"] = {"in": id.call(jail), "time": jail.time_held(v), "own": jail.is_own(v)}
		if v.spy_for:
			entry["spy"] = {"for": villages.find(v.spy_for), "suspicion": v.suspicion}
		if not v.trade_time.is_empty():
			entry["mastery"] = v.trade_time.duplicate()
		if v.apprentice_to and is_instance_valid(v.apprentice_to):
			entry["apprentice_to"] = id.call(v.apprentice_to)
		for list_name in ["friends", "enemies"]:
			var ids := []
			for other: Villager in v.get(list_name):
				if is_instance_valid(other) and other.is_alive():
					ids.append(id.call(other))
			if not ids.is_empty():
				entry[list_name] = ids
		if v.title_key != "" or v.throws_survived > 0:
			entry["title"] = {"key": v.title_key, "throws": v.throws_survived}
		if v.is_raiding():
			entry["raid"] = {"point": v._raid_point, "against": villages.find(v._raid_target), "quota": v.raid_quota,
				"limit": v.raid_time_limit, "age": v._raid_age, "kills": v._raid_kills}
		people.append(entry)
	return people


static func _capture_fire(id: Callable) -> Array:
	var out: Array = []
	var fire := FireSystem.current
	if fire == null:
		return out
	for node: Node3D in fire._burning:
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			out.append({"id": id.call(node), "time": float(fire._burning[node].time)})
	return out


static func _capture_plague(id: Callable) -> Dictionary:
	var out := {"miasmas": [], "corpses": []}
	var plague := Pestilence.current
	if plague == null:
		return out
	for m: Dictionary in plague._miasmas:
		out.miasmas.append({"at": m.at, "age": m.age, "radius": m.radius})
	for body: Node in plague._corpses:
		if is_instance_valid(body):
			out.corpses.append({"id": id.call(body), "time": float(plague._corpses[body])})
	return out


static func _capture_weather() -> Dictionary:
	var w := Weather.current
	if w == null:
		return {}
	var clouds: Array = []
	for cloud in w.clouds:
		if is_instance_valid(cloud) and not cloud.is_queued_for_deletion() and not cloud._fading:
			clouds.append({"kind": cloud.kind, "radius": cloud.radius, "water": cloud.water, "drift": cloud.drift,
				"age": cloud.age, "strike": cloud.strike_timer, "at": cloud.global_position})
	return {
		"wind": w.wind, "moisture": w.moisture, "dryness": w.dryness, "overcast": w.overcast,
		"base_wind": w._base_wind, "wind_target": w._wind_target, "wind_timer": w._wind_timer,
		"gust": w._gust, "gust_time": w._gust_time, "heat_time": w._heat_time, "spawn_timer": w._spawn_timer,
		"climate": w._climate, "climate_timer": w._climate_timer, "drought_announced": w._drought_announced,
		"fog": w.fog, "fog_time": w._fog_time, "fog_natural": w._fog_natural, "fog_check": w._fog_check,
		"fog_announced": w._fog_announced, "cold": w.cold, "cold_time": w._cold_time,
		"clouds": clouds,
	}


static func _capture_good_god(god: GoodGod, id: Callable) -> Dictionary:
	var settlers: Array = []
	for v in god.settlers:
		if is_instance_valid(v) and v.is_alive():
			settlers.append(id.call(v))
	var spot := god.settler_spot
	return {
		"daughters": god.daughters, "expand_cooldown": god.expand_cooldown, "settlers": settlers,
		"settler_spot": [spot.x, spot.y, spot.z] if spot != Vector3.INF else [], "settler_age": god._settler_age,
		"heal": god._heal_timer, "rain": god._rain_timer, "mission": god._mission_timer, "train": god._train_timer,
		"raid": god._raid_timer, "raids_sent": god.raids_sent, "threat": god._announced_threat, "plan": god._plan_timer,
		"prophet": god._prophet_timer, "prophet_cooldown": god._prophet_cooldown, "had_prophet": god._had_prophet,
		"archers": god.archer_share, "grievance": god.grievance,
	}


# --- Restore ------------------------------------------------------------

## Rebuilds the saved game [param data] into [param main], whose terrain
## has already taken the saved heights.
static func restore(main: Node, data: Dictionary) -> void:
	Sound.hush(1.0)  # Fires catching again and the like are old news.
	IslandRules.restore(data.get("rules", {}))  # The choices it was started with (roadmap 71).
	var nodes := {}  # id -> Node
	var props: Node3D = main.props
	for t: Dictionary in data.trees:
		var tree := TreeProp.new()
		tree.kind = t.kind
		tree.size = t.size
		tree.growth = t.growth
		tree.transform = t.at
		props.add_child(tree)
		tree.wood = t.wood
		tree.snag_age = t.snag_age
		if not t.rooted:
			tree.rooted = false
			tree.freeze = false
		if t.charred:
			if t.get("withered", false):
				tree.wither()
			else:
				tree.burn_out()
			tree.wood = t.wood
		nodes[int(t.id)] = tree
	for b: Dictionary in data.boulders:
		var boulder := Boulder.new()
		boulder.radius = b.radius
		boulder.variant = b.variant
		boulder.transform = b.at
		props.add_child(boulder)
		boulder._full_stone = b.full
		boulder.stone = b.stone
		boulder._apply_size()
		boulder.sleeping = true
		nodes[int(b.id)] = boulder
	# The villages: the player's is already in the scene; a rival is made.
	var villages: Array[Settlement] = []
	for k: int in data.villages.size():
		var v: Dictionary = data.villages[k]
		var village: Settlement
		if k == 0:
			village = main.settlement
		else:
			village = Settlement.new()
			village.name = "Rival" if k == 1 else "Rival%d" % k
			village.good = v.good
			village.village_name = v.name
			village.terrain = main.terrain
			main.add_child(village)
			if k == 1:
				main.rival = village
		villages.append(village)
		_restore_village(village, v, nodes)
	for g: Dictionary in data.graves:
		var grave := Grave.new()
		grave.buried_name = g.name
		grave.female = g.female
		grave.risable = g.risable
		grave.plot = int(g.get("plot", -1))
		grave.transform = g.at
		var parent: Node = villages[int(g.village)] if int(g.village) >= 0 and int(g.village) < villages.size() else main.props
		parent.add_child(grave)
		grave._age = g.age
	# People, then everything that refers to them.
	var raids: Array = []
	for k: int in data.villages.size():
		for p: Dictionary in data.villages[k].get("people", []):
			var v := _make_person(villages[k], p)
			nodes[int(p.id)] = v
			if p.has("raid"):
				raids.append([v, p.raid])
			if p.has("spy") and int(p.spy["for"]) >= 0 and int(p.spy["for"]) < villages.size():
				v.spy_for = villages[int(p.spy["for"])]
				v.suspicion = float(p.spy.suspicion)
			if p.has("mastery"):
				for trade: Variant in p.mastery:
					v.trade_time[int(trade)] = float(p.mastery[trade])
			if p.has("title"):
				v.title_key = str(p.title.get("key", ""))
				v.throws_survived = int(p.title.get("throws", 0))
	for k: int in data.villages.size():
		for p: Dictionary in data.villages[k].get("people", []):
			_join_person(nodes[int(p.id)], p, nodes)
	# The hanged go back up on their gibbets.
	for v: Dictionary in data.villages:
		for b: Dictionary in v.buildings:
			if b.has("hanged"):
				var gibbet: Gibbet = nodes.get(int(b.id)) as Gibbet
				var body: Villager = nodes.get(int(b.hanged)) as Villager
				if gibbet and body:
					gibbet.rehang(body)
	for village in villages:
		village.assign_homes()
	for r: Array in raids:
		var v: Villager = r[0]
		var raid: Dictionary = r[1]
		var against: Settlement = villages[int(raid.against)] if int(raid.against) >= 0 and int(raid.against) < villages.size() else null
		if v.is_alive() and v.raid(raid.point, against):
			v.raid_quota = raid.quota
			v.raid_time_limit = raid.limit
			v._raid_age = raid.age
			v._raid_kills = raid.kills
	# Older saves kept one good god, Olumbeni's.
	var gods: Array = data.get("good_gods", [])
	if not data.has("good_gods") and data.has("good_god") and villages.size() > 1:
		var g: Dictionary = data.good_god.duplicate()
		g["village"] = 1
		gods = [g]
	for g: Dictionary in gods:
		var k := int(g.get("village", -1))
		if k < 1 or k >= villages.size():
			continue
		var god := GoodGod.new()
		god.name = "GoodGod" if main.good_gods.is_empty() else "GoodGod%d" % (main.good_gods.size() + 1)
		god.settlement = villages[k]
		main.add_child(god)
		main.good_gods.append(god)
		if main.good_god == null:
			main.good_god = god
		god._heal_timer = g.heal
		god._rain_timer = g.rain
		god._mission_timer = g.mission
		god._train_timer = g.train
		god._raid_timer = g.raid
		god.raids_sent = g.raids_sent
		god._announced_threat = g.threat
		god._plan_timer = g.get("plan", Balance.GOOD_PLAN_INTERVAL)
		god._prophet_timer = g.get("prophet", Balance.GOOD_PROPHET_CHECK)
		god._prophet_cooldown = g.get("prophet_cooldown", 0.0)
		god._had_prophet = g.get("had_prophet", false)
		god.archer_share = g.get("archers", 0.0)
		god.grievance = g.get("grievance", 0.0)
		god.daughters = int(g.get("daughters", 0))
		god.expand_cooldown = float(g.get("expand_cooldown", Balance.GOOD_EXPAND_COOLDOWN))
		var spot: Array = g.get("settler_spot", [])
		if spot.size() == 3:
			god.settler_spot = Vector3(spot[0], spot[1], spot[2])
			god._settler_age = float(g.get("settler_age", 0.0))
			for sid in g.get("settlers", []):
				var v := nodes.get(int(sid)) as Villager
				if v and v.is_alive():
					v.settler = true
					god.settlers.append(v)
					v.order_move(GoodGod._settler_place(god.settler_spot, god.settlers.size() - 1))
			if god.settlers.is_empty():
				god.settler_spot = Vector3.INF
	_restore_fire(data.get("fire", []), nodes)
	_restore_curses(data.get("curses", []), nodes)
	_restore_plague(data.get("plague", {}), nodes)
	for entry: Dictionary in data.get("abominations", []):
		Abomination.restore(entry, villages, main, main.terrain)
	_restore_weather.call_deferred(data.get("weather", {}))
	var cam: GodCamera = main.god_camera
	var c: Dictionary = data.camera
	cam.home_focus = c.home
	cam.snap(c.focus, c.yaw, c.pitch, c.distance)


## Settings a [GameState] and [Woodland] made fresh by the main scene pick
## up from the save.
static func restore_late(data: Dictionary) -> void:
	var game := GameState.current
	if game and data.has("game"):
		var g: Dictionary = data.game
		game.outcome = g.outcome
		game.won_by = str(g.get("won_by", ""))
		game.elapsed = g.elapsed
		game.deaths = g.deaths
		game.enemies_slain = g.slain
		game.set_speed(g.speed)
	if Corruption.current and data.has("corruption"):
		Corruption.current.souls = data.corruption.souls
		Corruption.current._timer = data.corruption.timer
	if LandShaper.current and data.has("land_shapings"):
		LandShaper.current.restore(data.land_shapings)
	if DayNight.current and data.has("day_night"):
		DayNight.current.restore(data.day_night)
	if Seasons.current and data.has("seasons"):
		Seasons.current.restore(data.seasons)
	if Ledger.current and data.has("ledger"):
		Ledger.current.restore(data.ledger)
	if IslandEvents.current and data.has("island_events"):
		IslandEvents.current.restore(data.island_events)
	if Chronicle.current and data.has("chronicle"):
		Chronicle.current.restore(data.chronicle)
	if LandShaper.current:
		for entry: Dictionary in data.get("fissures", []):
			LandShaper.current.get_parent().add_child(Fissure.restore(entry, LandShaper.current.terrain))
		for entry: Dictionary in data.get("raised_islands", []):
			LandShaper.current.get_parent().add_child(RaisedIsland.restore(entry, LandShaper.current.terrain))
		for entry: Dictionary in data.get("drownings", []):
			LandShaper.current.get_parent().add_child(Drowning.restore(entry, LandShaper.current.terrain))
	if Herds.current and data.has("animals"):
		Herds.current.restore(data.animals)
	if Wildlife.current:
		if data.has("wildlife"):
			Wildlife.current.restore(data.wildlife)
		else:
			Wildlife.current.populate()  # A game saved before the island had wildlife.
	if Succession.current:
		if data.has("succession"):
			Succession.current.restore(data.succession)
		else:
			# Older saves: every good god there was has landed.
			var landed := 0
			for v: Dictionary in data.get("villages", []):
				if v.get("good", false):
					landed += 1
			Succession.current.arrivals = landed
	var woodland := Woodland.current
	if woodland and data.has("woodland"):
		woodland.max_trees = data.woodland.max
		woodland._seed_timer = data.woodland.seed
		woodland._grow_timer = data.woodland.grow
		woodland._rain_seed_timer = data.woodland.get("rain", Balance.RAIN_SEED_TICK)


static func _restore_village(village: Settlement, v: Dictionary, nodes: Dictionary) -> void:
	village.stock = v.stock.duplicate()
	village.belief = v.belief
	village.souls = int(v.get("souls", 0))
	village.soul_names.assign(v.get("soul_names", []))
	village.feast_time = float(v.get("feast_time", 0.0))
	village.blood_night = bool(v.get("blood_night", false))
	village.devotion = v.devotion
	village.awe = v.awe
	village.is_converted = v.converted
	village._housing_timer = v.housing_timer
	for b: Dictionary in v.buildings:
		var building := _make_building(village, b)
		if building:
			nodes[int(b.id)] = building
	for s: Dictionary in v.sites:
		var site := ConstructionSite.new()
		site.kind = s.kind
		site.quarter = s.quarter
		site.settlement = village
		site.terrain = village.terrain
		village.add_child(site)
		site.global_position = s.at
		village._register(site, s.rect, false)
		for resource: String in s.delivered:
			site.delivered[resource] = s.delivered[resource]
		site.work_done = s.work
		site._update_visual()
		nodes[int(s.id)] = site
	for kind: String in village.stock:
		village.stock_changed.emit(kind, village.stock[kind])


static func _make_building(village: Settlement, b: Dictionary) -> Node3D:
	var building: Node3D
	match String(b.type):
		"store":
			building = Storehouse.new()
			(building as Storehouse).settlement = village
		"field":
			var field := Field.new()
			field.size = b.size
			field.terrain = village.terrain
			field.fallow_time = b.fallow
			field.moisture = b.moisture
			building = field
		"house":
			building = House.new()
		"nursery":
			building = Nursery.new()
		"tenement":
			building = Tenement.new()
			(building as Tenement).restore(int(b.get("storeys", 1)), bool(b.get("raising", false)), float(b.get("raise_progress", 0.0)))
		"graveyard":
			building = Graveyard.new()
			(building as Graveyard).whitewashed = bool(b.get("whitewashed", false))
			(building as Graveyard).bones = int(b.get("bones", 0))
		"hunting_lodge":
			building = HuntingLodge.new()
			(building as HuntingLodge).hung = int(b.get("hung", 0))
		"pest_house":
			building = PestHouse.new()
			(building as PestHouse).whitewashed = b.whitewashed
		"altar":
			building = Altar.new()
		"temple":
			building = Temple.new()
			(building as Temple).good = b.good
		"barracks":
			building = Barracks.new()
		"well":
			building = Well.new()
		"idol":
			building = Idol.new()
		"camp":
			building = LumberCamp.new()
		"quarry":
			building = Quarry.new()
		"pen":
			building = GoatPen.new()
		"range":
			building = ArcheryRange.new()
		"brazier":
			building = Brazier.new()
		"granary":
			building = Granary.new()
		"morgue":
			building = Morgue.new()
		"watchtower":
			building = Watchtower.new()
		"gibbet":
			building = Gibbet.new()
		"fishing_hut":
			building = FishingHut.new()
			(building as FishingHut).dried = int(b.get("dried", 0))
		"shipyard":
			building = Shipyard.new()
		"landing":
			building = LandingCamp.new()
		"pit":
			building = TorturePit.new()
		"arena":
			building = Arena.new()
		"prison":
			building = Prison.new()
		"monument":
			building = Monument.new()
		_:
			return null
	building.transform = village.global_transform.affine_inverse() * (b.at as Transform3D)
	village.add_child(building)
	var solid := not (building is Field or building is PestHouse or building is Quarry or building is GoatPen or building is LandingCamp or building is Arena or building is Prison)
	village._register(building, b.rect, solid)
	if building is House:
		(building as House).birth_timer = b.birth_timer
	if building is Storehouse:
		(building as Storehouse)._scorched = b.scorched
	if building is Altar:
		(building as Altar).glut = b.glut
		(building as Altar).charge = float(b.get("charge", 0.0))
	if building is Shipyard:
		(building as Shipyard).apply(b)
	if building is Monument:
		(building as Monument).restore(int(b.get("stage", 0)), float(b.get("progress", 0.0)), int(b.get("immured", 0)), int(b.get("fallen", 0)))
	if building is Morgue:
		(building as Morgue).humans = int(b.get("humans", 0))
		(building as Morgue).beasts = int(b.get("beasts", 0))
		(building as Morgue).progress = float(b.get("progress", 0.0))
	if b.has("structure") and Structure.of(building):
		Structure.of(building).restore(b.structure)
	return building


static func _make_person(village: Settlement, p: Dictionary) -> Villager:
	var v := village.spawn_villager(p.at, Jobs.Job.NONE, p.name, p.child, 1 if p.female else 0)
	v.rotation.y = p.yaw
	v.age = p.age
	if p.has("lifespan"):
		v.lifespan = p.lifespan
		v.bereaved.assign(p.bereaved)
	v.refresh_look()
	v.hunger = p.hunger
	v.rations = p.rations
	v.fear = p.fear
	v.despair = p.despair
	v.hope = p.get("hope", 0.0)
	v.awe = float(p.get("awe", 0.0))
	v.devotion = float(p.get("devotion", 0.0))
	v.zealot = bool(p.get("zealot", false))
	v.smarting = float(p.get("smarting", 0.0))
	v.fear_before_hand = p.fear_before_hand
	v._since_handled = INF if float(p.since_handled) < 0.0 else float(p.since_handled)
	if p.get("spectral", false):
		v.become_spectre(p.undead_time)
		v.spectre_hits = int(p.get("spectre_hits", Balance.SPECTRE_HITS))
	elif p.undead:
		v._become_undead(p.undead_time)
		v._model.set_undead()
	v.health = p.health
	v.health_time = p.health_time
	if v.health == Villager.Health.SICK:
		v._model.set_sick(true)
	if p.carrying != "":
		v.carrying = p.carrying
		v.carry_amount = p.carry_amount
		v._model.set_carry(p.carrying)
	if not p.alive:
		_lay_out_corpse(v, p.cause, p.dead_for)
	return v


## Makes [param v] the body they were when the game was saved, without the
## fuss of dying again.
static func _lay_out_corpse(v: Villager, cause: String, dead_for: float) -> void:
	v.state = Villager.State.DEAD
	v.cause_of_death = cause
	v.dead_for = dead_for
	v.remove_from_group("villagers")
	v.remove_from_group("flammable")
	v.add_to_group("corpses")
	v.settlement.villagers.erase(v)
	v._model.set_dead()
	if cause in ["burned", "lightning"]:
		v._model.set_charred()
	v.rotation.x = PI * 0.5
	v.global_position += Vector3.UP * 0.4
	v.freeze = false
	v.collision_mask = Grabbable.RESTING_MASK
	v._corpse_id += 1
	var lifetime := 8.0 if cause == "decayed" or v.undead else Balance.CORPSE_LIFETIME
	v.get_tree().create_timer(maxf(lifetime - dead_for, 1.0), false).timeout.connect(v._on_corpse_expired.bind(v._corpse_id))


static func _join_person(v: Villager, p: Dictionary, nodes: Dictionary) -> void:
	if not v.is_alive():
		return
	var home: House = nodes.get(int(p.home)) as House
	if home and not v.undead:
		v.home = home
		if not home.residents.has(v):
			home.residents.append(v)
	var teacher := nodes.get(int(p.get("apprentice_to", -1))) as Villager
	if teacher and v.is_child:
		v.apprentice_to = teacher
		teacher.pupil = v
	for other_id in p.get("friends", []):
		var friend := nodes.get(int(other_id)) as Villager
		if friend and not v.friends.has(friend):
			v.friends.append(friend)
	for other_id in p.get("enemies", []):
		var enemy := nodes.get(int(other_id)) as Villager
		if enemy and not v.enemies.has(enemy):
			v.enemies.append(enemy)
	var bed: PestHouse = nodes.get(int(p.sickbed)) as PestHouse
	if bed and v.health == Villager.Health.SICK and bed.admit(v) >= 0:
		v.sickbed = bed
	var target: Node3D = nodes.get(int(p.target)) as Node3D
	var job: Jobs.Job = p.job
	if job != Jobs.Job.NONE:
		v.arms = int(p.get("arms", Jobs.Arms.SPEAR)) as Jobs.Arms
		v.set_job(job, p.center, target)
		v.arm_with(int(p.get("arms", Jobs.Arms.SPEAR)) as Jobs.Arms)
		v.set_recruit(bool(p.get("recruit", false)))
	else:
		v.work_center = p.center
	if p.broken:
		v.set_broken(true)
	if bool(p.get("champion", false)):
		v.make_champion(false)
		v.champion_wounds = int(p.get("champion_wounds", 0))
	if int(p.get("prophet", 0)) > 0:
		Prophet.anoint(v, int(p.prophet) == 2, true)
	if float(p.get("frenzy", 0.0)) > 0.0:
		v.frenzy(float(p.frenzy))  # Bloodlust still on them.
	if p.has("jailed"):
		var jail: Prison = nodes.get(int(p.jailed.in)) as Prison
		if jail:
			jail.restore(v, float(p.jailed.time), bool(p.jailed.own))
			return
	if p.airborne:
		# Put down where they were, on the ground beneath.
		var at := v.global_position
		v.global_position = Vector3(at.x, v.terrain.height_at(at.x, at.z), at.z)
	v._next_task()


## Curses in force, and what they lie on.
static func _capture_curses(tree: SceneTree, id: Callable) -> Array:
	var out: Array = []
	for node in tree.get_nodes_in_group("curses"):
		var curse := node as Curse
		if curse and not curse.is_queued_for_deletion() and curse.get_parent():
			out.append({"kind": int(curse.kind), "time": curse.time_left, "on": id.call(curse.get_parent())})
	return out


static func _restore_curses(entries: Array, nodes: Dictionary) -> void:
	for e: Dictionary in entries:
		var target: Node3D = nodes.get(int(e.on)) as Node3D
		if target:
			Curse.lay(int(e.kind), target, float(e.time))


static func _restore_fire(entries: Array, nodes: Dictionary) -> void:
	var fire := FireSystem.current
	if fire == null:
		return
	for e: Dictionary in entries:
		var node: Node3D = nodes.get(int(e.id)) as Node3D
		if node and fire.ignite(node):
			fire._burning[node].time = e.time


static func _restore_plague(p: Dictionary, nodes: Dictionary) -> void:
	var plague := Pestilence.current
	if plague == null:
		return
	for m: Dictionary in p.get("miasmas", []):
		plague.release_miasma(m.at, m.radius)
		plague._miasmas[-1].age = m.age
	for c: Dictionary in p.get("corpses", []):
		var body: Villager = nodes.get(int(c.id)) as Villager
		if body:
			plague._corpses[body] = c.time


static func _restore_weather(w: Dictionary) -> void:
	var weather := Weather.current
	if weather == null or w.is_empty():
		return
	for cloud in weather.clouds:
		if is_instance_valid(cloud):
			cloud.queue_free()
	weather.clouds.clear()
	weather.wind = w.wind
	weather.moisture = w.moisture
	weather.dryness = w.dryness
	weather.overcast = w.overcast
	weather._base_wind = w.base_wind
	weather._wind_target = w.wind_target
	weather._wind_timer = w.wind_timer
	weather._gust = w.gust
	weather._gust_time = w.gust_time
	weather._heat_time = w.heat_time
	weather._spawn_timer = w.spawn_timer
	weather._climate = w.climate
	weather._climate_timer = w.climate_timer
	weather._drought_announced = w.drought_announced
	weather.fog = w.get("fog", 0.0)
	weather._fog_time = w.get("fog_time", 0.0)
	weather._fog_natural = w.get("fog_natural", true)
	weather._fog_check = w.get("fog_check", Balance.FOG_CHECK_TIME)
	weather._fog_announced = w.get("fog_announced", false)
	weather.cold = w.get("cold", 0.0)
	weather._cold_time = w.get("cold_time", 0.0)
	for c: Dictionary in w.clouds:
		var cloud := weather.spawn_cloud(c.kind, c.at, c.radius)
		cloud.water = c.water
		cloud.drift = c.drift
		cloud.age = c.age
		cloud.strike_timer = c.strike
