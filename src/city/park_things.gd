class_name ParkThings
extends RefCounted
## **What stands and lies in a park, as pictures**: the hedge and its gatepost, the lamp, the beds, the two fountains, the
## statue, the playground, the trees, the pond, and the gravel of a wide round and of a way in. The pictures are
## `art/illustrated/park-things/` (`docs/GRAPHICS.md`, "The things of a park"), and the long shadows are beside everybody
## else's. The bench is `ParkKit`'s.
##
## **Data, with no scene and no choice**: the pictures are named and never loaded here. A park's trees, its small fountain, its
## statue, its beds, its lamps and its playground's pieces are drawn from this table (`ParkThing`), where `ParkFurniture` stands them;
## nothing draws the rest yet.
##
## **Each picture has one point that lies on its place on the ground** (`ground()`), and so has each shadow
## (`shadow_ground()`): the middle of a thing's foot, of the hedge's tile, of the pond, of a round of gravel, and for the
## parts of a way in a point on the sidewalk's edge (`way_in()`). The numbers are the render's (`places.json` beside the
## pictures), and the suite holds this table to them.
##
## **Water moves in pictures laid over a still one**, on the same ground point, each standing for `PICTURE_SECONDS`. A
## fountain's go round (`WATER_FRAMES`). A breath of wind on the pond is `RIPPLE_FRAMES` pictures that begin and end with
## the still water, at one of the places `BREATHS`: it comes again there every `BREATH_EVERY` pictures, and each place has
## its own `BREATH_STEP` pictures after the one before. The reeds stand up out of the pond at `REEDS`.

const PICTURE_SECONDS := 0.11
const BREATH_EVERY := 34
const BREATH_STEP := 11
const WATER_FRAMES := 6
const RIPPLE_FRAMES := 8
const BREATHS: Array[StringName] = [&"a", &"b", &"c", &"d", &"e", &"f", &"g"]

## The sides on which a hedge goes on from a tile, added up.
const WEST := 1
const EAST := 2
const NORTH := 4
const SOUTH := 8

## How far from the way in the middle of a gatepost stands, in px.
const _POST_FROM_THE_GAP_ACROSS := 8.0
const _POST_FROM_THE_GAP_UP := 5.0

const _PICTURES := "illustrated/park-things/%s"
const _SHADOWS := "illustrated/long-shadows/in_park_%s"

const _HEDGES: Dictionary[int, String] = {
	WEST | EAST: "across", NORTH | SOUTH: "up", EAST: "end_west", WEST: "end_east", SOUTH: "end_north", NORTH: "end_south",
	EAST | SOUTH: "corner_north_west", WEST | SOUTH: "corner_north_east", EAST | NORTH: "corner_south_west",
	WEST | NORTH: "corner_south_east",
}

const TREES: Array[StringName] = [&"park_oak", &"park_maple", &"park_birch", &"wood_pine", &"wood_beech", &"bush"]

## **The ground the foot of a thing covers**, from its ground point: what stops her, and for a lamp what nothing else stands
## on. The render's (`covers` in `places.json`), but for the seesaw all that its plank hangs over at the height of her knees, and for
## the slide its chute to the end. A tree's is its trunk where it comes out of the ground, its roots with it, and nothing of its
## crown.
const FEET: Dictionary[StringName, Rect2] = {
	&"fountain": Rect2(-32.0, -20.6, 64.0, 41.2), &"statue": Rect2(-26.9, -17.3, 53.8, 34.6),
	&"round_bed": Rect2(-29.1, -18.6, 58.2, 37.2), &"long_bed": Rect2(-32.9, -9.8, 65.8, 19.6),
	&"park_lamp": Rect2(-6.2, -4.0, 12.4, 8.0), &"swing": Rect2(-40.0, -12.8, 80.0, 25.6),
	&"slide": Rect2(-34.0, -4.9, 70.4, 9.8), &"seesaw": Rect2(-36.0, -3.9, 72.0, 7.8), &"sandbox": Rect2(-40.0, -32.1, 80.0, 64.2),
	&"park_oak": Rect2(-10.9, -7.2, 22.7, 14.4), &"park_maple": Rect2(-9.3, -6.2, 19.3, 12.3),
	&"park_birch": Rect2(-4.2, -2.7, 8.7, 5.5), &"wood_pine": Rect2(-7.1, -4.7, 14.8, 9.4),
	&"wood_beech": Rect2(-9.7, -6.4, 20.1, 12.8), &"bush": Rect2(-8.4, -2.2, 19.2, 7.2),
}

