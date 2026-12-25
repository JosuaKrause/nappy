extends RefCounted
## **The two ways out of the city as they are drawn** (`CityEdge`): which side of a car, of her and of her warnings each
## piece is on and what it says it stands over, that the
## bridge goes on past the place she is walked to in the escape as far as the view reaches there, that its name hangs whole on
## its first tower, and which lamps burn with and without the day's light and the city's power. What a lamp lays on the ground
## and when the street's lamps burn are `LampLight`'s and `StreetLamps`' own; how a picture looks is judged by eye.
##
## The pieces are real and draw through the recording drawer over the baked page, since where a picture lies follows from its
## size there.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

func run(t: TestRunner) -> void:
	_test_what_lies_over_a_car_and_what_under_it(t)
	_test_every_mark_is_over_the_edge(t)
	await _test_the_bridge_goes_on_past_the_last_picture(t)
	await _test_the_towers_and_the_name_on_the_first(t)
	await _test_the_lanterns_burn_with_the_street_lamps(t)
	await _test_without_power_the_lamps_inside_are_out(t)

## A piece as the city stands it, resident, in the tree.
func _piece(t: TestRunner, drawer: SceneryDrawer, kind: CityEdge.Piece) -> CityEdge:
	var piece := CityEdge.new()
	piece.dress(AtlasLibrary.new(), drawer, kind)
	t.add_child(piece)
	return piece

func _test_what_lies_over_a_car_and_what_under_it(t: TestRunner) -> void:
	var over: Array[CityEdge.Piece] = [CityEdge.Piece.TUNNEL_OVER, CityEdge.Piece.BRIDGE_OVER]
	var under: Array[CityEdge.Piece] = [CityEdge.Piece.TUNNEL_INSIDE, CityEdge.Piece.BRIDGE]
	for kind: CityEdge.Piece in CityEdge.Piece.values():
		var piece := CityEdge.new()
		piece.dress(AtlasLibrary.new(), SceneryDrawer.new(), kind)
		var named: String = CityEdge.Piece.find_key(kind)
		if kind in over:
			t.check(piece.layer() == DrawLayer.Layer.OVERHANGS, "%s lies over whoever drives or walks out" % named)
		elif kind in under:
			t.check(piece.layer() < DrawLayer.Layer.SHADOWS, "%s is ground, under a car and its shadow" % named)
		else:
			t.check(piece.layer() == DrawLayer.Layer.ENTITIES, "%s stands among the walkers" % named)
		piece.free()

## Her exclamation mark and her thought are on the warning layer wherever she stands, so no piece may be on it or over it;
## the caret over a car or an event is raised there only where a piece says it stands over the place (`Overhangs`), so
## each piece over the entities says so, and where.
func _test_every_mark_is_over_the_edge(t: TestRunner) -> void:
	for kind: CityEdge.Piece in CityEdge.Piece.values():
		var piece := CityEdge.new()
		piece.dress(AtlasLibrary.new(), SceneryDrawer.new(), kind)
		var named: String = CityEdge.Piece.find_key(kind)
		t.check(piece.layer() < DrawLayer.Layer.WARNING, "%s is under her mark and her thought" % named)
		t.check(piece.covered_area().has_area() == (piece.layer() > DrawLayer.Layer.ENTITIES),
				"%s says what it stands over exactly when it lies over the street" % named)
		piece.free()
	var front := CityEdge.new()
	front.dress(AtlasLibrary.new(), SceneryDrawer.new(), CityEdge.Piece.TUNNEL_OVER)
	# She stands at the wall beside the mouth, west of the road: the caret over somebody there.
	var at_the_wall := Vector2(-104.0, 15.0) + Vector2(0.0, -EventPictures.MARK_HEIGHT - 10.0)
	t.check(front.covered_area().has_point(at_the_wall),
			"a mark over somebody at the wall beside the mouth is under the front (%s)" % front.covered_area())
	# As deep as a car is put in nothing is seen, and from where the dark on the road grows thinner a car is.
	var dark := front.full_dark()
	t.check(is_equal_approx(dark.end.y, -CityEdge.DARK_FROM_PX) and is_equal_approx(dark.position.y, -CityEdge.ROOF_PX),
			"nothing is seen in the tunnel from where its dark is whole on (%s)" % dark)
	front.free()

