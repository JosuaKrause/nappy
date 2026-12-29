extends RefCounted
## `BarrierKit`, the pictures of what the police and the army put across a street: each is on the kit's page with its
## long shadow, its ground point inside its canvas, nothing of it lies where a man stands beside it, a sign beside a row faces
## whoever comes from its side, a boom that is down leaves no gap over the road, nothing of its foot stands in the road, its
## counterweight has ground of its own, and a roadblock changes hands once.

const BakedRegions := preload("res://tests/baked_regions.gd")

## How far beside the middle of a row, in px, its own pieces reach no more and a sign may stand.
const CLEAR_OF_THE_ROW := 12

## How far from the middle of the road, in px along the arm, the cabinet and the fork of a boom that is down begin.
const CLEAR_OF_THE_POSTS := Vector2i(-64, 50)

## Half as wide as a guard at a booth is drawn with his arms at his sides, in px.
const HALF_A_GUARD := 11

## Where the counterweight sinks to beside the booth, in px from the middle of the booth's ground: at the right one's corner on a
## street running up (`true`), and beside the upper one's cabinet on one running across.
const WHERE_THE_WEIGHT_SINKS: Dictionary[bool, Rect2i] = {true: Rect2i(-36, 10, 20, 24), false: Rect2i(14, 18, 6, 16)}

func run(t: TestRunner) -> void:
	_test_every_picture_is_baked_with_its_shadow(t)
	_test_every_piece_is_there_for_both_forces(t)
	_test_a_piece_down_the_screen_leaves_a_man_his_place(t)
	_test_a_sign_beside_a_row_faces_whoever_comes(t)
	_test_a_boom_that_is_down_leaves_no_gap(t)
	_test_nothing_of_a_boom_stands_in_the_road(t)
	_test_a_counterweight_has_ground_of_its_own(t)
	_test_the_roadblocks_change_hands_once_and_for_good(t)

func _every_picture() -> Array[BarrierKit.Picture]:
	var every: Array[BarrierKit.Picture] = []
	for look: EventDef.Look in [EventDef.Look.ROADBLOCK, EventDef.Look.CHECKPOINT_HUT, EventDef.Look.CHECKPOINT_GATE]:
		every.append_array(BarrierKit.drawn_as(look))
	return every

