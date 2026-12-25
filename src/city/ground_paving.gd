class_name GroundPaving
extends RefCounted
## **What lies on the ground's floors, and where**: curbs and gutters, a road's line, crossings with the bars before them,
## a block's rounded corners, covers and patches, cracks, an alley's gutter and stones, her steps, and a park's paths.
##
## Each of them is a `Lying`: a picture of the family (`GroundKit`), the px of the city it fills, where its repeats start,
## and the floor it lies on. They are worked out for a whole junction, a whole street beside a block, a whole park or alley, from
## the px the street's section gives (`StreetSection`), never from a tile's own size, so a street of any width is laid
## by the same rules; a tile then draws the part of each that is over it (`lay_on()`), which keeps a region of the
## ground independent of the next one. **A thing shows only on tiles paved with its floor**, so where the map has a
## precinct, a park or a sidewalk instead of the street, nothing of the street is laid on it.
##
## One is made for each painting of the city, and keeps what it worked out. It reads the map and changes nothing.

## A block's corner, a crossing and an alley's things as the models have them, in px.
const CORNER := Vector2(80.0, 72.0)
## How far apart the bars of a crossing are: over a street running up, over one running across, and the dots of the
## main road's.
const _BARS := Vector2(24.0, 16.0)
const _DOTS := 16.0
## How deep a strip along a curb is, a road's line and an alley's gutter, and the stones at an alley's mouth.
const _STRIP := 8.0
const _LINE := 12.0
const _MOUTH := 10.0
## How much shorter than its place a bar before a crossing may be, in px, before a second picture is laid.
const _SLACK := 2.0
const _PATH := Vector2(40.0, 42.0)
## How far past the round place's rim the picture of an opening reaches.
const _WIDENS := 12.0
const _LAWN_STONE := 6.0
## How wide the concrete round a playground is, a rubber tile's size, and how many of those there are to a lighter one.
const _PLAY_EDGE := 5.0
const _RUBBER := Vector2(16.0, 32.0 / 3.0)
const _TILES_TO_A_LIGHT_ONE := 18.0
const _SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## The step what lies along a street here and there is placed by.
const _STEP := 32.0
## The joints the sidewalk's slabs repeat by: a slab's width, and two courses of them.
const _SLABS := Vector2(32.0, 40.0)
const _HARM := {
	GroundTiles.ROAD_CRACKED_HAIRLINE_A: "hairline", GroundTiles.ROAD_CRACKED_HAIRLINE_B: "hairline",
	GroundTiles.ROAD_CRACKED_CRACKED_A: "cracked", GroundTiles.ROAD_CRACKED_CRACKED_B: "cracked",
	GroundTiles.ROAD_CRACKED_BROKEN_A: "broken", GroundTiles.ROAD_CRACKED_BROKEN_B: "broken",
	GroundTiles.SIDEWALK_CRACKED_HAIRLINE_A: "hairline", GroundTiles.SIDEWALK_CRACKED_HAIRLINE_B: "hairline",
	GroundTiles.SIDEWALK_CRACKED_CRACKED_A: "cracked", GroundTiles.SIDEWALK_CRACKED_CRACKED_B: "cracked",
	GroundTiles.SIDEWALK_CRACKED_BROKEN_A: "broken", GroundTiles.SIDEWALK_CRACKED_BROKEN_B: "broken",
	GroundTiles.ALLEY_CRACKED_HAIRLINE_A: "hairline", GroundTiles.ALLEY_CRACKED_HAIRLINE_B: "hairline",
	GroundTiles.ALLEY_CRACKED_CRACKED_A: "cracked", GroundTiles.ALLEY_CRACKED_CRACKED_B: "cracked",
	GroundTiles.ALLEY_CRACKED_BROKEN_A: "broken", GroundTiles.ALLEY_CRACKED_BROKEN_B: "broken",
}
const _LETTERS: Array[String] = ["a", "b", "c", "d", "e", "f"]

## How high the picture of the mountainside is, its foot at the map's north edge, and half of the width it comes round
## in, counted from the tunnel's middle: the tunnel's front has the same mountain round it (`CityEdge`).
const MOUNTAIN_HIGH_PX := 384.0
const _MOUNTAIN_HALF_PX := 320.0

