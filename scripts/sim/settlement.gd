class_name Settlement
extends Node3D
## One village: its storehouse, its stock of goods and its people.

signal stock_changed(kind: String, total: int)
signal villager_died(villager: Villager, cause: String)

@export var terrain: Terrain

var storehouse: Storehouse
var stock := {"wood": 0, "stone": 0, "food": 0}
var villagers: Array[Villager] = []


func add_resource(kind: String, amount: int) -> void:
	if amount <= 0:
		return
	stock[kind] = stock.get(kind, 0) + amount
	stock_changed.emit(kind, stock[kind])


func build_storehouse(at: Vector3) -> Storehouse:
	storehouse = Storehouse.new()
	storehouse.settlement = self
	add_child(storehouse)
	storehouse.global_position = at
	return storehouse


func build_field(at: Vector3, size := Vector2(14.0, 10.0)) -> Field:
	var field := Field.new()
	field.size = size
	field.terrain = terrain
	add_child(field)
	field.global_position = at
	return field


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
