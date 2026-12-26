extends RefCounted
## The street's flat decals (`CityDecals`) as a day starts: what the day-start refresh lays, and
## where.
##
## The decals are handed the shared atlas library and a recording drawer the way the city hands
## them its own, and stream their chunks as the residency asks (`update_view()`). Their litter is
## written through `set_placed()`, the call a day makes, so nothing here is a state the game
## cannot reach.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

## A square of ground round `centre`, a view the residency would ask the decals to lay.
const VIEW_HALF := 200.0

func run(t: TestRunner) -> void:
	_test_a_day_start_lays_no_chunk_at_the_previous_days_view(t)

func _litter_at(at: Vector2) -> Litter.Placed:
	var placed := Litter.Placed.new()
	placed.position = at
	placed.texture_index = 0
	return placed

func _view_round(centre: Vector2) -> Rect2:
	return Rect2(centre - Vector2(VIEW_HALF, VIEW_HALF), Vector2(VIEW_HALF, VIEW_HALF) * 2.0)

## The day's start sets its litter and refreshes the tree pits (`City.start_day()`, then the day
## director again), and the residency lays what is in view as the first frame's update
## (`SceneryResidency.update(view, true)`). The refresh in between lays nothing at the view the
## decals were left at, which the first frame would free again, and the first frame's update lays
## the chunk at the new view.
func _test_a_day_start_lays_no_chunk_at_the_previous_days_view(t: TestRunner) -> void:
	var library := AtlasLibrary.new()
	library.acquire(CityDecals.DECORATION_ATLAS)
	library.acquire(TrashKit.ATLAS_GROUP)
	var decals := CityDecals.new()
	decals.use_grid(TileGrid.even())
	decals.use_atlas(library)
	decals.draw_through(RecordingSceneryDrawer.new())
	decals.stream_in_chunks()
	var yesterday := Vector2(100.0, 100.0)
	var today := Vector2(6000.0, 6000.0)
	decals.set_placed([_litter_at(yesterday), _litter_at(today)] as Array[Litter.Placed])
	decals.update_view(_view_round(yesterday), _view_round(yesterday))
	t.check(decals.get_child_count() == 1, "yesterday's chunk is laid at yesterday's view")
	# The next day: its litter set, its pits refreshed twice, as a day start does.
	decals.set_placed([_litter_at(yesterday), _litter_at(today)] as Array[Litter.Placed])
	decals.refresh_street_tree_pits()
	decals.refresh_street_tree_pits()
	t.check(decals.get_child_count() == 0,
			"a day start's refreshes lay no chunk at the view the decals were left at")
	decals.update_view(_view_round(today), _view_round(today))
	t.check(decals.get_child_count() == 1,
			"the first frame's update lays the chunk at the new view")
	decals.free()
	library.release(CityDecals.DECORATION_ATLAS)
	library.release(TrashKit.ATLAS_GROUP)