## One thing that lies on a floor.
class Lying extends RefCounted:
	var _picture: StringName
	var _rect: Rect2
	var _anchor: Vector2
	var _floor: int

	func _init(picture: StringName, rect: Rect2, anchor: Vector2, on: int) -> void:
		_picture = picture
		_rect = rect
		_anchor = anchor
		_floor = on

	## The part of `rect` it fills, empty where it does not reach there.
	func over(rect: Rect2) -> Rect2:
		return _rect.intersection(rect)

	## Whether it lies on the floor of source `on`.
	func is_on(on: int) -> bool:
		return _floor == on

	## Its picture's name.
	func picture() -> StringName:
		return _picture

	## Where its repeats start.
	func anchor() -> Vector2:
		return _anchor

var _map: CityMap
var _lattice: StreetLattice
var _up: StreetSection
var _across: StreetSection
## What lies in each park of today's city, by the block its lot is anchored at. **Worked out when this is made**, at dawn,
## since a region of the ground is prepared in play, within a small part of a frame.
var _parks: Dictionary = {}
## What lies on each playground's floor, by the same block, and where that floor begins.
var _playgrounds: Dictionary[Vector2i, Array] = {}
var _play_corners: Dictionary[Vector2i, Vector2] = {}
## What was worked out so far, by junction, and by the street running up and the street running across beside a block.
var _junctions: Dictionary = {}
var _streets_up: Dictionary = {}
var _streets_across: Dictionary = {}

func _init(map: CityMap) -> void:
	_map = map
	_lattice = map.lattice()
	_up = _lattice.up()
	_across = _lattice.across()
	for block: Vector2i in _map.blocks_with_plans():
		var layout := _map.layout_of(block)
		if layout != null and layout.has_open_ground() and _has_grass(layout.open_ground()):
			_parks[block] = _park(block, layout)
		if layout != null and layout.has_playground():
			var ground := _map.tile_rect_to_world(layout.playground_rect())
			_playgrounds[block] = _playground(block, ground, _map.park_layout(block).laid_out())
			_play_corners[block] = ground.position

## Whether any of `tiles` is a park's grass today.
func _has_grass(tiles: Rect2i) -> bool:
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			if _map.tile_at(Vector2i(x, y)) == GameEnums.TileType.PARK:
				return true
	return false

# ------------------------------------------------------------------- what a tile gets ---

## Where the repeats of the floor under `source` start on `tile`: the city's corner for a road and a precinct, whose
## floors run on through every street; the street's own joints for a sidewalk, so a course of slabs starts at the houses'
## walls whatever a block measures; its own corner for a playground's; and the corner of its block for what else is paved
## inside one.
func floor_from(tile: Vector2i, source: int) -> Vector2:
	var paved := GroundPieces.floor_under(source)
	if paved == GroundTiles.SIDEWALK:
		return Vector2(fposmod(_up.start_px(_up.index_at(tile.x)), _SLABS.x),
				fposmod(_across.start_px(_across.index_at(tile.y)), _SLABS.y))
	if paved in [GroundTiles.ALLEY, GroundTiles.PLAZA, GroundTiles.QUIET_SQUARE, GroundTiles.COURTYARD]:
		return Vector2(_up.end_px(_up.index_at(tile.x)), _across.end_px(_across.index_at(tile.y)))
	if paved in [GroundTiles.MOUNTAIN, GroundTiles.MOUNTAIN_FOOT]:
		return Vector2(_up.middle_px(_map.main_road_corridor()) - _MOUNTAIN_HALF_PX, -MOUNTAIN_HIGH_PX)
	if paved in GroundTiles.PLAY_FLOORS:
		return _play_corners.get(_map.anchor_of(Vector2i(_up.index_at(tile.x), _across.index_at(tile.y))), Vector2.ZERO)
	return Vector2.ZERO

## Lays on `region` the part of everything that is over `tile`, whose source is `source` and whose rectangle is `rect`:
## first what the days did to it, then what lies there, in the order it is painted.
func lay_on(region: SceneryRegion, tile: Vector2i, rect: Rect2, source: int) -> void:
	var paved := GroundPieces.floor_under(source)
	if _HARM.has(source):
		var letter := _LETTERS[posmod(hash("damage:%d:%d:%d" % [_map.city_seed(), tile.x, tile.y]), _LETTERS.size())]
		_lay_part(region, _whole(StringName("%s_%s" % [_HARM[source], letter]),
				(rect.get_center() - Vector2.ONE * 16.0).floor(), paved), rect, false)
	var tinted := source in GroundTiles.ROUTE_KERB_TWIN.values()
	for lying in _lying_round(tile, rect, paved):
		if lying.is_on(paved):
			_lay_part(region, lying, rect, tinted)

