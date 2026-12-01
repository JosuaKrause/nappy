extends "res://tests/resistance_rig.gd"
## Day 8's red arrow ends on the door its building draws: `CityFronts.way_in_behind()` and the
## entrance door the front draws stand in one column, on every front day 3's fire can catch on.
##
## **A real city, for a stated reason**: the guarantee spans two objects that each derive the door
## from the generator's roll, the building's way in (`Building.way_in_local_x()`, read through
## `CityFronts`) and its drawing (read off the pictures it is drawn with, `FrontReads`), and the
## fronts, the covered columns and the fire escapes the door keeps clear of come from the generator,
## so no stand-in holds both. One city per seed and no day is run: the way in is asked of every
## front directly.

## What a building's front shows, read off the pictures it was drawn with.
const FrontReads := preload("res://tests/front_reads.gd")
const UI := preload("res://tests/ui_screens.gd")

## The cities checked: one per seed, the span the burnt-shell task's door was once suspected on.
const FIRST_SEED := 4242
const LAST_SEED := 4281

func run(t: TestRunner) -> void:
	var size := float(Tuning.TILE_SIZE)
	var checked := 0
	var drawn_doors := 0
	var off: Array[String] = []
	for seed_value in range(FIRST_SEED, LAST_SEED + 1):
		_build_city_in_a_new_run(t, seed_value)
		var fronts := EventScheduler.row_ground(_city.map()).tiles_for(
				Shipped.rows().by_id("burning_building"))
		var behind := {}
		for tile in fronts:
			for building in _city.buildings():
				if building.lot_rect().has_point(tile + Vector2i.UP):
					behind[tile] = building
		for building: Building in behind.values():
			FrontReads.watch(building, _library)
		await UI.frames(t, 2)
		for tile in fronts:
			var building: Building = behind.get(tile)
			if building == null:
				continue
			checked += 1
			var door_col: int = FrontReads.look(building).door_col()
			if door_col < 0:
				continue
			drawn_doors += 1
			var lot := _city.map().tile_rect_to_world(building.lot_rect())
			var way := _city.fronts().way_in_behind(_city.map().tile_to_world(tile))
			if absf(way.x - (lot.position.x + (door_col + 0.5) * size)) > 0.01 and off.size() < 5:
				off.append("seed %d %s: door column %d, way in at x %.0f"
						% [seed_value, building.lot_rect(), door_col, way.x])
	t.check(drawn_doors > checked / 2,
			"most fronts a fire catches on draw an entrance door (%d of %d)" % [drawn_doors, checked])
	t.check(off.is_empty(), "every way in is on its building's drawn door, over seeds %d to %d; first off: %s"
			% [FIRST_SEED, LAST_SEED, off])
	_free_city()