## The size of the canvas of each of those, a fountain's with its water.
const _CANVASES: Dictionary[StringName, Vector2] = {
	&"fountain": Vector2(66.0, 60.0), &"statue": Vector2(56.0, 97.0), &"round_bed": Vector2(60.0, 41.0),
	&"long_bed": Vector2(67.0, 25.0), &"park_lamp": Vector2(17.0, 82.0),
	&"swing": Vector2(82.0, 59.0), &"slide": Vector2(72.0, 48.0), &"seesaw": Vector2(72.0, 29.0), &"sandbox": Vector2(82.0, 72.0),
}

## The ground point of each canvas, by the name its pictures begin with; `tree` is that of `TREES`.
const GROUND: Dictionary[StringName, Vector2] = {
	&"hedge": Vector2(24.0, 49.0), &"tree": Vector2(44.0, 106.0), &"gatepost": Vector2(8.0, 36.0),
	&"round_bed": Vector2(30.0, 22.0), &"long_bed": Vector2(34.0, 15.0), &"statue": Vector2(28.0, 79.0),
	&"swing": Vector2(41.0, 46.0), &"slide": Vector2(35.0, 43.0), &"seesaw": Vector2(36.0, 25.0),
	&"sandbox": Vector2(41.0, 40.0), &"pit": Vector2(15.0, 12.0), &"pond": Vector2(148.0, 84.0),
	&"pond_reeds_a": Vector2(20.0, 44.0), &"pond_reeds_b": Vector2(16.0, 37.0), &"park_lamp": Vector2(9.0, 77.0),
	&"fountain": Vector2(33.0, 39.0), &"fountain_water": Vector2(25.0, 41.0),
	&"fountain_large": Vector2(61.0, 67.0), &"fountain_large_water": Vector2(49.0, 73.0),
	&"pond_ripple_a": Vector2(97.0, 31.0), &"pond_ripple_b": Vector2(14.0, 50.0),
	&"pond_ripple_c": Vector2(-40.0, 37.0), &"pond_ripple_d": Vector2(43.0, 14.0),
	&"pond_ripple_e": Vector2(-19.0, 3.0), &"pond_ripple_f": Vector2(33.0, -24.0),
	&"pond_ripple_g": Vector2(-27.0, -31.0), &"round_wide": Vector2(132.0, 92.0),
	&"round_wide_n": Vector2(32.0, 104.0), &"round_wide_s": Vector2(32.0, -79.0),
	&"round_wide_w": Vector2(144.0, 33.0), &"round_wide_e": Vector2(-112.0, 33.0),
	&"way_in_n_first": Vector2(0.0, 0.0), &"way_in_n_middle": Vector2(0.0, 0.0),
	&"way_in_n_last": Vector2(16.0, 0.0), &"way_in_n_path": Vector2(30.0, -26.0),
	&"way_in_s_first": Vector2(0.0, 42.0), &"way_in_s_middle": Vector2(0.0, 42.0),
	&"way_in_s_last": Vector2(16.0, 42.0), &"way_in_s_path": Vector2(30.0, 76.0),
	&"way_in_w_first": Vector2(0.0, 0.0), &"way_in_w_middle": Vector2(0.0, 0.0),
	&"way_in_w_last": Vector2(0.0, 16.0), &"way_in_w_path": Vector2(-26.0, 30.0),
	&"way_in_e_first": Vector2(42.0, 0.0), &"way_in_e_middle": Vector2(42.0, 0.0),
	&"way_in_e_last": Vector2(42.0, 16.0), &"way_in_e_path": Vector2(76.0, 30.0),
}

# What each tree of `TREES` is drawn over, from its ground point.
const _TREES_DRAWN: Dictionary[StringName, Rect2] = {
	&"park_oak": Rect2(-44.0, -100.0, 89.0, 108.0), &"park_maple": Rect2(-28.0, -88.0, 56.0, 95.0),
	&"park_birch": Rect2(-27.0, -89.0, 54.0, 92.0), &"wood_pine": Rect2(-28.0, -95.0, 57.0, 104.0),
	&"wood_beech": Rect2(-32.0, -106.0, 63.0, 113.0), &"bush": Rect2(-21.0, -20.0, 42.0, 24.0),
}