func _lay_part(region: SceneryRegion, lying: Lying, rect: Rect2, tinted: bool) -> void:
	var shown := lying.over(rect)
	if shown.has_area():
		region.put(GroundKit.tinted_source_of(lying.picture()) if tinted else GroundKit.source_of(lying.picture()),
				shown, lying.anchor())

## Everything that may lie on `tile`, in the order it is painted.
func _lying_round(tile: Vector2i, rect: Rect2, paved: int) -> Array[Lying]:
	if not Rect2i(Vector2i.ZERO, _map.size_in_tiles()).has_point(tile):
		return _on_the_way_out(rect)
	var number := Vector2i(_up.index_at(tile.x), _across.index_at(tile.y))
	match paved:
		GroundTiles.GRASS:
			return _parks.get(_map.anchor_of(number), [] as Array[Lying])
		GroundTiles.PLAY_POURED, GroundTiles.PLAY_TILES:
			return _playgrounds.get(_map.anchor_of(number), [] as Array[Lying])
		GroundTiles.ALLEY:
			return _alley(tile)
	if _map.tile_at(tile) == GameEnums.TileType.HOME:
		return _her_steps()
	var in_up := _up.offset_at(tile.x) >= 0
	var in_across := _across.offset_at(tile.y) >= 0
	if in_up and in_across:
		return _kept(_junctions, number, _junction)
	if in_up:
		return _kept(_streets_up, number, _street.bind(true))
	if in_across:
		return _kept(_streets_across, number, _street.bind(false))
	return []

func _kept(held: Dictionary, number: Vector2i, made: Callable) -> Array[Lying]:
	if not held.has(number):
		held[number] = made.call(number)
	return held[number]

# ------------------------------------------------------------------------ how one lies ---

## Picture `picture` once, its north-west corner at `at`.
static func _whole(picture: StringName, at: Vector2, on: int) -> Lying:
	return Lying.new(picture, Rect2(at, GroundKit.size_of(picture)), at, on)

## Picture `picture` repeated over `rect` from its corner.
static func _strip(picture: StringName, rect: Rect2, on: int) -> Lying:
	return Lying.new(picture, rect, rect.position, on)

## The seeded lot of one place: the same every day of a run.
func _lot(what: String, number: Vector2i) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%d:%d" % [what, _map.city_seed(), number.x, number.y])
	return rng

# --------------------------------------------------------------------------- the streets ---

## The main road's line over a tile past the city's edge, where the road goes on over the bridge and into the tunnel.
func _on_the_way_out(rect: Rect2) -> Array[Lying]:
	return [_strip(&"line_main", Rect2(_up.middle_px(_map.main_road_corridor()) - _LINE * 0.5, rect.position.y,
			_LINE, rect.size.y), GroundTiles.ROAD)]

func _is_main(number: Vector2i) -> bool:
	return _map.street_kind_at(true, _lattice.box_origin(number)) == GameEnums.StreetKind.MAIN

## Whether the arm of junction `number` on `side` (a unit step outward) has a crossing.
func _has_crossing(number: Vector2i, side: Vector2i) -> bool:
	var tile := _lattice.box_origin(number)
	if side.x == 0:
		tile += Vector2i(_up.road_start(), 0 if side.y < 0 else _across.width() - 1)
	else:
		tile += Vector2i(0 if side.x < 0 else _up.width() - 1, _across.road_start())
	return _map.tile_at(tile) == GameEnums.TileType.CROSSING

## A junction: its crossings, its four corners, and the curb going on where a street would leave it and none does.
func _junction(number: Vector2i) -> Array[Lying]:
	var found: Array[Lying] = []
	var box := Rect2(_up.start_px(number.x), _across.start_px(number.y), _up.width_px(), _across.width_px())
	var road := Rect2(box.position + Vector2(_up.sidewalk_px(), _across.sidewalk_px()),
			Vector2(_up.road_px(), _across.road_px()))
	var main := _is_main(number)
	var rng := _lot("junction", number)
	if rng.randf() < 0.5:
		# On any tile of the box, so covers do not stand in a row down the city.
		var over := Vector2(_middle_of(_up, rng.randi_range(0, _up.road() - 1)),
				_middle_of(_across, rng.randi_range(0, _across.road() - 1)))
		found.append(_whole(&"lid", box.position + over - Vector2.ONE * 16.0, GroundTiles.ROAD))
	for side in _SIDES:
		var arm := _arm(box, road, side)
		if _has_crossing(number, side):
			if main and side == Vector2i.UP and number.y == 0:
				# The last tiles before the tunnel are the road it swallows, with no paint of a crossing on them.
				found.append(_strip(&"line_main", Rect2(road.get_center().x - _LINE * 0.5, arm.position.y, _LINE,
						arm.size.y), GroundTiles.ROAD))
			else:
				_add_crossing(found, arm, side, main, "a" if rng.randf() < 0.5 else "b")
		else:
			_add_curb(found, arm, -side, main)
	for east in 2:
		for south in 2:
			_add_corner(found, number, box, road, Vector2i(east, south), main)
	return found

