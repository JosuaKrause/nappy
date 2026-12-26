extends RefCounted
## What a live roadblock costs on a drawn frame while it stands cold (polite-owl): 200 roadblocks,
## the frames a look needs to be built, then rounds of one drawn frame (`EventInstance._process()`)
## each, once with the screen's box over all of them and once with it over none. Prints a
## `POSTED_GUARD_COST` line of the microseconds a roadblock a frame took, the best of five passes.
## Written to run on any revision of the roadblock's look with the same seams, so the same file
## measures a base and a branch; the figure is a time and depends on the machine, so it is read
## beside the load it ran under.
##
##     tools/test.sh probes/polite_owl_posted_guard_cost.gd

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

const ROADBLOCKS := 200
const ROUNDS := 50

## A screen whose box is handed: the whole world, or nothing.
class FixedView extends DrawnView:
	var _shown := Rect2()

	## Handed the box it shows.
	func _init(shown: Rect2) -> void:
		_shown = shown

	## Overrides DrawnView.has_screen.
	func has_screen() -> bool:
		return true

	## Overrides DrawnView.box.
	func box() -> Rect2:
		return _shown

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	var row := Shipped.rows().by_id("roadblock")
	var result := {"roadblocks": ROADBLOCKS, "rounds": ROUNDS}
	for view_name: String in ["in_view", "off_screen"]:
		var view := FixedView.new(Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6) if view_name == "in_view"
				else Rect2())
		var instances: Array[EventInstance] = []
		for index in ROADBLOCKS:
			var instance := EventInstance.new()
			var surroundings := EventSurroundings.new().reading(Shipped.rows()) \
					.on(WorldMap.open_ground()).drawn_from(atlas).shown_by(view) \
					.drawing_through(RecordingEventDrawer.new(atlas))
			instance.setup(row, Vector2(300.0 + 300.0 * index, 300.0), PackedVector2Array(),
					Vector2.RIGHT, surroundings)
			t.add_child(instance)
			instances.append(instance)
		for frame in 3:
			await t.get_tree().process_frame
		var best := INF
		for pass_ in 5:
			var began := Time.get_ticks_usec()
			for round in ROUNDS:
				for instance in instances:
					instance._process(0.016)
			best = minf(best, float(Time.get_ticks_usec() - began) / float(ROUNDS * ROADBLOCKS))
		result["usec_per_roadblock_per_frame_" + view_name] = snappedf(best, 0.01)
		for instance in instances:
			instance.free()
	print("POSTED_GUARD_COST ", JSON.stringify(result))
	atlas.release(&"events")
