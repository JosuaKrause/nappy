class_name GroundPieces
extends RefCounted
## **How a ground source's picture is laid into a tile's rectangle**, which is the one thing about a source
## that is not the picture itself. A tile of a block is 32 by 32 px, and the picture fills it; a street's tile is
## as long as that along its street and wider or deeper across it, so each kind of picture says what it does with
## the room:
##
## - a **floor** (paving, asphalt, an alley, a plaza, a zebra's stripes) repeats, laid by its place in the world
##   and cut at the tile's rectangle, so it runs on over a tile's line with no seam;
## - an **edge** (a curbstone, half a road's center line, a dotted line of the main road's crossing) is 32 px
##   across, flush with the side of the rectangle its band's line is on, and runs along that side by its place in
##   the world as a floor does, so a line of dashes runs on from tile to tile; the rest of the rectangle is the
##   floor it lies beside;
## - a **middle** is a road's whole center line down the middle of one tile, the road's middle tile where it has
##   an odd number of them: the two halves of the line, each an edge of its half of the rectangle;
## - a **mark** (a crack, a tile of grass with its own clumps) is one tile's picture, laid unscaled on the middle
##   of the rectangle over its floor.
##
## Where the rectangle is the picture's own size every kind but the middle is the picture in the rectangle, which
## is every tile of a block. Nothing is stretched. **Every source the ground lays has a row here**: one without is
## an engine error where it is laid (`SceneryRegion.lay()`) and is never taken for a floor, since on a tile of
## 32 px the two look alike. Data only: it names sources and sides.

## What a source is laid as.
enum Kind { FLOOR, EDGE, MIDDLE, MARK }