## The middle of road tile `at` of `street`, in px from the street's low edge.
static func _middle_of(street: StreetSection, at: int) -> float:
	var offset := street.road_start() + at
	return floorf((street.px_of(offset) + street.px_of(offset + 1)) * 0.5)

## The ground of a junction's box between its road and the edge of the box on `side`.
static func _arm(box: Rect2, road: Rect2, side: Vector2i) -> Rect2:
	if side.x == 0:
		var top := box.position.y if side.y < 0 else road.end.y
		return Rect2(road.position.x, top, road.size.x, road.position.y - box.position.y)
	var low := box.position.x if side.x < 0 else road.end.x
	return Rect2(low, road.position.y, road.position.x - box.position.x, road.size.y)

## The crossing over the road in `arm`: as many whole bars as the road has room for, on its middle, and as long as the
## picture has them, on the sidewalk's middle. The main road's is two dotted lines, each at its edge of the sidewalk.
static func _add_crossing(found: Array[Lying], arm: Rect2, side: Vector2i, main: bool, worn: String) -> void:
	var up := side.x == 0
	var wide := arm.size.x if up else arm.size.y
	var every := _DOTS if main else (_BARS.x if up else _BARS.y)
	var long := floorf(wide / every) * every
	var start := floorf((wide - long) * 0.5)
	if main:
		if up:
			var from := arm.position.x + start
			found.append(_strip(&"crossing_main_n", Rect2(from, arm.position.y, long, _STRIP), GroundTiles.ROAD))
			found.append(_strip(&"crossing_main_s", Rect2(from, arm.end.y - _STRIP, long, _STRIP), GroundTiles.ROAD))
		else:
			var from := arm.position.y + start
			found.append(_strip(&"crossing_main_w", Rect2(arm.position.x, from, _STRIP, long), GroundTiles.ROAD))
			found.append(_strip(&"crossing_main_e", Rect2(arm.end.x - _STRIP, from, _STRIP, long), GroundTiles.ROAD))
		return
	var picture := StringName("crossing_%s_%s" % ["up" if up else "across", worn])
	var deep := GroundKit.size_of(picture).y if up else GroundKit.size_of(picture).x
	var at := arm.position
	var bars := arm.size
	if up:
		at += Vector2(start, floorf((arm.size.y - deep) * 0.5))
		bars = Vector2(long, deep)
	else:
		at += Vector2(floorf((arm.size.x - deep) * 0.5), start)
		bars = Vector2(deep, long)
	found.append(Lying.new(picture, Rect2(at, bars).intersection(arm), at, GroundTiles.ROAD))

## The curb along the `side` of `ground`, a sidewalk whose road is there.
static func _add_curb(found: Array[Lying], ground: Rect2, side: Vector2i, main: bool) -> void:
	var picture := StringName("curb_%s%s" % ["main_" if main and side.x != 0 else "", _name_of(side)])
	found.append(_strip(picture, _along(ground, side, _STRIP), GroundTiles.SIDEWALK))

static func _name_of(side: Vector2i) -> String:
	if side.x == 0:
		return "n" if side.y < 0 else "s"
	return "w" if side.x < 0 else "e"

## The strip `deep` px deep along the `side` of `ground`, inside it.
static func _along(ground: Rect2, side: Vector2i, deep: float) -> Rect2:
	match side:
		Vector2i.UP:
			return Rect2(ground.position, Vector2(ground.size.x, deep))
		Vector2i.DOWN:
			return Rect2(ground.position.x, ground.end.y - deep, ground.size.x, deep)
		Vector2i.LEFT:
			return Rect2(ground.position, Vector2(deep, ground.size.y))
	return Rect2(ground.end.x - deep, ground.position.y, deep, ground.size.y)