func _test_the_bridge_goes_on_past_the_last_picture(t: TestRunner) -> void:
	var last_seen := CityEdge.BRIDGE_DECK_PX + Tuning.VIEW_HALF_EXTENT.y + Tuning.CAMERA_LOOK_AHEAD \
			+ Tuning.CAMERA_LEAD_GROWS_DOWN + Tuning.VIEW_SHAKE_PX
	for kind: CityEdge.Piece in [CityEdge.Piece.BRIDGE, CityEdge.Piece.BRIDGE_OVER]:
		var drawer := RecordingSceneryDrawer.new()
		var piece := _piece(t, drawer, kind)
		await t.get_tree().process_frame
		var end := 0.0
		for draw: Dictionary in drawer.shown_on(piece):
			end = maxf(end, (draw.rect as Rect2).end.y)
		t.check(end >= last_seen, "%s reaches as far as the view does where she is walked to (%.0f of %.0f px)"
				% [CityEdge.Piece.find_key(kind), end, last_seen])
		t.check(piece.residence().bounds().end.y >= last_seen, "and is not let go while its far end is in view")
		piece.free()

## The deck and what hangs over it leave no gap down the bridge, and the plate lies inside the first tower's picture.
func _test_the_towers_and_the_name_on_the_first(t: TestRunner) -> void:
	var drawer := RecordingSceneryDrawer.new()
	var piece := _piece(t, drawer, CityEdge.Piece.BRIDGE_OVER)
	await t.get_tree().process_frame
	var down := drawer.shown_on(piece)
	var name_on: Rect2 = down[-1].rect
	var towers: Array[Rect2] = []
	var covered := 0.0
	for draw: Dictionary in down.slice(0, -1):
		var rect: Rect2 = draw.rect
		if is_equal_approx(rect.size.x, name_on.size.x):
			towers.append(rect)
		t.check(rect.position.y <= covered + 0.01, "the cables and the towers follow one another with no gap")
		covered = maxf(covered, rect.end.y)
	t.check(towers.size() >= 2 and towers[0].encloses(name_on) and name_on.position.y > 0.0,
			"the plate hangs whole on the first tower, south of the quay where she reads it")
	piece.free()

func _test_the_lanterns_burn_with_the_street_lamps(t: TestRunner) -> void:
	for kind: CityEdge.Piece in [CityEdge.Piece.TUNNEL, CityEdge.Piece.BRIDGE_ENDS]:
		var piece := _piece(t, RecordingSceneryDrawer.new(), kind)
		await t.get_tree().process_frame
		var named: String = CityEdge.Piece.find_key(kind)
		t.check(_lit(piece) == 0, "%s: no lantern burns by day" % named)
		piece.shine(0.5)
		t.check(_lit(piece) == 4, "%s: both burn with the street lamps, each its glass and its light (%d)" % [named, _lit(piece)])
		piece.shine(0.0)
		t.check(_lit(piece) == 0, "%s: and go out with them" % named)
		piece.free()

func _test_without_power_the_lamps_inside_are_out(t: TestRunner) -> void:
	var drawer := RecordingSceneryDrawer.new()
	var piece := _piece(t, drawer, CityEdge.Piece.TUNNEL_OVER)
	await t.get_tree().process_frame
	t.check(_lit(piece) == 1, "the lamps inside the tunnel burn by day")
	var by_day := drawer.shown_on(piece).size()
	piece.use_power(false)
	await t.get_tree().process_frame
	t.check(_lit(piece) == 0, "and are out without the city's power")
	t.check(drawer.shown_on(piece).size() == by_day + 1, "where their dark glass is drawn in the day's light instead")
	piece.free()

## How many of a piece's lights are shown now.
func _lit(piece: CityEdge) -> int:
	return piece.get_children().filter(func(light: Node) -> bool: return light is LampShine and (light as LampShine).visible).size()
