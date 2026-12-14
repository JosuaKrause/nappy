extends RefCounted
## One of the city's ordinary people as drawn (`WalkerFigure`): which frame of the walk the ground
## covered has come to, which of the two walks they keep, and that the two layers drawn are always of
## one view, one walk and one instant, and so is the long shadow cast with them, which falls to the
## south-west whichever way they face. Who hands it the ground is each owner's own suite.

const WalkerPictures := preload("res://tests/walker_pictures.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const LongShadowPoints := preload("res://tests/long_shadow_points.gd")

## Enough people that both walks turn up and neither is rare.
const PEOPLE := 200
## Further than a standing person's foot reaches from the point between their feet, in px: a shadow laid
## down a few px too far north or east passes it.
const FOOT_REACH := 6.0

func run(t: TestRunner) -> void:
	_test_the_walk_goes_by_the_ground_covered(t)
	_test_a_cycle_shows_every_frame_once_in_order(t)
	await _test_a_person_keeps_the_walk_of_their_roll(t)
	await _test_every_picture_is_baked_and_drawn_whole(t)
	await _test_the_shadow_is_of_the_pose_drawn(t)
	_test_every_shadow_falls_to_the_south_west(t)
	_test_the_shadow_begins_at_the_feet(t)

func _test_the_walk_goes_by_the_ground_covered(t: TestRunner) -> void:
	var one := WalkerFigure.new()
	var many := WalkerFigure.new()
	var agreed := true
	for step in 40:
		one.restart()
		one.cover(3.5 * float(step + 1))
		many.cover(1.5)
		many.cover(2.0)
		agreed = agreed and one.walking_frame() == many.walking_frame()
	t.check(agreed, "the same ground shows the same frame, however many ticks covered it")
	var before := one.walking_frame()
	one.cover(0.0)
	t.check(one.walking_frame() == before, "no ground covered is no step taken")
	one.restart()
	t.check(one.walking_frame() == WalkerFigure.new().walking_frame(), "a fresh walk starts at its start")

func _test_a_cycle_shows_every_frame_once_in_order(t: TestRunner) -> void:
	var figure := WalkerFigure.new()
	var shown: Array[int] = [figure.walking_frame()]
	var steps := 540
	for step in steps:
		figure.cover(WalkerFigure.CYCLE / steps)
		if shown[-1] != figure.walking_frame():
			shown.append(figure.walking_frame())
	var expected: Array[int] = []
	for frame in WalkerFigure.FRAMES:
		expected.append(frame)
	expected.append(0)
	t.check(shown == expected, "one cycle of ground goes once through the frames (%s)" % [shown])
	t.check(not shown.has(WalkerFigure.STANDING), "and never through the standing picture")

func _test_a_person_keeps_the_walk_of_their_roll(t: TestRunner) -> void:
	var people: Array[WalkerFigure] = []
	for roll in PEOPLE:
		var figure := WalkerFigure.new()
		figure.take_walk(roll)
		people.append(figure)
	for roll in PEOPLE:
		# The same roll again, a placement and two cycles of walking later.
		var figure := WalkerFigure.new()
		figure.take_walk(roll)
		figure.restart()
		figure.cover(WalkerFigure.CYCLE * 2.0)
		people.append(figure)
	var drawn: Array[Dictionary] = await WalkerPictures.of(t, people)
	var counts := {}
	var kept := true
	for roll in PEOPLE:
		kept = kept and drawn[roll] == drawn[PEOPLE + roll]
		var walk := _walk_of(drawn[roll])
		counts[walk] = int(counts.get(walk, 0)) + 1
	t.check(kept, "a person walks one walk, and the same one for the same roll")
	t.check(counts.size() == WalkerFigure.WALKS.size(), "both walks are walked (%s)" % [counts])
	for walk: String in counts:
		t.check(int(counts[walk]) > PEOPLE / 3, "and neither is rare (%s: %d)" % [walk, counts[walk]])

## The canvas is one size for every picture, since one offset sets them all on the ground.
func _test_every_picture_is_baked_and_drawn_whole(t: TestRunner) -> void:
	var people: Array[WalkerFigure] = []
	for roll in 16:
		var figure := WalkerFigure.new()
		figure.take_walk(roll)
		people.append(figure)
	var table := AtlasTable.baked()
	var canvases := {}
	var all := {}
	var together := true
	var one_walk := true
	var standing := {}
	for drawn: Dictionary in await WalkerPictures.of(t, people):
		for key: Vector2i in drawn:
			var names: Array[StringName] = []
			names.assign(drawn[key])
			together = together and names.size() == 2 and String(names[0]).contains("_body_") \
					and String(names[0]).replace("_body_", "_trim_") == String(names[1])
			if key.y == WalkerFigure.STANDING:
				standing[names[0]] = true
			else:
				one_walk = one_walk and String(names[0]).contains(_walk_of(drawn))
			for name in names:
				if not all.has(name):
					all[name] = true
					t.check(table.has_region(name), "%s is baked" % name)
					canvases[table.native_size(name)] = true
	t.check(together, "the coat first and the rest over it, of one view, walk and frame")
	t.check(one_walk, "and a person's every view is of their one walk")
	t.check(standing.size() == 5, "both walks stand in the same five pictures (%d)" % standing.size())
	t.check(canvases.size() == 1, "every picture has the same canvas (%s)" % [canvases.keys()])
	# Five views of two layers: eight frames of each walk and one standing.
	t.check(all.size() == 5 * 2 * (8 * 2 + 1), "every picture of the family is drawn (%d)" % all.size())

## The shadow names the walk and the frame the body is drawn in, and a way of its own for every sector,
## where the body shares a view between east and west: a shared one would be a mirrored shadow.
func _test_the_shadow_is_of_the_pose_drawn(t: TestRunner) -> void:
	var people := _one_of_each_walk()
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var drawn: Array[Dictionary] = await WalkerPictures.of(t, people)
	for person in people.size():
		var out_of_step: Array[StringName] = []
		for frame in WalkerFigure.FRAMES + 1:
			var ways := {}
			for sector in 8:
				people[person].cast_on(shadow, sector, frame)
				ways[shadow.picture()] = true
				var names: Array[StringName] = []
				names.assign(drawn[person][Vector2i(sector, frame)])
				var pose := String(names[0]).get_slice("_body_", 1)
				if not String(shadow.picture()).ends_with("_" + pose):
					out_of_step.append(shadow.picture())
			t.check(ways.size() == 8, "frame %d has a shadow of its own for every way (%d)"
					% [frame, ways.size()])
		t.check(out_of_step.is_empty(), "every shadow is of the pose drawn (%s)" % [out_of_step])
	shadow.free()

func _test_every_shadow_falls_to_the_south_west(t: TestRunner) -> void:
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var astray: Array[StringName] = []
	for person in _one_of_each_walk():
		for sector in 8:
			for frame in WalkerFigure.FRAMES + 1:
				person.cast_on(shadow, sector, frame)
				var middle := shadow.picture_middle()
				if middle.x >= 0.0 or middle.y <= 0.0:
					astray.append(shadow.picture())
	t.check(astray.is_empty(), "every shadow lies west and south of the feet (%s)" % [astray])
	shadow.free()

## The shadow lies where the render says the feet are on it, and what is dark is under them: somebody
## standing shades the ground between their feet, and no ground further toward the light, north or
## east, than a foot reaches.
func _test_the_shadow_begins_at_the_feet(t: TestRunner) -> void:
	var figure := WalkerFigure.new()
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	for sector in 8:
		figure.cast_on(shadow, sector, WalkerFigure.STANDING)
		var box := shadow.picture_box()
		t.check(-box.position == LongShadowPoints.ground_point("walker")
				and box.size == LongShadowPoints.canvas("walker"),
				"sector %d's shadow is laid down by the point the render wrote, %s (%s)"
				% [sector, LongShadowPoints.ground_point("walker"), -box.position])
		var nearest := INF
		var reach := Vector2(-INF, INF)
		for at in shadow.dark_ground():
			nearest = minf(nearest, at.length())
			reach = Vector2(maxf(reach.x, at.x), minf(reach.y, at.y))
		t.check(nearest < 1.0, "sector %d's shadow covers the ground between the feet (%.1f)"
				% [sector, nearest])
		t.check(reach.x < FOOT_REACH and reach.y > -FOOT_REACH,
				"and reaches no further east or north than a foot (%s)" % reach)
	shadow.free()

func _one_of_each_walk() -> Array[WalkerFigure]:
	var people: Array[WalkerFigure] = []
	for roll in WalkerFigure.WALKS.size():
		var figure := WalkerFigure.new()
		figure.take_walk(roll)
		people.append(figure)
	return people

## The word of the walk somebody is drawn in, off their first walking picture.
func _walk_of(drawn: Dictionary) -> String:
	var names: Array[StringName] = []
	names.assign(drawn[Vector2i(0, 0)])
	for walk in WalkerFigure.WALKS:
		if String(names[0]).contains(walk):
			return walk
	return ""