## A block's corner at a junction: the rounded curb with a lowered one on each side that has a crossing, or a lowered curb
## on the one side that has. The picture lies at the road's corner; where the sidewalks are wider than it, plain curb goes
## on to the houses.
func _add_corner(found: Array[Lying], number: Vector2i, box: Rect2, road: Rect2, corner: Vector2i, main: bool) -> void:
	var to_road := Vector2i.ONE - corner * 2
	var beside := Vector2i(-to_road.x, 0)
	var over := Vector2i(0, -to_road.y)
	# The crossing over the street running across starts at this corner's side toward it, and the other way round.
	var open: Array[Vector2i] = []
	if _has_crossing(number, beside):
		open.append(Vector2i(0, to_road.y))
	if _has_crossing(number, over):
		open.append(Vector2i(to_road.x, 0))
	if open.is_empty():
		return
	var ground := Rect2(box.position.x if corner.x == 0 else road.end.x,
			box.position.y if corner.y == 0 else road.end.y,
			road.position.x - box.position.x, road.position.y - box.position.y)
	var at := Vector2(ground.end.x - CORNER.x if corner.x == 0 else ground.position.x,
			ground.end.y - CORNER.y if corner.y == 0 else ground.position.y)
	var covered := Rect2(at, CORNER)
	for side in open:
		var rest := ground
		if side.x == 0 and ground.size.x > CORNER.x:
			rest.size.x = ground.size.x - CORNER.x
			rest.position.x = ground.position.x if corner.x == 0 else covered.end.x
			_add_curb(found, rest, side, main)
		elif side.x != 0 and ground.size.y > CORNER.y:
			rest.size.y = ground.size.y - CORNER.y
			rest.position.y = ground.position.y if corner.y == 0 else covered.end.y
			_add_curb(found, rest, side, main)
	var picture := "corner_%s%s%s" % ["main_" if main else "", _name_of(Vector2i(0, to_road.y)),
			_name_of(Vector2i(to_road.x, 0))]
	if open.size() == 1:
		picture = "ramp_%s%s" % ["main_" if main and open[0].x != 0 else "", _name_of(open[0])]
	found.append(Lying.new(StringName(picture), covered.intersection(ground), at, GroundTiles.SIDEWALK))

## The street beside block `number`: the one running up the screen at its west where `runs_up`, or the one running across at
## its north. Its curbs, the dirt along them, what lies on the road here and there, its line, and the bars where a car
## waits before a crossing.
func _street(number: Vector2i, runs_up: bool) -> Array[Lying]:
	var street := _up if runs_up else _across
	var blocks := _across if runs_up else _up
	var low := street.start_px(number.x if runs_up else number.y)
	var from := blocks.end_px(number.y if runs_up else number.x)
	var long := blocks.start_px((number.y if runs_up else number.x) + 1) - from
	var ground := Rect2(low, from, street.width_px(), long) if runs_up else Rect2(from, low, long, street.width_px())
	var road := Rect2(low + street.sidewalk_px(), from, street.road_px(), long) if runs_up \
			else Rect2(from, low + street.sidewalk_px(), long, street.road_px())
	var before := Vector2i.LEFT if runs_up else Vector2i.UP
	var main := runs_up and _is_main(number)
	var found: Array[Lying] = []
	for side: Vector2i in [before, -before]:
		var walk := ground
		if runs_up:
			walk.size.x = street.sidewalk_px()
			walk.position.x = ground.position.x if side == before else road.end.x
		else:
			walk.size.y = street.sidewalk_px()
			walk.position.y = ground.position.y if side == before else road.end.y
		_add_curb(found, walk, -side, main)
		found.append(_strip(StringName("gutter_" + _name_of(side)), _along(road, side, _STRIP), GroundTiles.ROAD))
	_add_here_and_there(found, number, street, ground, road, runs_up)
	_add_line(found, road, runs_up, main)
	_add_stops(found, number, road, runs_up)
	return found

