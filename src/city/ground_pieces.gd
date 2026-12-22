class_name GroundPieces
extends RefCounted
## **What a ground source is on the ground**: the floor its tile is paved with, and how its own picture is laid into the
## tile's rectangle. A tile of a block is 32 by 32 px and a street's tile is wider or deeper across its street, so each kind
## says what it does with the room:
##
## - a **floor** (paving, asphalt, an alley, a plaza) repeats, laid by its place in the city and cut at the tile's
##   rectangle, so it runs on over a tile's line with no seam. **Every source of a street, an alley and her doorstep is
##   its floor alone here**: what lies on it, a curb, a line, a crossing or a crack, is `GroundPaving`'s;
## - an **edge** (the sea wall, the fence round the city) is 32 px across, flush with the side of the rectangle its
##   line is on, and runs along that side as a floor does; the rest of the rectangle is the floor it lies beside;
## - a **mark** (a tile of grass with its own clumps) is one tile's picture, laid unscaled on the middle of the
##   rectangle over its floor.
##
## Nothing is stretched. **Every source the ground lays has a row here**: one without is an engine error where it is laid
## (`SceneryRegion.lay()`). Data only: it names sources and sides.

## What a source is laid as.
enum Kind { FLOOR, EDGE, MARK }

## Each source's kind and the floor under it, then for an edge the side of its tile the line is on, as the unit step
## outward.
const _ROWS := {
	GroundTiles.ROAD: [Kind.FLOOR, GroundTiles.ROAD], GroundTiles.ROAD_MAIN: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_LINE_N: [Kind.FLOOR, GroundTiles.ROAD], GroundTiles.ROAD_LINE_S: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_LINE_E: [Kind.FLOOR, GroundTiles.ROAD], GroundTiles.ROAD_LINE_W: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_MAIN_LINE_N: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_MAIN_LINE_S: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_MAIN_LINE_E: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_MAIN_LINE_W: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_MIDDLE_UP: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_MIDDLE_ACROSS: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_MAIN_MIDDLE_UP: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_MAIN_MIDDLE_ACROSS: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.CROSSING_V: [Kind.FLOOR, GroundTiles.ROAD], GroundTiles.CROSSING_H: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.CROSSING_MAIN_N: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.CROSSING_MAIN_S: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.CROSSING_MAIN_E: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.CROSSING_MAIN_W: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_HAIRLINE_A: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_HAIRLINE_B: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_CRACKED_A: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_CRACKED_B: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_BROKEN_A: [Kind.FLOOR, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_BROKEN_B: [Kind.FLOOR, GroundTiles.ROAD],

	GroundTiles.SIDEWALK: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_N: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_S: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_E: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_W: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_MAIN_N: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_MAIN_S: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_MAIN_E: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_MAIN_W: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_HAIRLINE_A: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_HAIRLINE_B: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_CRACKED_A: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_CRACKED_B: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_BROKEN_A: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_BROKEN_B: [Kind.FLOOR, GroundTiles.SIDEWALK],
	# A route kerb's tinted twin lies as the kerb it tints.
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_N]: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_S]: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_E]: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_W]: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_N]: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_S]: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_E]: [Kind.FLOOR, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_W]: [Kind.FLOOR, GroundTiles.SIDEWALK],

	GroundTiles.ALLEY: [Kind.FLOOR, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_HAIRLINE_A: [Kind.FLOOR, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_HAIRLINE_B: [Kind.FLOOR, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_CRACKED_A: [Kind.FLOOR, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_CRACKED_B: [Kind.FLOOR, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_BROKEN_A: [Kind.FLOOR, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_BROKEN_B: [Kind.FLOOR, GroundTiles.ALLEY],

	GroundTiles.PRECINCT: [Kind.FLOOR, GroundTiles.PRECINCT],
	GroundTiles.PLAZA: [Kind.FLOOR, GroundTiles.PLAZA],
	GroundTiles.QUIET_SQUARE: [Kind.FLOOR, GroundTiles.QUIET_SQUARE],
	GroundTiles.COURTYARD: [Kind.FLOOR, GroundTiles.COURTYARD],
	GroundTiles.SAND: [Kind.FLOOR, GroundTiles.SAND],
	GroundTiles.SPOILED: [Kind.FLOOR, GroundTiles.SPOILED],
	GroundTiles.MOUNTAIN: [Kind.FLOOR, GroundTiles.MOUNTAIN],
	GroundTiles.SCREE: [Kind.FLOOR, GroundTiles.SCREE],
	# Her steps are one picture on the sidewalk's paving (`GroundPaving`).
	GroundTiles.STOOP: [Kind.FLOOR, GroundTiles.SIDEWALK],

	# The sea wall's foot is where the water begins, and north of its coping is the promenade; the fence's rail
	# keeps its place across its column, with the country's grass beside it.
	GroundTiles.BULKHEAD: [Kind.EDGE, GroundTiles.PRECINCT, Vector2i.DOWN],
	GroundTiles.FENCE: [Kind.EDGE, GroundTiles.GRASS, Vector2i.LEFT],

	# Each tile of grass has clumps of its own, whole inside their tile, over the plain grass that is its source's
	# first cell: laid by its place in the world, a clump would be cut in two wherever a tile starts off the 32 px.
	GroundTiles.GRASS: [Kind.MARK, GroundTiles.GRASS], GroundTiles.FOREST: [Kind.MARK, GroundTiles.FOREST],
}

## Whether `source` has a row: one that has none cannot be laid.
static func has_row(source: int) -> bool:
	return _ROWS.has(source)

## What `source`, which has a row, is laid as.
static func kind_of(source: int) -> Kind:
	return _ROWS[source][0]

## The floor `source` is, or lies on.
static func floor_under(source: int) -> int:
	return _ROWS[source][1]

## The side of its tile an edge source's line is on, as the unit step outward.
static func line_side(source: int) -> Vector2i:
	return _ROWS[source][2]
