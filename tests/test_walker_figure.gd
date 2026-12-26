extends RefCounted
## One of the city's ordinary people as drawn (`WalkerFigure`): which frame of the walk the ground
## covered has come to, which of the two walks they keep, and that the two layers drawn are always of
## one view, one walk and one instant, and so is the long shadow cast with them, which falls to the
## south-west whichever way they face. Where they are drawn is read off that shadow, which is laid down
## with the body. Who hands it the ground is each owner's own suite.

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
	_test_walking_they_are_drawn_where_the_picture_belongs(t)
	_test_between_two_ticks_the_walk_is_between_them(t)
	await _test_a_mirrored_view_keeps_the_leg_that_is_forward(t)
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
	one.cover(5.0)
	t.check(one.walking_frame() != before, "ground covered is")
	one.cover(-5.0)
	t.check(one.walking_frame() == before, "and pushed back over it they take the same steps backward")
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

## **While one frame shows, somebody walking is drawn on one place of the ground**, and the next frame one
## frame's ground further on, so that the foot in the pictures stays where it stands; and that place is
## never further than half a frame's ground from where they are. Standing they are drawn where they are.
func _test_walking_they_are_drawn_where_the_picture_belongs(t: TestRunner) -> void:
	var a_frame := WalkerFigure.CYCLE / WalkerFigure.FRAMES
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	for sector: int in [0, 6, 3]:
		var way := EightDirection.way(sector)
		var figure := WalkerFigure.new()
		var ground := 0.0
		var astray := 0.0
		var furthest := 0.0
		for i in 200:
			var moved := 0.3 + 0.013 * i
			figure.cover(moved)
			ground += moved
			var off := _off_their_ground(figure, shadow, sector, figure.walking_frame())
			var drawn := way * ground + off
			var frames_gone := roundf(drawn.dot(way) / a_frame)
			astray = maxf(astray, drawn.distance_to(way * frames_gone * a_frame))
			astray = maxf(astray, 0.0 if posmod(int(frames_gone), WalkerFigure.FRAMES)
					== figure.walking_frame() else INF)
			furthest = maxf(furthest, off.length())
		t.check(astray < 0.01, "going %s they are on the frame's own place (%.3f px off it)" % [way, astray])
		t.check(furthest > 0.25 * a_frame and furthest <= 0.5 * a_frame + 0.001,
				"which is up to half a frame from where they are (%.2f px)" % furthest)
		t.check(_off_their_ground(figure, shadow, sector, WalkerFigure.STANDING) == Vector2.ZERO,
				"and nothing of it standing")
	shadow.free()

## How far from its own ground point `figure` is drawn facing `sector` at `frame`.
static func _off_their_ground(figure: WalkerFigure, shadow: RecordingGroundShadow, sector: int,
		frame: int) -> Vector2:
	figure.cast_on(shadow, sector, frame)
	return shadow.picture_box().position + WalkerFigure.GROUND_POINT_ON_THE_SHADOW

## The engine draws a body between its last two ticks, and the walk is the one of that place: at the end of
## the way the last tick's own, at its start the one of the tick before.
func _test_between_two_ticks_the_walk_is_between_them(t: TestRunner) -> void:
	var a_tick := Tuning.PEDESTRIAN_SPEED.y / Engine.physics_ticks_per_second
	var figure := WalkerFigure.new()
	var at_the_start := true
	var at_the_end := true
	for tick in 40:
		var before := figure.walking_frame()
		figure.cover(a_tick)
		var after := figure.walking_frame()
		figure.show_between_ticks(0.0)
		at_the_start = at_the_start and figure.walking_frame() == before
		figure.show_between_ticks(1.0)
		at_the_end = at_the_end and figure.walking_frame() == after
	t.check(at_the_start, "at the start of a tick's way they are as they were at the last one's end")
	t.check(at_the_end, "and at its end as the tick left them")
	figure.restart()
	figure.cover(WalkerFigure.CYCLE * 0.5)
	figure.show_between_ticks(0.5)
	t.check(figure.walking_frame() == WalkerFigure.FRAMES >> 2, "half way into half a cycle is a quarter of it")