## The line on the middle of `road`: the main road's double one all along it, and on every other as many whole dashes as the
## block has room for, so none is cut short before a crossing.
static func _add_line(found: Array[Lying], road: Rect2, runs_up: bool, main: bool) -> void:
	var picture := &"line_main" if main else (&"line_up" if runs_up else &"line_across")
	var along := Vector2.DOWN if runs_up else Vector2.RIGHT
	var over := Vector2.ONE - along
	var long := road.size.dot(along)
	var dash := GroundKit.size_of(picture).dot(along)
	var shown := long if main else floorf(long / dash) * dash
	var at := road.position + along * floorf((long - shown) * 0.5) \
			+ over * floorf((road.size.dot(over) - _LINE) * 0.5)
	found.append(_strip(picture, Rect2(at, along * shown + over * _LINE), GroundTiles.ROAD))

## The bar before each crossing the street's cars come to, on the half of the road they come on: they keep to the right.
func _add_stops(found: Array[Lying], number: Vector2i, road: Rect2, runs_up: bool) -> void:
	var half := road
	if runs_up:
		half.size.x = road.size.x * 0.5
		if _has_crossing(number + Vector2i.DOWN, Vector2i.UP):
			_add_stop(found, half, Vector2i.DOWN, &"stop_south")
		half.position.x += half.size.x
		if _has_crossing(number, Vector2i.DOWN):
			_add_stop(found, half, Vector2i.UP, &"stop_north")
	else:
		half.size.y = road.size.y * 0.5
		if _has_crossing(number, Vector2i.RIGHT):
			_add_stop(found, half, Vector2i.LEFT, &"stop_west")
		half.position.y += half.size.y
		if _has_crossing(number + Vector2i.RIGHT, Vector2i.LEFT):
			_add_stop(found, half, Vector2i.RIGHT, &"stop_east")

static func _add_stop(found: Array[Lying], half: Rect2, side: Vector2i, picture: StringName) -> void:
	var bar := _along(half, side, _STRIP)
	# The bar as long as its picture at the game's roads, and as far from the curb and the line on every other.
	var clear := Vector2(5.0, 0.0) if side.x == 0 else Vector2(0.0, 3.0)
	bar = bar.grow_individual(-clear.x, -clear.y, -clear.x, -clear.y)
	# On a wider road several pictures lie over each other's ends, so the paint has no gap where one ends.
	var along := Vector2.RIGHT if side.x == 0 else Vector2.DOWN
	var room := bar.size.dot(along) - GroundKit.size_of(picture).dot(along)
	var more := ceili(room / GroundKit.size_of(picture).dot(along)) if room > _SLACK else 0
	for piece in more + 1:
		var at := bar.position + along * (floorf(room * piece / more) if more > 0 else 0.0)
		found.append(_whole(picture, at, GroundTiles.ROAD) if room > 0.0 else _strip(picture, bar, GroundTiles.ROAD))

## Covers, patches, seams, drains and a steel plate: one thing or two to a block, each in a place of its own along it, by lot.
func _add_here_and_there(found: Array[Lying], number: Vector2i, street: StreetSection, ground: Rect2, road: Rect2,
		runs_up: bool) -> void:
	var rng := _lot("street_up" if runs_up else "street_across", number)
	var long := ground.size.y if runs_up else ground.size.x
	var places: Array[float] = []
	# Two steps to a thing, and the last two of the block for the drains.
	for place in maxi(int(long / (2.0 * _STEP)) - 1, 1):
		places.append(2.0 * _STEP * place)
	var lanes := [_middle_of(street, 0), _middle_of(street, street.road() - 1)]
	var put := func(picture: StringName, over: float, along: float, on: int) -> void:
		var at := ground.position + (Vector2(over, along) if runs_up else Vector2(along, over))
		found.append(_whole(picture, at, on))
	var lots := [[0.6, ["patch_c"] if runs_up else ["patch_a", "patch_b"]], [0.5, ["lid"]], [0.5, ["valve"]]]
	if runs_up:
		lots.append([0.5, ["seam_a", "seam_b"]])
	for lot: Array in lots:
		if rng.randf() >= lot[0] or places.is_empty():
			continue
		var along: float = places.pop_at(rng.randi_range(0, places.size() - 1))
		var pictures: Array = lot[1]
		var picture: String = pictures[rng.randi_range(0, pictures.size() - 1)]
		put.call(StringName(picture), float(lanes[rng.randi_range(0, 1)]) - 16.0, along, GroundTiles.ROAD)
	# The water runs to a street's lower end, so a drain is at the same end of every block.
	for side: Vector2i in ([Vector2i.LEFT, Vector2i.RIGHT] if runs_up else [Vector2i.UP, Vector2i.DOWN]):
		if rng.randf() < 0.6:
			var place := _along(road, side, 2.0 * _STRIP)
			var at := place.position + (Vector2(0.0, long - 2.0 * _STEP) if runs_up else Vector2(long - 2.0 * _STEP, 0.0))
			found.append(_whole(StringName("drain_" + _name_of(side)), at, GroundTiles.ROAD))
	if rng.randf() < 0.35:
		var wall := floorf(street.px_of(1) * 0.5)
		put.call(&"plate", (wall if rng.randf() < 0.5 else street.width_px() - wall) - 16.0,
				rng.randi_range(3, maxi(int(long / _STEP) - 4, 3)) * _STEP, GroundTiles.SIDEWALK)

