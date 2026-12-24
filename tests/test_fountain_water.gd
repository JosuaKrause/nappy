extends RefCounted
## **The water of a fountain in a park** (`FountainWater`): its pictures go round one after the other, it is drawn only as the picture
## changes, and far from the view it stands still and draws nothing. It is handed a drawer that records what it is told to lay.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")
const UI := preload("res://tests/ui_screens.gd")

func run(t: TestRunner) -> void:
	var library := ShadowChildren.library()
	library.acquire(ParkThing.PARK_ATLAS)
	var drawer := RecordingSceneryDrawer.new()
	var water := FountainWater.new(library, drawer, &"fountain")
	t.add_child(water)
	await _test_its_pictures_go_round(t, water, library, drawer)
	await _test_far_from_the_view_it_stands_still(t, water, drawer)
	water.free()
	library.release(ParkThing.PARK_ATLAS)

func _test_its_pictures_go_round(t: TestRunner, water: FountainWater, library: AtlasLibrary, drawer: RecordingSceneryDrawer) -> void:
	var seen: Array[int] = []
	var frames := 0
	var ever := {}
	while (ever.size() < ParkThings.WATER_FRAMES or seen.size() <= ParkThings.WATER_FRAMES) and frames < 4000:
		await UI.frames(t, 1)
		frames += 1
		var shown := drawer.shown_on(water)
		if shown.is_empty():
			continue
		for number in ParkThings.WATER_FRAMES:
			if shown[0].texture == library.region(ParkThings.water(&"fountain", number)) and (seen.is_empty() or seen[-1] != number):
				seen.append(number)
				ever[number] = true
	t.check(frames < 4000, "every picture shows, and they begin again after the last (%s)" % [seen])
	t.check(drawer.draws.size() <= seen.size() + 1 and drawer.draws.size() < frames,
			"it is drawn only as its picture changes (%d times in %d frames)" % [drawer.draws.size(), frames])

func _test_far_from_the_view_it_stands_still(t: TestRunner, water: FountainWater, drawer: RecordingSceneryDrawer) -> void:
	water.run_near(false)
	var draws := drawer.draws.size()
	await UI.frames(t, 40)
	t.check(drawer.draws.size() == draws and not water.is_processing(), "far from the view nothing of it runs")
	water.run_near(true)
	await UI.frames(t, 2)
	t.check(drawer.draws.size() > draws, "and near it again it is drawn")