## Each source's kind, then for an edge the side of its tile the line is on, as the unit step outward
## (`Vector2i.UP` for the north side), and the floor it lies beside; for a middle the source of the half west or
## north of the road's middle and that of the half east or south of it; for a mark the floor it lies on.
const _ROWS := {
	GroundTiles.ROAD: [Kind.FLOOR], GroundTiles.ROAD_MAIN: [Kind.FLOOR],
	GroundTiles.CROSSING_V: [Kind.FLOOR], GroundTiles.CROSSING_H: [Kind.FLOOR],
	GroundTiles.SIDEWALK: [Kind.FLOOR], GroundTiles.PRECINCT: [Kind.FLOOR],
	GroundTiles.SAND: [Kind.FLOOR], GroundTiles.ALLEY: [Kind.FLOOR], GroundTiles.PLAZA: [Kind.FLOOR],
	GroundTiles.STOOP: [Kind.FLOOR], GroundTiles.QUIET_SQUARE: [Kind.FLOOR],
	GroundTiles.COURTYARD: [Kind.FLOOR], GroundTiles.SPOILED: [Kind.FLOOR],
	GroundTiles.MOUNTAIN: [Kind.FLOOR], GroundTiles.SCREE: [Kind.FLOOR],

	GroundTiles.SIDEWALK_KERB_N: [Kind.EDGE, Vector2i.UP, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_S: [Kind.EDGE, Vector2i.DOWN, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_E: [Kind.EDGE, Vector2i.RIGHT, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_W: [Kind.EDGE, Vector2i.LEFT, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_MAIN_N: [Kind.EDGE, Vector2i.UP, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_MAIN_S: [Kind.EDGE, Vector2i.DOWN, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_MAIN_E: [Kind.EDGE, Vector2i.RIGHT, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_KERB_MAIN_W: [Kind.EDGE, Vector2i.LEFT, GroundTiles.SIDEWALK],
	# A route kerb's tinted twin lies as the kerb it tints.
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_N]: [Kind.EDGE, Vector2i.UP, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_S]: [Kind.EDGE, Vector2i.DOWN, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_E]: [Kind.EDGE, Vector2i.RIGHT, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_W]: [Kind.EDGE, Vector2i.LEFT, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_N]: [Kind.EDGE, Vector2i.UP, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_S]: [Kind.EDGE, Vector2i.DOWN, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_E]: [Kind.EDGE, Vector2i.RIGHT, GroundTiles.SIDEWALK],
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_W]: [Kind.EDGE, Vector2i.LEFT, GroundTiles.SIDEWALK],
	GroundTiles.ROAD_LINE_N: [Kind.EDGE, Vector2i.UP, GroundTiles.ROAD],
	GroundTiles.ROAD_LINE_S: [Kind.EDGE, Vector2i.DOWN, GroundTiles.ROAD],
	GroundTiles.ROAD_LINE_E: [Kind.EDGE, Vector2i.RIGHT, GroundTiles.ROAD],
	GroundTiles.ROAD_LINE_W: [Kind.EDGE, Vector2i.LEFT, GroundTiles.ROAD],
	GroundTiles.ROAD_MAIN_LINE_N: [Kind.EDGE, Vector2i.UP, GroundTiles.ROAD_MAIN],
	GroundTiles.ROAD_MAIN_LINE_S: [Kind.EDGE, Vector2i.DOWN, GroundTiles.ROAD_MAIN],
	GroundTiles.ROAD_MAIN_LINE_E: [Kind.EDGE, Vector2i.RIGHT, GroundTiles.ROAD_MAIN],
	GroundTiles.ROAD_MAIN_LINE_W: [Kind.EDGE, Vector2i.LEFT, GroundTiles.ROAD_MAIN],
	GroundTiles.CROSSING_MAIN_N: [Kind.EDGE, Vector2i.UP, GroundTiles.ROAD_MAIN],
	GroundTiles.CROSSING_MAIN_S: [Kind.EDGE, Vector2i.DOWN, GroundTiles.ROAD_MAIN],
	GroundTiles.CROSSING_MAIN_E: [Kind.EDGE, Vector2i.RIGHT, GroundTiles.ROAD_MAIN],
	GroundTiles.CROSSING_MAIN_W: [Kind.EDGE, Vector2i.LEFT, GroundTiles.ROAD_MAIN],
	# The sea wall's foot is where the water begins, and north of its coping is the promenade; the fence's rail
	# keeps its place across its column, with the country's grass beside it.
	GroundTiles.BULKHEAD: [Kind.EDGE, Vector2i.DOWN, GroundTiles.PRECINCT],
	GroundTiles.FENCE: [Kind.EDGE, Vector2i.LEFT, GroundTiles.GRASS],

	GroundTiles.ROAD_MIDDLE_UP: [Kind.MIDDLE, GroundTiles.ROAD_LINE_E, GroundTiles.ROAD_LINE_W],
	GroundTiles.ROAD_MIDDLE_ACROSS: [Kind.MIDDLE, GroundTiles.ROAD_LINE_S, GroundTiles.ROAD_LINE_N],
	GroundTiles.ROAD_MAIN_MIDDLE_UP: [Kind.MIDDLE, GroundTiles.ROAD_MAIN_LINE_E, GroundTiles.ROAD_MAIN_LINE_W],
	GroundTiles.ROAD_MAIN_MIDDLE_ACROSS: [Kind.MIDDLE, GroundTiles.ROAD_MAIN_LINE_S, GroundTiles.ROAD_MAIN_LINE_N],

	# Each tile of grass has clumps of its own, whole inside their tile, over the plain grass that is its source's
	# first cell: laid by its place in the world, a clump would be cut in two wherever a tile starts off the 32 px.
	GroundTiles.GRASS: [Kind.MARK, GroundTiles.GRASS], GroundTiles.FOREST: [Kind.MARK, GroundTiles.FOREST],
	GroundTiles.ROAD_CRACKED_HAIRLINE_A: [Kind.MARK, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_HAIRLINE_B: [Kind.MARK, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_CRACKED_A: [Kind.MARK, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_CRACKED_B: [Kind.MARK, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_BROKEN_A: [Kind.MARK, GroundTiles.ROAD],
	GroundTiles.ROAD_CRACKED_BROKEN_B: [Kind.MARK, GroundTiles.ROAD],
	GroundTiles.SIDEWALK_CRACKED_HAIRLINE_A: [Kind.MARK, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_HAIRLINE_B: [Kind.MARK, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_CRACKED_A: [Kind.MARK, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_CRACKED_B: [Kind.MARK, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_BROKEN_A: [Kind.MARK, GroundTiles.SIDEWALK],
	GroundTiles.SIDEWALK_CRACKED_BROKEN_B: [Kind.MARK, GroundTiles.SIDEWALK],
	GroundTiles.ALLEY_CRACKED_HAIRLINE_A: [Kind.MARK, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_HAIRLINE_B: [Kind.MARK, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_CRACKED_A: [Kind.MARK, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_CRACKED_B: [Kind.MARK, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_BROKEN_A: [Kind.MARK, GroundTiles.ALLEY],
	GroundTiles.ALLEY_CRACKED_BROKEN_B: [Kind.MARK, GroundTiles.ALLEY],
}

## **A zebra's stripes begin where its road begins**, so a crossing's floor repeats from its road's edge and not from
## the world's: the axis its stripes repeat along, `Vector2i(1, 0)` over a street running up (the road's edge is a
## column), `Vector2i(0, 1)` over one running across (a row), and zero for every other source, which repeats from
## the world's corner. Laid from the world's, a road whose edge is not on the picture's repeat starts on a sliver of
## a stripe and ends on a cut one.
static func repeats_from_its_road(source: int) -> Vector2i:
	if source == GroundTiles.CROSSING_V:
		return Vector2i(1, 0)
	if source == GroundTiles.CROSSING_H:
		return Vector2i(0, 1)
	return Vector2i.ZERO

## **The slabs of a sidewalk and of an alley repeat from where their row of the city begins**, so a kerbstone, a
## cracked slab and the paving beside them are cut from one pattern: whether `source` is laid of them. Laid from
## the world's corner, a sidewalk whose curb is off the picture's repeat has its kerb's slabs and its paving's
## part along it, and a block's cracked slabs stand half a picture off the ones round them.
static func is_laid_in_slabs(source: int) -> bool:
	if not has_row(source):
		return false
	var floor_of := source
	if kind_of(source) == Kind.EDGE or kind_of(source) == Kind.MARK:
		floor_of = floor_under(source)
	return floor_of == GroundTiles.SIDEWALK or floor_of == GroundTiles.ALLEY

## How far apart along a course the joints of `source`'s slabs are, in px, for a source laid in them: a cracked
## slab's picture lines up with the paving under it at every such step. A sidewalk's are half its picture
## (`sidewalk.svg`), an alley's the whole of it (`alley.svg`).
static func slab_width(source: int) -> float:
	var floor_of := source if kind_of(source) == Kind.FLOOR else floor_under(source)
	return 16.0 if floor_of == GroundTiles.SIDEWALK else 32.0

## Whether `source` has a row: one that has none cannot be laid.
static func has_row(source: int) -> bool:
	return _ROWS.has(source)

## What `source`, which has a row, is laid as.
static func kind_of(source: int) -> Kind:
	return _ROWS[source][0]

## The side of its tile an edge source's line is on, as the unit step outward.
static func line_side(source: int) -> Vector2i:
	return _ROWS[source][1]

## The floor an edge or a mark lies on.
static func floor_under(source: int) -> int:
	return _ROWS[source][-1]

## The two halves of a middle's line as edge sources: the one west or north of the road's middle, whose line is
## on its far side, and the one east or south of it.
static func halves_of(source: int) -> Array[int]:
	return [_ROWS[source][1], _ROWS[source][2]]