# Each tree's outline from the top of that box down: how far its picture reaches to the left and to the right of its ground
# point in every strip `_STRIP` px high.
const _STRIP := 8.0
const _OUTLINES: Dictionary[StringName, Array] = {
	&"park_oak": [Vector2(-14.0, 18.0), Vector2(-32.0, 31.0), Vector2(-41.0, 41.0), Vector2(-43.0, 42.0), Vector2(-42.0, 43.0),
		Vector2(-40.0, 41.0), Vector2(-34.0, 34.0), Vector2(-15.0, 13.0), Vector2(-5.0, 5.0), Vector2(-6.0, 6.0),
		Vector2(-6.0, 6.0), Vector2(-7.0, 7.0), Vector2(-10.0, 10.0), Vector2(-4.0, 5.0)],
	&"park_maple": [Vector2(-12.0, 16.0), Vector2(-18.0, 19.0), Vector2(-26.0, 27.0), Vector2(-26.0, 24.0), Vector2(-27.0, 26.0),
		Vector2(-25.0, 17.0), Vector2(-8.0, 6.0), Vector2(-4.0, 4.0), Vector2(-5.0, 5.0), Vector2(-5.0, 5.0),
		Vector2(-7.0, 7.0), Vector2(-6.0, 6.0)],
	&"park_birch": [Vector2(-6.0, 8.0), Vector2(-15.0, 16.0), Vector2(-24.0, 22.0), Vector2(-25.0, 24.0), Vector2(-26.0, 26.0),
		Vector2(-24.0, 18.0), Vector2(-14.0, 14.0), Vector2(-6.0, 5.0), Vector2(-4.0, 4.0), Vector2(-3.0, 3.0),
		Vector2(-4.0, 4.0), Vector2(-3.0, 4.0)],
	&"wood_pine": [Vector2(-3.0, 3.0), Vector2(-7.0, 7.0), Vector2(-10.0, 9.0), Vector2(-12.0, 11.0), Vector2(-14.0, 15.0),
		Vector2(-16.0, 17.0), Vector2(-21.0, 20.0), Vector2(-24.0, 21.0), Vector2(-24.0, 24.0), Vector2(-25.0, 25.0),
		Vector2(-26.0, 27.0), Vector2(-24.0, 23.0), Vector2(-6.0, 20.0)],
	&"wood_beech": [Vector2(-13.0, 9.0), Vector2(-18.0, 24.0), Vector2(-24.0, 24.0), Vector2(-28.0, 26.0), Vector2(-30.0, 30.0),
		Vector2(-22.0, 18.0), Vector2(-12.0, 12.0), Vector2(-6.0, 3.0), Vector2(-5.0, 3.0), Vector2(-5.0, 4.0),
		Vector2(-5.0, 4.0), Vector2(-5.0, 5.0), Vector2(-7.0, 7.0), Vector2(-7.0, 8.0)],
	&"bush": [Vector2(-11.0, 17.0), Vector2(-20.0, 19.0), Vector2(-12.0, 12.0)],
}

## The same for the shadows.
const SHADOW_GROUND: Dictionary[StringName, Vector2] = {
	&"tree": Vector2(91.0, 12.0), &"fountain": Vector2(39.0, 21.0), &"fountain_large": Vector2(68.0, 39.0),
	&"hedge": Vector2(42.0, 24.0), &"long_bed": Vector2(35.0, 10.0), &"park_lamp": Vector2(51.0, 4.0),
	&"pond": Vector2(149.0, 81.0), &"pond_reeds": Vector2(36.0, 5.0), &"round_bed": Vector2(31.0, 19.0),
	&"sandbox": Vector2(45.0, 32.0), &"seesaw": Vector2(41.0, 4.0), &"slide": Vector2(39.0, 5.0),
	&"statue": Vector2(50.0, 17.0), &"swing": Vector2(66.0, 13.0),
}

## Where each clump of reeds stands, from the pond's ground point, in px.
const REEDS: Dictionary[StringName, Vector2] = {
	&"a": Vector2(-55.0, -56.0), &"b": Vector2(113.0, -26.0),
}

## The picture of the thing called `thing`, one of `GROUND`'s names that is a picture's own: `statue`, `park_lamp`,
## `park_lamp_lit`, `park_lamp_glass` (the lit glass alone, to lay over the lit lamp in its own color), `pond`, `round_wide`.
static func picture(thing: StringName) -> StringName:
	return StringName(_PICTURES % thing)

## The hedge on a tile it leaves on the sides `links`; `low` is the one round a square. `long` is how long the tile is
## along the hedge, in px (its width for a hedge running across, its height for one running up): `Tuning.TILE_SIZE` in a
## block and at every corner, and in the street a larger park has taken in what that street's tiles are (`StreetSection`),
## for each of which there is a piece. A straight piece has three pictures, `turn` 0 to 2. An end of the high one leaves
## room for a gatepost (`gatepost_at()`).
static func hedge(links: int, low: bool, long := Tuning.TILE_SIZE, turn := 0) -> StringName:
	var straight := links == WEST | EAST or links == NORTH | SOUTH
	return picture(StringName(_hedge_name(links, low, long) + ("_%s" % "abc"[turn % 3] if straight else "")))

