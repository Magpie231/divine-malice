class_name Settlement
extends Node3D
## One village: its storehouse, its stock of goods, its buildings, the
## construction sites the player has placed, and its people.

signal stock_changed(kind: String, total: int)
signal villager_died(villager: Villager, cause: String)
signal building_finished(building: Node3D)

## Gap kept between footprints (metres), so there is room to walk.
const BUILDING_GAP := 1.5

@export var terrain: Terrain

var storehouse: Storehouse
var stock := {"wood": 0, "stone": 0, "food": 0}
var villagers: Array[Villager] = []
var buildings: Array[Node3D] = []
var sites: Array[ConstructionSite] = []

var _footprints := {}  # building or site -> Rect2
var _last_shortage := {}  # resource -> msec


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


## Builders call this when the store has run dry. Says so, but not too often.
func report_shortage(kind: String) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_shortage.get(kind, -1000000) < Balance.SHORTAGE_MESSAGE_INTERVAL * 1000.0:
		return
	_last_shortage[kind] = now
	Events.say(Quips.shortage(kind))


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


# --- Construction -------------------------------------------------------

## Why a [param kind] can't go at [param at] turned by [param quarter]
## quarter-turns, or "" if it can.
func can_place(kind: BuildingDefs.Kind, at: Vector3, quarter := 0) -> String:
	if terrain == null:
		return "There is no land here."
	var rect := BuildingDefs.footprint_rect(at, BuildingDefs.size(kind), quarter)
	if storehouse and _flat_distance(at, storehouse.global_position) > Balance.BUILD_RADIUS:
		return "Too far from the village."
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
	var ground := _average_height(rect)
	if BuildingDefs.blocks(kind):
		var reach := rect.size.length() * 0.5
		terrain.flatten(Vector3(at.x, 0.0, at.z), reach, ground, 4.0)
		_reseat(Vector3(at.x, 0.0, at.z), reach + 4.0)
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
	var drafted := _draft_builders(site)
	Events.say(Quips.site_placed(site.display_name(), drafted))
	return site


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
		if villager.job == Jobs.Job.NONE and villager.is_alive() and not villager.is_held:
			villager.set_job(Jobs.Job.BUILDER, site.global_position, site)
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
	if solid and terrain:
		# Every cell the walls overlap is blocked, so shrink the rectangle a
		# little: a wall that only grazes a cell shouldn't close it.
		terrain.nav().block_rect(building.get_instance_id(), rect.grow(-0.4))
	building.tree_exiting.connect(_on_building_gone.bind(building))


func _on_building_gone(building: Node3D) -> void:
	_footprints.erase(building)
	buildings.erase(building)
	if terrain:
		terrain.nav().unblock(building.get_instance_id())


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


func spawn_villager(at: Vector3, job: Jobs.Job, villager_name: String) -> Villager:
	var villager := Villager.new()
	villager.villager_name = villager_name
	villager.settlement = self
	villager.terrain = terrain
	villager.job = job
	villager.work_center = at
	add_child(villager)
	villager.global_position = Vector3(at.x, terrain.height_at(at.x, at.z) if terrain else at.y, at.z)
	villagers.append(villager)
	villager.died.connect(_on_villager_died)
	villager.tree_exiting.connect(_on_villager_gone.bind(villager))
	return villager


func living_count() -> int:
	return villagers.size()


func _on_villager_died(villager: Villager, cause: String) -> void:
	villagers.erase(villager)
	villager_died.emit(villager, cause)
	Events.say(Quips.death(villager.villager_name, cause))


func _on_villager_gone(villager: Villager) -> void:
	villagers.erase(villager)
