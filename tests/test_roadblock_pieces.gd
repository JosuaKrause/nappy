extends RefCounted
## `RoadblockPieces`: the pieces a roadblock is laid out of cover the ground its body closes, end to end, each on its own
## part of the street. The rows are fitted to their street as a plan's are
## (`EventDef.on_the_street_at()`) and the stances are the lattice's own (`BodyStance.by_the_lattice()`), plain values.

func run(t: TestRunner) -> void:
	for id: String in ["roadblock", "closing_roadblock"]:
		for street_runs_up: bool in [false, true]:
			for far_sidewalk: bool in [false, true]:
				_test_the_pieces_cover_the_body(t, id, street_runs_up, far_sidewalk)

func _test_the_pieces_cover_the_body(t: TestRunner, id: String, street_runs_up: bool, far_sidewalk: bool) -> void:
	var at_first := _on_the_road(street_runs_up, far_sidewalk)
	var row := Shipped.rows().by_id(id).on_the_street_at(at_first)
	var street := row.lattice().streets(street_runs_up)
	var stance := BodyStance.by_the_lattice(row, at_first,
			Vector2.DOWN if street_runs_up else Vector2.RIGHT)
	var what := "%s on a street running %s, from its %s sidewalk" % [id, "up" if street_runs_up else "across",
			"far" if far_sidewalk else "near"]
	var middle := stance.center()
	var body := stance.pieces()[0]
	var its_middle := body.center().x - middle.x if street_runs_up else body.center().y - middle.y
	var from := its_middle - body.ground_shape().reach()
	var to := its_middle + body.ground_shape().reach()
	var at := from
	var meets := true
	var on_its_own_part := true
	var road := 0
	var signed := false
	for laid in RoadblockPieces.on(stance):
		meets = meets and is_equal_approx(laid.along() - laid.length() * 0.5, at)
		at = laid.along() + laid.length() * 0.5
		var into := street.into_px((middle.x if street_runs_up else middle.y) + laid.along())
		match laid.piece():
			BarrierKit.Piece.ROAD, BarrierKit.Piece.ROAD_OPEN:
				road += 1
				signed = laid.piece() == BarrierKit.Piece.ROAD
				on_its_own_part = on_its_own_part and is_equal_approx(into, street.width_px() * 0.5)
			BarrierKit.Piece.SIDEWALK:
				on_its_own_part = on_its_own_part and into < street.sidewalk_px()
			BarrierKit.Piece.SIDEWALK_BEYOND:
				on_its_own_part = on_its_own_part and into > street.width_px() - street.sidewalk_px()
	t.check(meets and is_equal_approx(at, to), "%s: the pieces lie end to end from one end of its body to the other (%.0f of %.0f..%.0f)"
			% [what, at, from, to])
	t.check(road == 1 and on_its_own_part, "%s: one lies on the road and the others each on its own sidewalk" % what)
	t.check(signed == (id == "closing_roadblock"),
			"%s: the sign of a shut street stands where the whole street is shut and nowhere else" % what)

## The middle of the tile of a street's road beside its upper or left curb, or beside the far one, away from every crossing:
## where a roadblock is placed.
func _on_the_road(street_runs_up: bool, far: bool) -> Vector2:
	var lattice := Lattices.game()
	var street := lattice.streets(street_runs_up)
	for x in range(20, 60):
		for y in range(20, 60):
			var offsets := lattice.offsets_at(Vector2i(x, y))
			var across := offsets.x if street_runs_up else offsets.y
			var along := offsets.y if street_runs_up else offsets.x
			if along < 0 and across == (street.road_end() - 1 if far else street.road_start()):
				return lattice.grid().middle_of(Vector2i(x, y))
	return Vector2.INF
