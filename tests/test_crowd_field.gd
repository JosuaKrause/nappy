extends RefCounted
## The crowd against a real city: the field around the player, lanes and headways, the morning's unpacking and how the crowd is drawn.
## One of the parts the suite is split into so none runs two minutes serial; the cases are in `tests/crowd_rig.gd`.
##
## And the field on a scene's stretch, which needs no city: the map is the one data a recipe
## builds (`RecipeCityBuilder.build()`, task 7's stretch), and the field is `CrowdField`'s own
## over it.

const Rig := preload("res://tests/crowd_rig.gd")
const SCENE := "res://scene-recipes/task-07-package.json"

## The diagnostics a builder's answer carries.
func _diagnostics(result: Dictionary) -> Array[String]:
	return result.errors

func run(t: TestRunner) -> void:
	var rig := Rig.new()
	await rig.run_part(t, "field")
	var data: Dictionary = SceneRecipe.load_file(SCENE, Lattices.game()).data
	var built := RecipeCityBuilder.build(Shipped.rows(), data)
	t.check(_diagnostics(built).is_empty(),
			"day 7's stretch loads explicit context: %s" % [built.errors])
	if not _diagnostics(built).is_empty():
		return
	var map: CityMap = built.map
	_test_the_crowd_enters_at_the_ends(t, map)
	_test_a_seating_narrows_the_roll_to_what_reaches_the_view(t, map)

## **A seating's rolls are drawn along the stretch of each street the rolled car is in the view from at
## the second it is seated for** (`CrowdField.seat_within()`), not along the whole box: every place in
## the stretch, driven on for that long, is in the view, whichever way the car drives; and the street is
## one that crosses the view (`placement_corridors()`). The box is whole again once the seating ends.
func _test_a_seating_narrows_the_roll_to_what_reaches_the_view(t: TestRunner, map: CityMap) -> void:
	var centre := map.world_size() * 0.5
	var field := CrowdField.new(map, centre)
	var box_across := field.corridor_range(true)
	var speed := Tuning.CAR_SPEED.y
	var box_along := field.placement_bounds(true, speed)
	var view := Rect2(centre - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var lead := 2.0
	field.seat_within(view, lead)
	for velocity: float in [speed, -speed]:
		var along := field.placement_bounds(true, velocity) + Vector2.ONE * velocity * lead
		t.check(along.is_equal_approx(Vector2(view.position.y, view.end.y)),
				"a car seated at either end of its stretch, driving %.0f px/s, is at the view's edge %.0f s on (%s)"
				% [velocity, lead, along])
	t.check(field.along_bounds(true) == box_along, "a recycle's bounds are the box's all the while")
	t.check(field.corridor_range(true) == box_across, "and so are its streets (%s)" % field.corridor_range(true))
	for vertical: bool in [true, false]:
		var drawn := field.placement_corridors(vertical)
		var street := map.lattice().streets(vertical)
		var from := view.position.x if vertical else view.position.y
		var to := view.end.x if vertical else view.end.y
		var outside := 0
		for corridor in range(drawn.x, drawn.y + 1):
			outside += int(street.end_px(corridor) <= from or street.start_px(corridor) > to)
		t.check(outside == 0 or drawn == field.corridor_range(vertical),
				"a seating draws from the streets that cross the view (%s)" % drawn)
	field.end_seating()
	t.check(field.placement_corridors(true) == box_across, "the box's streets are a placement's again too")
	t.check(field.placement_bounds(true, speed) == box_along,
			"the whole box is a placement's again once the seating ends")

func _test_the_crowd_enters_at_the_ends(t: TestRunner, map: CityMap) -> void:
	var field := CrowdField.new(map, Vector2.ZERO)
	field.use_stretch()
	var ends := field.ends_of_the_stretch()
	t.check(not ends.is_empty(), "the stretch has ends where its streets run into the void")
	var sound := true
	for end in ends:
		var step := Vector2i.DOWN if end.vertical else Vector2i.RIGHT
		var inward := step * int(end.direction)
		var lane_end := false
		var street := Lattices.game().streets(end.vertical)
		for offset in street.width():
			var cross := street.start_of(int(end.corridor)) + offset
			var at := Vector2i(cross,
					int(end.along)) if end.vertical else Vector2i(int(end.along), cross)
			var run := 0
			while map.in_stretch(at + inward * run):
				run += 1
			lane_end = lane_end or (map.is_cut_off(at - inward) and run > Lattices.game().cross_streets(end.vertical).width())
		sound = sound and lane_end
	t.check(sound,
			"each end is a lane end with void beyond it and more than a junction behind it")
	var looking := Vector2(123, 456)
	field.centre_on(looking)
	t.check(field.has_stretch() and field.looking_at() == looking
			and field.centre_point() != looking,
			"the field stays over the whole stretch while the camera moves")