## A view of the west is a picture of the east mirrored, which swaps the legs: it is the picture of the
## other leg's step, half a cycle on, so that nobody changes legs by turning.
func _test_a_mirrored_view_keeps_the_leg_that_is_forward(t: TestRunner) -> void:
	var drawn: Array[Dictionary] = await WalkerPictures.of(t, _one_of_each_walk())
	for person in drawn.size():
		var kept := true
		for sector in 8:
			for frame in WalkerFigure.FRAMES:
				var shown := (frame + (WalkerFigure.FRAMES >> 1)) % WalkerFigure.FRAMES \
						if EightDirection.is_mirrored(sector) else frame
				var names: Array[StringName] = []
				names.assign(drawn[person][Vector2i(sector, frame)])
				kept = kept and String(names[0]).ends_with("_%d" % shown)
		t.check(kept, "%s: a mirrored view is half a cycle on, and no other is" % _walk_of(drawn[person]))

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
	var drawn: Array[Dictionary] = await WalkerPictures.of(t, people, 1)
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
	for roll in 8:
		var figure := WalkerFigure.new()
		figure.take_walk(roll)
		people.append(figure)
	var table := AtlasTable.baked()
	var canvases := {}
	var all := {}
	var together := true
	var one_walk := true
	var standing := {}
	var stops_in := {}
	for drawn: Dictionary in await WalkerPictures.of(t, people):
		for key: Vector2i in drawn:
			var names: Array[StringName] = []
			names.assign(drawn[key])
			# The head is on the trim, so a turned one is a word more there and none on the coat.
			var turned := String(names[1]).get_slice("_looks_", 0)
			together = together and names.size() == 2 and String(names[0]).contains("_body_") \
					and String(names[0]).replace("_body_", "_trim_") == turned
			if key.y >= WalkerFigure.STANDING:
				standing[names[1]] = true
				if key.y == WalkerFigure.STANDING:
					stops_in[names[1]] = true
			else:
				one_walk = one_walk and String(names[0]).contains(_walk_of(drawn))
			for name in names:
				if not all.has(name):
					all[name] = true
					t.check(table.has_region(name), "%s is baked" % name)
					canvases[table.native_size(name)] = true
	t.check(together, "the coat first and the rest over it, of one view, walk and frame")
	t.check(one_walk, "and a person's every view is of their one walk")
	t.check(stops_in.size() == 5, "both walks stop in the same five pictures (%d)" % stops_in.size())
	# Three ways the head looks and the breath in and out, each with the weight on both legs, the left and the
	# right, which does not show from the side.
	var motions := 3 * 2 * (4 * 3 + 1)
	t.check(standing.size() == motions, "and stand in every picture of standing still (%d)" % standing.size())
	t.check(canvases.size() == 1, "every picture has the same canvas (%s)" % [canvases.keys()])
	# Five views of two layers: every frame of each walk. Of somebody standing the one coat serves every look.
	t.check(all.size() == 5 * 2 * WalkerFigure.FRAMES * 2 + motions + motions / 3, "every picture of the family is drawn (%d)" % all.size())

## The shadow names the walk and the frame the body is drawn in, and a way of its own for every sector,
## where the body shares a view between east and west: a shared one would be a mirrored shadow.
func _test_the_shadow_is_of_the_pose_drawn(t: TestRunner) -> void:
	var people := _one_of_each_walk()
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var drawn: Array[Dictionary] = await WalkerPictures.of(t, people)
	for person in people.size():
		var out_of_step: Array[StringName] = []
		for frame in WalkerFigure.ALL_FRAMES:
			var ways := {}
			for sector in 8:
				people[person].cast_on(shadow, sector, frame)
				ways[shadow.picture()] = true
				var names: Array[StringName] = []
				names.assign(drawn[person][Vector2i(sector, frame)])
				# Somebody standing casts one shadow, whatever small motion they are in.
				var pose := String(names[0]).get_slice("_body_", 1) if frame < WalkerFigure.STANDING else "stand"
				if not String(shadow.picture()).ends_with("_" + pose):
					out_of_step.append(shadow.picture())
			t.check(ways.size() == 8, "frame %d has a shadow of its own for every way (%d)"
					% [frame, ways.size()])
		t.check(out_of_step.is_empty(), "every shadow is of the pose drawn (%s)" % [out_of_step])
	shadow.free()

func _test_every_shadow_falls_to_the_south_west(t: TestRunner) -> void:
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var astray: Array[StringName] = []
	# Every fourth frame and the standing one: each reads its picture off the whole page, which is slow.
	for person in _one_of_each_walk():
		for sector in 8:
			for frame in range(0, WalkerFigure.FRAMES + 1, 4):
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