## Where the gatepost stands beside the high hedge's end on such a tile, from the tile's middle: toward the way in, on the
## side the hedge does not go on.
static func gatepost_at(links: int, long := Tuning.TILE_SIZE) -> Vector2:
	var toward: Vector2 = {WEST: Vector2.RIGHT, EAST: Vector2.LEFT, NORTH: Vector2.DOWN, SOUTH: Vector2.UP}[links]
	return toward * (long * 0.5 - (_POST_FROM_THE_GAP_UP if links & (NORTH | SOUTH) else _POST_FROM_THE_GAP_ACROSS))

## What the hedge on that tile throws on its own tile and on those beside it. No two pieces' lie over each other, but for
## the first piece south of a northeast corner, which is `under_a_corner`. An end's has its gatepost's in it.
static func hedge_shadow(links: int, low: bool, long := Tuning.TILE_SIZE, under_a_corner := false) -> StringName:
	return shadow(StringName(_hedge_name(links, low, long) + ("_inner" if under_a_corner else "")))

static func _hedge_name(links: int, low: bool, long: int) -> String:
	return ("hedge_low_%s" if low else "hedge_%s") % _HEDGES[links] + ("" if long == Tuning.TILE_SIZE else "_%d" % long)

## The moving water of `fountain` or `fountain_large`, laid over it.
static func water(fountain: StringName, frame: int) -> StringName:
	return picture(StringName("%s_water_%d" % [fountain, frame % WATER_FRAMES]))

## One picture of the breath of wind `breath`, laid over the pond.
static func ripple(breath: StringName, frame: int) -> StringName:
	return picture(StringName("pond_ripple_%s_%d" % [breath, frame]))

## The opening of the wide round toward `side` (`n`, `s`, `w`, `e`), laid over it where a path meets it.
static func opening(side: StringName) -> StringName:
	return picture(StringName("round_wide_%s" % side))

## The gravel of a way in on `side` of a park, with its row of setts, in the parts that fill a gap of any length from
## post to post: `first` with its ground point at the western or northern end of the gap and `last` with its own at the other
## end; between them `middle`, laid by its western or northern end as often as it fits and then cut; and over them `path`,
## where the path leaves it, at the path's middle.
static func way_in(side: StringName, part: StringName) -> StringName:
	return picture(StringName("way_in_%s_%s" % [side, part]))

## The clump of reeds `clump`, a thing of its own that stands before whoever is north of it.
static func reeds(clump: StringName) -> StringName:
	return picture(StringName("pond_reeds_%s" % clump))

## What the thing `thing` of `FEET` is drawn over, from its ground point; a tree's is `tree_drawn()`.
static func drawn(thing: StringName) -> Rect2:
	return Rect2(-GROUND[thing], _CANVASES[thing])

## What the tree `kind` of `TREES` is drawn over, from its ground point.
static func tree_drawn(kind: StringName) -> Rect2:
	return _TREES_DRAWN[kind]

## Whether the picture of the tree `kind` lies over the point `at` from its ground point, crown and trunk alike.
static func tree_covers(kind: StringName, at: Vector2) -> bool:
	var outline: Array = _OUTLINES[kind]
	var strip := floori((at.y - _TREES_DRAWN[kind].position.y) / _STRIP)
	if strip < 0 or strip >= outline.size():
		return false
	var sides: Vector2 = outline[strip]
	return at.x >= sides.x and at.x < sides.y

static func shadow(thing: StringName) -> StringName:
	return StringName(_SHADOWS % thing)

## The ground point on the picture `region`, in px from its top left corner.
static func ground(region: StringName) -> Vector2:
	return _point(region, GROUND)

## The ground point on the shadow `region`.
static func shadow_ground(region: StringName) -> Vector2:
	return _point(region, SHADOW_GROUND)

# Pictures that share a canvas share a row, under the longest of the table's names that begins theirs; the trees' is `tree`.
static func _point(region: StringName, table: Dictionary[StringName, Vector2]) -> Vector2:
	var thing := String(region).get_file().trim_prefix("in_park_")
	if StringName(thing) in TREES:
		return table[&"tree"]
	var found := &""
	for row in table:
		if thing.begins_with(row) and String(row).begins_with(found):  # longer than the one found so far
			found = row
	return table[found]
