class_name GroundPieces
extends RefCounted
## **How a ground source's picture is laid into a tile's rectangle**, which is the one thing about a source
## that is not the picture itself. A tile of a block is 32 by 32 px, and the picture fills it; a street's tile is
## as long as that along its street and wider or deeper across it, so each kind of picture says what it does with
## the room:
##
## - a **floor** (paving, asphalt, an alley, grass, a plaza) repeats, laid by its place in the world and cut at
##   the tile's rectangle, so it runs on over a tile's line with no seam;
## - an **edge** (a curbstone, a road's centre line, the dotted lines of the main road's crossing) is 32 px
##   across, flush with the side of the rectangle its band's line is on, and the rest of the rectangle is the
##   floor it lies beside;
## - a **mark** (a crack) is one tile's picture, laid unscaled on the middle of the rectangle over the floor it
##   marks.
##
## Where the rectangle is the picture's own size every kind is the picture in the rectangle, which is every tile
## of a block. Nothing is stretched. Data only: it names sources and sides.

## What a source is laid as.
enum Kind { FLOOR, EDGE, MARK }

## The side of its tile each edge source's line is on, as the unit step outward: `Vector2i.UP` for the north side.
const _LINE_SIDE := {
	GroundTiles.SIDEWALK_KERB_N: Vector2i.UP, GroundTiles.SIDEWALK_KERB_S: Vector2i.DOWN,
	GroundTiles.SIDEWALK_KERB_E: Vector2i.RIGHT, GroundTiles.SIDEWALK_KERB_W: Vector2i.LEFT,
	GroundTiles.SIDEWALK_KERB_MAIN_N: Vector2i.UP, GroundTiles.SIDEWALK_KERB_MAIN_S: Vector2i.DOWN,
	GroundTiles.SIDEWALK_KERB_MAIN_E: Vector2i.RIGHT, GroundTiles.SIDEWALK_KERB_MAIN_W: Vector2i.LEFT,
	GroundTiles.ROAD_LINE_N: Vector2i.UP, GroundTiles.ROAD_LINE_S: Vector2i.DOWN,
	GroundTiles.ROAD_LINE_E: Vector2i.RIGHT, GroundTiles.ROAD_LINE_W: Vector2i.LEFT,
	GroundTiles.ROAD_MAIN_LINE_N: Vector2i.UP, GroundTiles.ROAD_MAIN_LINE_S: Vector2i.DOWN,
	GroundTiles.ROAD_MAIN_LINE_E: Vector2i.RIGHT, GroundTiles.ROAD_MAIN_LINE_W: Vector2i.LEFT,
	GroundTiles.CROSSING_MAIN_N: Vector2i.UP, GroundTiles.CROSSING_MAIN_S: Vector2i.DOWN,
	GroundTiles.CROSSING_MAIN_E: Vector2i.RIGHT, GroundTiles.CROSSING_MAIN_W: Vector2i.LEFT,
	# A route kerb's tinted twin lies as the kerb it tints.
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_N]: Vector2i.UP,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_S]: Vector2i.DOWN,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_E]: Vector2i.RIGHT,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_W]: Vector2i.LEFT,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_N]: Vector2i.UP,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_S]: Vector2i.DOWN,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_E]: Vector2i.RIGHT,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_W]: Vector2i.LEFT,
}

## The floor each edge source lies beside.
const _FLOOR_OF_EDGE := {
	GroundTiles.SIDEWALK_KERB_N: GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_S: GroundTiles.SIDEWALK,
	GroundTiles.SIDEWALK_KERB_E: GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_W: GroundTiles.SIDEWALK,
	GroundTiles.SIDEWALK_KERB_MAIN_N: GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_MAIN_S: GroundTiles.SIDEWALK,
	GroundTiles.SIDEWALK_KERB_MAIN_E: GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_MAIN_W: GroundTiles.SIDEWALK,
	GroundTiles.ROAD_LINE_N: GroundTiles.ROAD, GroundTiles.ROAD_LINE_S: GroundTiles.ROAD,
	GroundTiles.ROAD_LINE_E: GroundTiles.ROAD, GroundTiles.ROAD_LINE_W: GroundTiles.ROAD,
	GroundTiles.ROAD_MAIN_LINE_N: GroundTiles.ROAD_MAIN, GroundTiles.ROAD_MAIN_LINE_S: GroundTiles.ROAD_MAIN,
	GroundTiles.ROAD_MAIN_LINE_E: GroundTiles.ROAD_MAIN, GroundTiles.ROAD_MAIN_LINE_W: GroundTiles.ROAD_MAIN,
	GroundTiles.CROSSING_MAIN_N: GroundTiles.ROAD_MAIN, GroundTiles.CROSSING_MAIN_S: GroundTiles.ROAD_MAIN,
	GroundTiles.CROSSING_MAIN_E: GroundTiles.ROAD_MAIN, GroundTiles.CROSSING_MAIN_W: GroundTiles.ROAD_MAIN,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_N]: GroundTiles.SIDEWALK,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_S]: GroundTiles.SIDEWALK,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_E]: GroundTiles.SIDEWALK,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_W]: GroundTiles.SIDEWALK,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_N]: GroundTiles.SIDEWALK,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_S]: GroundTiles.SIDEWALK,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_E]: GroundTiles.SIDEWALK,
	GroundTiles.ROUTE_KERB_TWIN[GroundTiles.SIDEWALK_KERB_MAIN_W]: GroundTiles.SIDEWALK,
}

## The first and last source of each surface's six cracks (two patterns at each of three levels).
const _ROAD_CRACKS := [GroundTiles.ROAD_CRACKED_HAIRLINE_A, GroundTiles.ROAD_CRACKED_BROKEN_B]
const _SIDEWALK_CRACKS := [GroundTiles.SIDEWALK_CRACKED_HAIRLINE_A, GroundTiles.SIDEWALK_CRACKED_BROKEN_B]
const _ALLEY_CRACKS := [GroundTiles.ALLEY_CRACKED_HAIRLINE_A, GroundTiles.ALLEY_CRACKED_BROKEN_B]

## What `source` is laid as: an edge if it carries a line, a mark if it is a crack, a floor otherwise.
static func kind_of(source: int) -> Kind:
	if _LINE_SIDE.has(source):
		return Kind.EDGE
	if floor_under(source) >= 0:
		return Kind.MARK
	return Kind.FLOOR

## The side of its tile an edge source's line is on, as the unit step outward.
static func line_side(source: int) -> Vector2i:
	return _LINE_SIDE.get(source, Vector2i.ZERO)

## The floor an edge or a mark lies on, or -1 for a source that is a floor itself.
static func floor_under(source: int) -> int:
	if _FLOOR_OF_EDGE.has(source):
		return _FLOOR_OF_EDGE[source]
	if _in(source, _ROAD_CRACKS):
		return GroundTiles.ROAD
	if _in(source, _SIDEWALK_CRACKS):
		return GroundTiles.SIDEWALK
	if _in(source, _ALLEY_CRACKS):
		return GroundTiles.ALLEY
	return -1

static func _in(source: int, span: Array) -> bool:
	return source >= (span[0] as int) and source <= (span[1] as int)