# ------------------------------------------------------------------------------ the blocks ---

## What lies in the alley `tile` is in: the dirt at the houses' feet, the gutter down its middle with a drain near its lower
## or eastern end, and a row of broad stones at each end that meets a sidewalk.
func _alley(tile: Vector2i) -> Array[Lying]:
	var tiles := _run_of(tile)
	var ground := _map.tile_rect_to_world(tiles)
	var up := ground.size.y >= ground.size.x
	var found: Array[Lying] = []
	for side: Vector2i in ([Vector2i.LEFT, Vector2i.RIGHT] if up else [Vector2i.UP, Vector2i.DOWN]):
		found.append(_strip(StringName("gutter_" + _name_of(side)), _along(ground, side, _STRIP), GroundTiles.ALLEY))
	var gutter := Rect2(floorf(ground.get_center().x - _LINE * 0.5), ground.position.y, _LINE, ground.size.y) if up \
			else Rect2(ground.position.x, floorf(ground.get_center().y - _LINE * 0.5), ground.size.x, _LINE)
	found.append(_strip(&"alley_gutter_up" if up else &"alley_gutter_across", gutter, GroundTiles.ALLEY))
	if (ground.size.y if up else ground.size.x) >= 4.0 * _STEP:
		found.append(_whole(&"alley_drain", Vector2(gutter.get_center().x - 16.0, ground.end.y - 3.0 * _STEP) if up
				else Vector2(ground.end.x - 3.0 * _STEP, gutter.get_center().y - 16.0), GroundTiles.ALLEY))
	for side: Vector2i in ([Vector2i.UP, Vector2i.DOWN] if up else [Vector2i.LEFT, Vector2i.RIGHT]):
		var beyond := (tiles.position if side.x + side.y < 0 else tiles.end - Vector2i.ONE) + side
		if _map.tile_at(beyond) == GameEnums.TileType.SIDEWALK:
			found.append(_strip(StringName("alley_mouth_" + _name_of(side)), _along(ground, side, _MOUTH),
					GroundTiles.ALLEY))
	return found

## The tiles of the alley round `tile`: as far as it goes each way from there.
func _run_of(tile: Vector2i) -> Rect2i:
	var low := tile
	var high := tile
	for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		while _is_alley(low - step):
			low -= step
		while _is_alley(high + step):
			high += step
	return Rect2i(low, high - low + Vector2i.ONE)

func _is_alley(tile: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, _map.size_in_tiles()).has_point(tile) \
			and _map.tile_at(tile) == GameEnums.TileType.ALLEY

## Her steps: one picture on the lot before her door, its lowest step at the sidewalk.
func _her_steps() -> Array[Lying]:
	var ground := _map.tile_rect_to_world(_map.home_tile_rect())
	var size := GroundKit.size_of(&"her_steps")
	return [_whole(&"her_steps", Vector2(floorf(ground.get_center().x - size.x * 0.5), ground.end.y - size.y),
			GroundTiles.SIDEWALK)]