func _test_every_picture_is_baked_with_its_shadow(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	var every := _every_picture()
	var missing: Array[StringName] = []
	var off: Array[String] = []
	for its in every:
		for name: StringName in [StringName(its.picture()), its.shadow()]:
			if table.group_of(name) != BarrierKit.PAGE:
				missing.append(name)
		if not Rect2(Vector2.ZERO, table.native_size(StringName(its.picture()))).has_point(its.middle()) \
				or not Rect2(Vector2.ZERO, table.native_size(its.shadow())).has_point(its.middle_of_the_shadow()):
			off.append(its.picture())
	t.check(not every.is_empty() and missing.is_empty(), "each of %d pictures and its shadow is on the kit's page (%s are not)"
			% [every.size(), missing])
	t.check(off.is_empty(), "the ground each stands on is inside its canvas and its shadow's (not of %s)" % [off])

func _test_every_piece_is_there_for_both_forces(t: TestRunner) -> void:
	for piece: BarrierKit.Piece in BarrierKit.Piece.values():
		for runs_up: bool in [false, true]:
			t.check(BarrierKit.piece(BarrierKit.Force.POLICE, piece, runs_up).picture()
					!= BarrierKit.piece(BarrierKit.Force.ARMY, piece, runs_up).picture(),
					"piece %d has a picture of the police's and another of the army's" % piece)
			if piece == BarrierKit.Piece.ALLEY:
				continue
			# *(2026-09-25: "only the barrier doesn't actually reach the full width/height is that intentional?")*
			var street := Lattices.game().streets(runs_up)
			var length := street.road_px() if piece in [BarrierKit.Piece.ROAD, BarrierKit.Piece.ROAD_OPEN] else street.sidewalk_px()
			for force: BarrierKit.Force in BarrierKit.Force.values():
				var its := BarrierKit.piece(force, piece, runs_up)
				var size := AtlasTable.baked().native_size(StringName(its.picture()))
				var before := its.middle().x if runs_up else its.middle().y
				var after := (size.x if runs_up else size.y) - before
				t.check(before >= length * 0.5 and after >= length * 0.5,
						"%s reaches over its %.0f px of the street (%.0f before its middle, %.0f after)"
						% [its.picture().get_file(), length, before, after])

## Beside a row that lies down the screen a man stands level with the middle of the body he belongs to: a shut street's in the
## middle of the road, an open row's half a sidewalk from it to either side, a wall's in the middle of its sidewalk or its
## alley's mouth. No wire, foot or post is where his boots are, whichever side he is on. *("also the guards are on top of
## the barrier?", PLAYTEST-135.)*
func _test_a_piece_down_the_screen_leaves_a_man_his_place(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(BarrierKit.PAGE)
	var page := atlas.page_image(BarrierKit.PAGE)
	var off_the_middle := Lattices.game().streets(false).sidewalk_px() * 0.5
	var places: Dictionary[BarrierKit.Piece, Array] = {
		BarrierKit.Piece.ROAD: [0.0], BarrierKit.Piece.ROAD_OPEN: [-off_the_middle, off_the_middle],
		BarrierKit.Piece.SIDEWALK: [0.0], BarrierKit.Piece.SIDEWALK_BEYOND: [0.0], BarrierKit.Piece.ALLEY: [0.0],
	}
	for force: BarrierKit.Force in BarrierKit.Force.values():
		for piece: BarrierKit.Piece in places:
			var its := BarrierKit.piece(force, piece, false)
			var picture := BakedRegions.picture(page, StringName(its.picture()))
			var under := 0
			for along: float in places[piece]:
				for side: int in [-1, 1]:
					var feet := its.middle() + EventFootprints.guard_post_offset(true, side) + Vector2(0.0, along)
					for x in range(-7, 7):
						for y in range(-5, 0):
							var at := Vector2i((feet + Vector2(x, y)).round())
							if Rect2i(Vector2i.ZERO, picture.get_size()).has_point(at) and picture.get_pixelv(at).a > 0.5:
								under += 1
			t.check(under == 0, "%s: nothing of it lies where a man beside it has his boots (%d px)" % [its.picture().get_file(), under])
	atlas.release(BarrierKit.PAGE)

## On a street running across a sign stands on either side of the row that shuts it, turned to the people who come from that side
## *(2026-12-24: "nobody from that side would be able to read their side's sign")*: the plate's edge nearer to the row is the one
## nearer to the viewer, so its top runs down toward the row.
func _test_a_sign_beside_a_row_faces_whoever_comes(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(BarrierKit.PAGE)
	for force: BarrierKit.Force in BarrierKit.Force.values():
		var its := BarrierKit.piece(force, BarrierKit.Piece.ROAD, false)
		var picture := BakedRegions.picture(atlas.page_image(BarrierKit.PAGE), StringName(its.picture()))
		var row := roundi(its.middle().x)
		for side: int in [-1, 1]:
			var beside := Rect2i(0 if side < 0 else row + CLEAR_OF_THE_ROW, 0, row - CLEAR_OF_THE_ROW if side < 0 else picture.get_width() - row - CLEAR_OF_THE_ROW, picture.get_height())
			var sign_shows := picture.get_region(beside)
			var used := sign_shows.get_used_rect()
			var tops: Array[int] = []  # from its edge away from the row to the one beside it, its feet left out
			for x in range(used.position.x, used.end.x):
				for y in range(used.position.y, used.get_center().y):
					if sign_shows.get_pixel(x, y).a > 0.5:
						tops.append(y)
						break
			if side > 0:
				tops.reverse()
			t.check(tops.size() > 2 and tops[0] < tops[tops.size() - 1], "%s: the sign %s of the row faces whoever comes from there (its top from %s)"
					% [its.picture(), "left" if side < 0 else "right", tops])
	atlas.release(BarrierKit.PAGE)

## Down, the arm is wide above and narrow below, and hangs so close over the road that nothing goes under it *(2026-12-25: "the
## trapezoid narrows to the bottom (since the boom closes off the street almost without gap and it needs to be narrower to not
## collide with anything)")*: its lowest row is shorter than its topmost at both ends and lies within a few px of the road.
func _test_a_boom_that_is_down_leaves_no_gap(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(BarrierKit.PAGE)
	for powered: bool in [true, false]:
		var its := BarrierKit.boom(true, 0, powered)
		var picture := BakedRegions.picture(atlas.page_image(BarrierKit.PAGE), StringName(its.picture()))
		var middle := Vector2i(its.middle().round())
		var arm := picture.get_region(Rect2i(middle.x + CLEAR_OF_THE_POSTS.x, 0, CLEAR_OF_THE_POSTS.y - CLEAR_OF_THE_POSTS.x,
				picture.get_height()))
		var rows: Dictionary[int, Vector2i] = {}  # the first and the last column of each row that has something of the arm
		for y in arm.get_height():
			for x in arm.get_width():
				if arm.get_pixel(x, y).a > 0.5:
					rows[y] = Vector2i(x if y not in rows else rows[y].x, x)
		var topmost: int = rows.keys().min()
		var lowest: int = rows.keys().max()
		t.check(rows[topmost].x < rows[lowest].x and rows[topmost].y > rows[lowest].y,
				"%s: the arm is shorter below than above at both ends (%s above, %s below)"
				% [its.picture().get_file(), rows[topmost], rows[lowest]])
		t.check(absi(middle.y - lowest) <= 4, "%s: its lowest edge is a hand's breadth over the road (%d px)"
				% [its.picture().get_file(), middle.y - lowest])
	atlas.release(BarrierKit.PAGE)

## With the arm up the road is free from curb to curb, since no body stands there: whatever of the boom is beside its arm and on the
## ground, the cabinet, the signal's post and the fork, begins at the curb.
func _test_nothing_of_a_boom_stands_in_the_road(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(BarrierKit.PAGE)
	var page := atlas.page_image(BarrierKit.PAGE)
	for runs_up: bool in [false, true]:
		var curb := roundi(Lattices.game().streets(runs_up).road_px() * 0.5)
		# The road's ground beside the arm and nearer to the viewer than it, from curb to curb; and beside a shut arm the foot of what
		# stands farther, the signal's.
		var beside: Array[Rect2i] = [Rect2i(-curb, 1, 2 * curb, 40)]
		if not runs_up:
			beside = [Rect2i(-20, -curb, 15, 2 * curb), Rect2i(5, -curb, 15, 2 * curb)]
		for step in BarrierKit.boom_steps():
			var its := BarrierKit.boom(runs_up, step)
			var picture := BakedRegions.picture(page, StringName(its.picture()))
			var looked_at := beside.duplicate()
			if runs_up and step == 0:
				looked_at.append(Rect2i(curb - 14, -10, 14, 11))
			for ground: Rect2i in looked_at:
				ground.position += Vector2i(its.middle().round())
				var taken := picture.get_region(ground.intersection(Rect2i(Vector2i.ZERO, picture.get_size()))).get_used_rect()
				t.check(not taken.has_area(), "%s: nothing of it stands in the road (%s of %s)" % [its.picture().get_file(), taken, ground])
	atlas.release(BarrierKit.PAGE)

## Beside the boom nothing of the booth, no sandbag above all, lies on the ground its counterweight sinks to *(2026-12-25: "how is the
## anchor and counterweight in front of the sand bags? that doesn't look right")*, and on a street running up it never reaches the
## guard before the booth, who stands nearer to the viewer.
func _test_a_counterweight_has_ground_of_its_own(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(BarrierKit.PAGE)
	var page := atlas.page_image(BarrierKit.PAGE)
	for runs_up: bool in WHERE_THE_WEIGHT_SINKS:
		for open: bool in [false, true]:
			var booth := BarrierKit.booth(SidewalkFilling.Place.RIGHT if runs_up else SidewalkFilling.Place.UPPER, open)
			var picture := BakedRegions.picture(page, StringName(booth.picture()))
			var ground := WHERE_THE_WEIGHT_SINKS[runs_up]
			ground.position += Vector2i(booth.middle().round())
			var taken := picture.get_region(ground.intersection(Rect2i(Vector2i.ZERO, picture.get_size()))).get_used_rect()
			t.check(not taken.has_area(), "%s: nothing of it stands where the counterweight sinks to (%s)" % [booth.picture().get_file(), taken])
	var street := Lattices.game().streets(true)
	var guard := roundi((street.road_px() + street.sidewalk_px()) * 0.5) - HALF_A_GUARD
	for step in BarrierKit.boom_steps():
		var its := BarrierKit.boom(true, step)
		var used := BakedRegions.picture(page, StringName(its.picture())).get_used_rect()
		var reaches := used.end.x - roundi(its.middle().x)
		t.check(reaches <= guard, "%s: it ends beside the guard before the booth (%d px of %d)" % [its.picture().get_file(), reaches, guard])
	atlas.release(BarrierKit.PAGE)

## From the first day to the night of the escape: the police's stand first, and once the army's stand they stay.
func _test_the_roadblocks_change_hands_once_and_for_good(t: TestRunner) -> void:
	var changes := 0
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 2):
		if day > 1 and BarrierKit.force_on(day) != BarrierKit.force_on(day - 1):
			changes += 1
	t.check(BarrierKit.force_on(1) == BarrierKit.Force.POLICE
			and BarrierKit.force_on(Tuning.RUN_LENGTH_DAYS + 1) == BarrierKit.Force.ARMY and changes == 1,
			"the police's roadblocks become the army's once (%d changes)" % changes)
