extends RefCounted
## Measurement probe: **what each body that stands on a sidewalk leaves free on either side of it**, and what the
## rules make of its row. Not a suite: it prints rather than asserting, and runs only by name:
##
##     tools/test.sh probes/sidewalk_room.gd
##
## Every catalogue row that stands still on a sidewalk with a solid body, and each row a soft seal puts there, is built
## on each sidewalk of a street running up the screen and of one running across it, on the game's streets and on the
## ones the player chose (`Lattices.the_players_streets()`), the catalogue drafted for those streets, and stood as the
## game stands it (`BodyStance.of_plan()`). Printed per row: the px free toward the low edge of the screen (up the
## screen, or left) and toward the high one (down, or right), the role of the row and whether its line reach alone
## covers the far lane. `SW lattice street sidewalk row low high role`.
## A negative number is how far the body reaches over the curb or into the building.

func run(t: TestRunner) -> void:
	_print_rows("game", Lattices.game())
	_print_rows("players", Lattices.the_players_streets())
	t.check(true, "sidewalk room probe ran")

func _print_rows(name: String, lattice: StreetLattice) -> void:
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	var map := SpanningStreets.map_of(lattice)
	var sealed := {}
	for candidate in SealPlanner.candidates():
		if candidate.strength == SealPlanner.Strength.SOFT:
			for id in candidate.def_ids:
				sealed[id] = true
	for row in CatalogueRows.of(rows):
		if row.moves() or not row.has_a_body() or row.spans_the_street():
			continue
		if not row.stands_on(GameEnums.TileType.SIDEWALK) and not sealed.has(row.id()):
			continue
		for horizontal: bool in [false, true]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			for high: bool in [false, true]:
				print("SW %s %s %s %s" % [name, "across" if horizontal else "up",
						("south" if high else "north") if horizontal else ("east" if high else "west"),
						_room(map, segment, row, high)])
		print("SR %s %s lane %s half %.0f role %s line %.1f far-lane %s" % [name, row.id(),
				EventDef.Pavement.keys()[row.sidewalk_lane()], row.obstructs_within(),
				GameEnums.BlockerRole.keys()[EventScheduler.role_for(row, row.own_first_day())], row.line_reach(),
				row.reaches_the_far_lane()])

func _room(map: CityMap, segment: StreetNetwork.Segment, row: EventDef, high: bool) -> String:
	var street := segment.section()
	var offsets: Array[int] = []
	var frontage := street.width() - 1 if high else 0
	var curb := street.curb_lanes()[1 if high else 0]
	offsets.append(frontage if row.sidewalk_lane() == EventDef.Pavement.AGAINST_THE_BUILDING else curb)
	var rect := segment.tile_rect()
	var middle := rect.position + rect.size / 2
	var tile := Vector2i(middle.x, rect.position.y + offsets[0]) if segment.horizontal \
			else Vector2i(rect.position.x + offsets[0], middle.y)
	var plans: Array[EventPlan] = [EventPlan.new(row, map.tile_to_world(tile))]
	var low_edge := street.px_of(street.road_end()) if high else 0.0
	var low := INF
	var far := INF
	for piece in SpanningStreets.pieces_of(map, segment, plans):
		low = minf(low, piece.x - piece.y - low_edge)
		far = minf(far, low_edge + street.sidewalk_px() - piece.x - piece.y)
	return "%s %.1f %.1f" % [row.id(), low, far]