## The park of the lot anchored at block `anchor`, carved as `layout`: a low stone round the lawn, and its paths with the gravel that leads to the playground (`ParkLayout`), the round place
## where they meet drawn over them and opened where one leaves it, and at last the stones where a path comes out.
func _park(anchor: Vector2i, layout: BlockLayout) -> Array[Lying]:
	var found: Array[Lying] = []
	var lawn := _map.tile_rect_to_world(layout.open_ground())
	for side in _SIDES:
		found.append(_strip(StringName("lawn_edge_" + _name_of(side)), _along(lawn, side, _LAWN_STONE), GroundTiles.GRASS))
	var park := _map.park_layout(anchor)
	var paths := park.paths()
	if paths.place() == &"":
		return found
	for way in paths.runs():
		_add_way(found, way)
	if park.way_in().has_area():
		found.append(_strip(&"path_up" if park.path_side().y != 0 else &"path_across", park.way_in(), GroundTiles.GRASS))
	var picture := "round_%s" % paths.place()
	var at := paths.meets()
	found.append(_whole(StringName(picture), at - GroundKit.size_of(StringName(picture)) * 0.5, GroundTiles.GRASS))
	for side in paths.openings():
		var opening := StringName("%s_%s" % [picture, _name_of(side)])
		var size := GroundKit.size_of(opening)
		# Farther out than the place's own rim, since the place widens softly into the path.
		var out := ((GroundKit.size_of(StringName(picture)) - size) * 0.5 + Vector2.ONE * _WIDENS) * Vector2(side)
		found.append(_whole(opening, at + out - size * 0.5, GroundTiles.GRASS))
	# Over all the gravel, since an opening reaches past the place's rim.
	for way in paths.runs():
		found.append(_mouth_of(way))
	return found

## What lies on the floor of the playground on `ground`, in the lot at `block`, laid out as `laid_out`: here and there a lighter tile where it is of tiles,
## a light mat at a slide's end, and round it all a band of concrete, level with the floor.
func _playground(block: Vector2i, ground: Rect2, laid_out: Playground) -> Array[Lying]:
	var found: Array[Lying] = []
	var paved := GroundTiles.play_floor_of(_map, block)
	if paved == GroundTiles.PLAY_TILES:
		_add_light_tiles(found, ground)
	var mat := laid_out.mat()
	if mat.is_finite():
		found.append(_whole(&"play_mat", mat - GroundKit.size_of(&"play_mat") * 0.5, paved))
	for side in _SIDES:
		found.append(_strip(StringName("play_edge_" + _name_of(side)), _along(ground, side, _PLAY_EDGE), paved))
	return found

## One rubber tile in `_TILES_TO_A_LIGHT_ONE` is of the lighter color, drawn by lot, none of them under the concrete.
func _add_light_tiles(found: Array[Lying], ground: Rect2) -> void:
	var rng := _lot("playground", Vector2i(ground.position))
	var tiles := Vector2i((ground.size / _RUBBER).floor())
	var high := GroundKit.size_of(&"play_tile_light").y
	for _tile in floori(tiles.x * tiles.y / _TILES_TO_A_LIGHT_ONE):
		var place := Vector2(rng.randi_range(1, tiles.x - 2), rng.randi_range(1, tiles.y - 2))
		# The seam is a tile's lowest row.
		var at := Vector2(place.x * _RUBBER.x, roundf((place.y + 1.0) * _RUBBER.y) - high)
		found.append(_whole(&"play_tile_light", ground.position + at, GroundTiles.PLAY_TILES))

## The straight lengths of `way`, and a curve's picture between two of them.
func _add_way(found: Array[Lying], way: ParkPaths.Way) -> void:
	var points := way.points()
	var up := way.toward().x == 0
	for index in range(1, points.size()):
		var gone := points[index] - points[index - 1]
		var run := _length_of(way, index)
		if gone.x != 0.0 and gone.y != 0.0:
			# Named for the way its lower or its eastern end lies aside.
			var end := ("e" if gone.x * gone.y > 0.0 else "w") if up else ("s" if gone.x * gone.y > 0.0 else "n")
			found.append(_whole(StringName("path_%s_%d_%s" % ["up" if up else "across", int(absf(gone.x if up else gone.y)), end]),
					run.position, GroundTiles.GRASS))
			continue
		found.append(_strip(&"path_up" if up else &"path_across", run, GroundTiles.GRASS))

## A row of setts where `way` comes to the lawn's edge.
static func _mouth_of(way: ParkPaths.Way) -> Lying:
	return _strip(StringName("mouth_" + _name_of(way.toward())),
			_along(_length_of(way, way.points().size() - 1), way.toward(), _STRIP), GroundTiles.GRASS)

## The ground of the length of `way` that comes to its point `index`, as wide as the path beside it.
static func _length_of(way: ParkPaths.Way, index: int) -> Rect2:
	var over := Vector2(_PATH.x * 0.5, 0.0) if way.toward().x == 0 else Vector2(0.0, _PATH.y * 0.5)
	return Rect2(way.points()[index - 1], Vector2.ZERO).expand(way.points()[index]).grow_individual(over.x, over.y, over.x, over.y)
