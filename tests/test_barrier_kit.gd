extends RefCounted
## `BarrierKit`, the pictures of what the police and the army put across a street: each is on the kit's page with its
## long shadow, its ground point inside its canvas, and a roadblock changes hands once.

func run(t: TestRunner) -> void:
	_test_every_picture_is_baked_with_its_shadow(t)
	_test_every_piece_is_there_for_both_forces(t)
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

## From the first day to the night of the escape: the police's stand first, and once the army's stand they stay.
func _test_the_roadblocks_change_hands_once_and_for_good(t: TestRunner) -> void:
	var changes := 0
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 2):
		if day > 1 and BarrierKit.force_on(day) != BarrierKit.force_on(day - 1):
			changes += 1
	t.check(BarrierKit.force_on(1) == BarrierKit.Force.POLICE
			and BarrierKit.force_on(Tuning.RUN_LENGTH_DAYS + 1) == BarrierKit.Force.ARMY and changes == 1,
			"the police's roadblocks become the army's once (%d changes)" % changes)
