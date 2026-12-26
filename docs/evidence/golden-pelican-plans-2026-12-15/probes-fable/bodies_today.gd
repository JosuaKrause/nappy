extends RefCounted
## Probe for the real-size-streets design (not a suite, prints only): every catalogue row with a
## solid body, the shape it blocks with today, where its pavement side stands it across a sidewalk
## of 64, and the gap it leaves toward the curb and toward the house on a street running across
## the screen (EW) and on one running up (NS). She needs 28 (2 * Tuning.PLAYER_BODY_RADIUS).
##
## Run from a scratch export of main (see README.md beside this file):
##     tools/test.sh probes_fable/bodies_today.gd | grep '^BT'

const EW := preload("res://tests/east_west_street.gd")
const NS := preload("res://tests/north_south_street.gd")

func run(t: TestRunner) -> void:
	var band := float(Tuning.SIDEWALK_WIDTH * Tuning.TILE_SIZE)
	var rows := Shipped.rows().all()
	var extra: Array[EventDef] = [Shipped.rows().escape_roadblock(), Shipped.rows().escape_van(),
			Shipped.rows().mast(), Shipped.rows().building_fire()]
	for def in extra:
		if def != null and not rows.has(def):
			rows.append(def)
	print("BT id | look | shape | reach | lies | side | ground | spans | drives | role | EW curb/house | NS curb/house")
	for def in rows:
		if not def.has_a_body() or def.ground_shape() == null:
			continue
		var shape := def.ground_shape()
		var kind := "point r%.0f" % shape.rounding_radius()
		if shape.is_rect():
			kind = "rect"
		elif shape.is_segment():
			kind = "segment %.0f+r%.0f" % [shape.spine_half_length(), shape.rounding_radius()]
		var side: int = def.sidewalk_lane()
		var pos := band * 0.5
		if side == EventDef.Pavement.AT_THE_KERB:
			pos = Tuning.TILE_SIZE * 0.5
		elif side == EventDef.Pavement.AGAINST_THE_BUILDING:
			pos = band - Tuning.TILE_SIZE * 0.5
		var gaps: Array[String] = []
		for vertical_street: bool in [false, true]:
			var map: WorldMap = NS.new() if vertical_street else EW.new()
			var facing := Vector2.DOWN if vertical_street else Vector2.RIGHT
			var stance := BodyStance.of(map, def, Vector2(1000, 1000), facing)
			var across := Vector2.RIGHT if vertical_street else Vector2.DOWN
			var low := INF
			var high := -INF
			for piece in stance.pieces():
				var s := piece.ground_shape()
				var half := absf(piece.axis().normalized().dot(across)) * s.spine_half_length() \
						+ s.rounding_radius()
				var off := (piece.center() - stance.center()).dot(across)
				low = minf(low, off - half)
				high = maxf(high, off + half)
			if low == INF:
				gaps.append("no pieces")
			else:
				gaps.append("%.0f/%.0f (covers %.0f)" % [pos + low, band - (pos + high), high - low])
		print("BT %s | %s | %s | %.0f | %s | %s | %s | %s | %s | %s | %s | %s" % [def.id(),
				EventDef.Look.keys()[def.picture()], kind, def.obstructs_within(),
				BodySpec.Lie.keys()[def.body().lies()], EventDef.Pavement.keys()[side],
				str(def.ground_kinds()), def.spans_the_street(), def.drives(),
				GameEnums.BlockerRole.keys()[EventScheduler.role_for(def)], gaps[0], gaps[1]])
	t.check(true, "printed")
