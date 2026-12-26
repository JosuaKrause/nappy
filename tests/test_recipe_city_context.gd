extends RefCounted
## The scene recipe file's form of a city map (`RecipeCityContext`): that an authored scene's saved
## context restores to a map and saves again as the same context, and that what it saves passes
## its own `validate()`.
##
## **Builds the real `CityMap` the task-07 scene's context restores to, because `restore()` answers
## one through the static `CityMap.restored()`, which has no seam for a fake, and the round trip
## `capture(restore(saved))` runs through that map.** The boxing, the run-length tiles and the block
## rows are written from what the real map captures. The map's own capture and restore are
## `tests/test_city_map.gd`'s.

## The authored scene whose saved context is restored and saved again.
const SCENE := "res://scene-recipes/task-07-package.json"

func run(t: TestRunner) -> void:
	_test_a_saved_context_restores_and_saves_the_same(t)
	_test_a_context_carries_no_fact_nothing_reads(t)
	_test_a_courts_second_archway_is_saved_and_checked(t)

## An authored scene's saved context restored, saved again and restored once more saves the same
## context.
func _test_a_saved_context_restores_and_saves_the_same(t: TestRunner) -> void:
	var data: Dictionary = SceneRecipe.load_file(SCENE, Lattices.game()).data
	var map := RecipeCityContext.restore(data["context"], Lattices.game())
	var saved := RecipeCityContext.capture(map)
	t.check(RecipeCityContext.validate(saved, Lattices.game()).is_empty(), "the saved context passes validation")
	t.check(RecipeCityContext.capture(RecipeCityContext.restore(saved, Lattices.game())) == saved,
			"the saved context restores and saves the same")

## A saved context carries only what a map is restored from: a file still holding the power
## station's industrial-block count or the map's own set of dead ends is refused as an unknown field,
## so a stale file fails before it is read.
func _test_a_context_carries_no_fact_nothing_reads(t: TestRunner) -> void:
	var data: Dictionary = SceneRecipe.load_file(SCENE, Lattices.game()).data
	for field: String in ["power_station_industrial_blocks", "dead_ends"]:
		var context: Dictionary = (data["context"] as Dictionary).duplicate(true)
		context[field] = 0 if field == "power_station_industrial_blocks" else []
		t.check(RecipeCityContext.validate(context, Lattices.game()).has("context.%s: unknown field" % field),
				"a saved context holding %s is refused as an unknown field" % field)

## A court's archways after its first are saved in its block's layout as `more_passages`, only where it has
## them: a city of two archways saves, validates, restores and saves the same, with both archways on each
## court it had, and a list that is not rectangles is refused.
func _test_a_courts_second_archway_is_saved_and_checked(t: TestRunner) -> void:
	var city := CityGenerator.generate(4242, Lattices.housed(Lattices.game(), Lattices.game().sizes().house_rows(), 2))
	var saved := RecipeCityContext.capture(city)
	t.check(RecipeCityContext.validate(saved, Lattices.game()).is_empty(),
			"the context of a city of two archways passes validation")
	var restored := RecipeCityContext.restore(saved, Lattices.game())
	t.check(RecipeCityContext.capture(restored) == saved,
			"the context of a city of two archways restores and saves the same")
	var courts_with_two := 0
	for block: Vector2i in city.blocks_with_layouts():
		var layout: BlockLayout = city.layout_of(block)
		courts_with_two += int(layout.passage_rects().size() == 2)
		t.check((restored.layout_of(block) as BlockLayout).passage_rects() == layout.passage_rects(),
				"block %s is restored with the archways it was saved with" % [block])
	t.check(courts_with_two > 0, "the city had a court with two archways to save (%d)" % courts_with_two)
	var blocks: Array = (saved["blocks"] as Array)
	for entry: Dictionary in blocks:
		var layout: Dictionary = entry["layout"]
		if layout.has("more_passages"):
			var broken: Dictionary = saved.duplicate(true)
			for at: Dictionary in (broken["blocks"] as Array):
				if at["at"] == entry["at"]:
					(at["layout"] as Dictionary)["more_passages"] = [[1, 2]]
			t.check(RecipeCityContext.validate(broken, Lattices.game()).has(
					"context.blocks.layout.more_passages: expected rectangle"),
					"a second archway that is not a rectangle is refused")
			return
