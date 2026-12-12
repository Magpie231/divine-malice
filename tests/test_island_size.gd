extends TestCase
## Roadmap 76: the island grows with the gods. The home island's radius,
## the map round it, the islets and the wild things all scale with how many
## good gods come.


func _sized(gods: int) -> Terrain:
	IslandRules.good_gods = gods
	var terrain := Terrain.new()
	terrain.cells = 384
	terrain.cell_size = 2.0
	terrain.map_seed = 5
	terrain._size_for_gods()
	IslandRules.reset()
	return terrain


func test_the_island_grows_with_each_good_god() -> void:
	check_near(Terrain.radius_for(1), Terrain.HOME_RADIUS, 0.01, "one god: the island as it was")
	check_near(Terrain.radius_for(2), Terrain.HOME_RADIUS * 1.15, 0.01, "two gods: 15% wider")
	check_near(Terrain.radius_for(3), Terrain.HOME_RADIUS * 1.3, 0.01, "three gods: 30% wider")
	var one := _sized(1)
	check(one.cells == 384 and is_equal_approx(one.home_radius, Terrain.HOME_RADIUS), "one god keeps the old map")
	check_near(one.area_scale(), 1.0, 0.001, "and the old number of wild things")
	var three := _sized(3)
	check(three.cells > 384 and three.cells <= 424, "three gods: the map grows to fit (%d cells)" % three.cells)
	check_near(three.area_scale(), 1.69, 0.01, "with two thirds more land to fill")
	check(three.map_scale() > 1.0, "and more woods scattered over the bigger map")
	one.free()
	three.free()


func test_more_gods_more_islets_all_clear_of_the_coast() -> void:
	var one := _sized(1)
	var three := _sized(3)
	var few := one.islet_layout()
	var many := three.islet_layout()
	check(many.size() == few.size() + 2, "an islet more for each god after the first (%d, %d)" % [few.size(), many.size()])
	var extent := three.cells * three.cell_size * 0.5
	for islet: Vector3 in many:
		var d := Vector2(islet.x, islet.y).length()
		check(d - islet.z > three.home_radius * 1.1, "each well offshore of the bigger island")
		check(d + islet.z < extent, "and inside the map")
	one.free()
	three.free()


func test_a_saved_island_keeps_its_size() -> void:
	var terrain := Terrain.new()
	terrain.cells = 16
	terrain.cell_size = 2.0
	var heights := PackedFloat32Array()
	heights.resize(17 * 17)
	heights.fill(3.0)
	Terrain.pending_load = {"seed": 9, "cells": 16, "heights": heights, "wear": PackedFloat32Array(), "home_radius": 266.5}
	add(terrain)
	check_near(terrain.home_radius, 266.5, 0.01, "the radius comes back with the save")
	var old := Terrain.new()
	old.cells = 16
	Terrain.pending_load = {"seed": 9, "cells": 16, "heights": heights, "wear": PackedFloat32Array()}
	add(old)
	check_near(old.home_radius, Terrain.HOME_RADIUS, 0.01, "an older save is the one-god island")
