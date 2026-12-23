class_name ParkThings
extends RefCounted
## **What stands and lies in a park, as pictures**: the hedge and its gatepost, the lamp, the beds, the two fountains, the
## statue, the playground, the trees, the pond, and the gravel of a wide round and of a way in. The pictures are
## `art/illustrated/park-things/` (`docs/GRAPHICS.md`, "The things of a park"), and the long shadows are beside everybody
## else's. The bench is `ParkKit`'s.
##
## **Data, with no scene and no choice**: the pictures are named and never loaded, and nothing draws them yet. Where each
## stands is the park's layout's.
##
## **Each picture has one point that lies on its place on the ground** (`ground()`), and so has each shadow
## (`shadow_ground()`): the middle of a thing's foot, of the hedge's tile, of the pond, of a round of gravel, and for a way
## in the middle of its gap on the sidewalk's edge. The numbers are the render's (`places.json` beside the pictures), and
## the suite holds this table to them.
##
## **Water moves in pictures laid over a still one**, on the same ground point. A fountain's go round (`WATER_FRAMES`). A
## breath of wind on the pond (`BREATHS`) is `RIPPLE_FRAMES` pictures that begin and end with the still water, so the
## breaths come one at a time with any wait between them. The reeds stand up out of the pond at `REEDS`.

const WATER_FRAMES := 6
const RIPPLE_FRAMES := 8
const BREATHS: Array[StringName] = [&"a", &"b", &"c", &"d", &"e", &"f", &"g"]

## The sides on which a hedge goes on from a tile, added up.
const WEST := 1
const EAST := 2
const NORTH := 4
const SOUTH := 8

const _PICTURES := "illustrated/park-things/%s"
const _SHADOWS := "illustrated/long-shadows/in_park_%s"

const _HEDGES: Dictionary[int, String] = {
	WEST | EAST: "across", NORTH | SOUTH: "up", EAST: "end_west", WEST: "end_east", SOUTH: "end_north", NORTH: "end_south",
	EAST | SOUTH: "corner_north_west", WEST | SOUTH: "corner_north_east", EAST | NORTH: "corner_south_west",
	WEST | NORTH: "corner_south_east",
}

const TREES: Array[StringName] = [&"park_oak", &"park_maple", &"park_birch", &"wood_pine", &"wood_beech", &"bush"]

## The ground point of each canvas, by the name its pictures begin with; `tree` is that of `TREES`.
const GROUND: Dictionary[StringName, Vector2] = {
	&"hedge": Vector2(18.0, 41.0), &"tree": Vector2(44.0, 106.0), &"gatepost": Vector2(8.0, 36.0),
	&"round_bed": Vector2(30.0, 22.0), &"long_bed": Vector2(34.0, 15.0), &"statue": Vector2(28.0, 79.0),
	&"swing": Vector2(41.0, 46.0), &"slide": Vector2(35.0, 43.0), &"seesaw": Vector2(36.0, 25.0),
	&"sandbox": Vector2(28.0, 23.0), &"pit": Vector2(15.0, 12.0), &"pond": Vector2(148.0, 84.0),
	&"pond_reeds_a": Vector2(20.0, 44.0), &"pond_reeds_b": Vector2(16.0, 37.0), &"park_lamp": Vector2(9.0, 77.0),
	&"fountain": Vector2(33.0, 39.0), &"fountain_water": Vector2(25.0, 41.0),
	&"fountain_large": Vector2(61.0, 67.0), &"fountain_large_water": Vector2(49.0, 73.0),
	&"pond_ripple_a": Vector2(97.0, 31.0), &"pond_ripple_b": Vector2(14.0, 50.0),
	&"pond_ripple_c": Vector2(-40.0, 37.0), &"pond_ripple_d": Vector2(43.0, 14.0),
	&"pond_ripple_e": Vector2(-19.0, 3.0), &"pond_ripple_f": Vector2(33.0, -24.0),
	&"pond_ripple_g": Vector2(-27.0, -31.0), &"round_wide": Vector2(132.0, 92.0),
	&"round_wide_n": Vector2(32.0, 104.0), &"round_wide_s": Vector2(32.0, -79.0),
	&"round_wide_w": Vector2(144.0, 33.0), &"round_wide_e": Vector2(-112.0, 33.0),
	&"way_in_n": Vector2(38.0, 0.0), &"way_in_s": Vector2(38.0, 76.0), &"way_in_w": Vector2(0.0, 42.0),
	&"way_in_e": Vector2(76.0, 42.0),
}

## The same for the shadows.
const SHADOW_GROUND: Dictionary[StringName, Vector2] = {
	&"tree": Vector2(91.0, 12.0), &"fountain": Vector2(39.0, 21.0), &"fountain_large": Vector2(68.0, 39.0),
	&"hedge": Vector2(36.0, 16.0), &"long_bed": Vector2(35.0, 10.0), &"park_lamp": Vector2(51.0, 4.0),
	&"pond": Vector2(149.0, 81.0), &"pond_reeds": Vector2(36.0, 5.0), &"round_bed": Vector2(31.0, 19.0),
	&"sandbox": Vector2(32.0, 16.0), &"seesaw": Vector2(41.0, 4.0), &"slide": Vector2(39.0, 5.0),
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

## The hedge on a tile it leaves on the sides `links`; `low` is the one round a square. A straight piece has three
## pictures, `turn` 0 to 2. An end of the high one leaves room for a gatepost, which stands 8 px along a hedge running
## across, or 11 along one running up, from the middle of its tile.
static func hedge(links: int, low: bool, turn := 0) -> StringName:
	var straight := links == WEST | EAST or links == NORTH | SOUTH
	return picture(StringName(_hedge_name(links, low) + ("_%s" % "abc"[turn % 3] if straight else "")))

## What the hedge on that tile throws on its own tile and on those beside it. No two pieces' lie over each other, but for
## the first piece south of a northeast corner, which is `under_a_corner`. An end's has its gatepost's in it.
static func hedge_shadow(links: int, low: bool, under_a_corner := false) -> StringName:
	return shadow(StringName(_hedge_name(links, low) + ("_inner" if under_a_corner else "")))

static func _hedge_name(links: int, low: bool) -> String:
	return ("hedge_low_%s" if low else "hedge_%s") % _HEDGES[links]

## The moving water of `fountain` or `fountain_large`, laid over it.
static func water(fountain: StringName, frame: int) -> StringName:
	return picture(StringName("%s_water_%d" % [fountain, frame % WATER_FRAMES]))

## One picture of the breath of wind `breath`, laid over the pond.
static func ripple(breath: StringName, frame: int) -> StringName:
	return picture(StringName("pond_ripple_%s_%d" % [breath, frame]))

## The opening of the wide round toward `side` (`n`, `s`, `w`, `e`), laid over it where a path meets it.
static func opening(side: StringName) -> StringName:
	return picture(StringName("round_wide_%s" % side))

## The gravel of a way in on that side of a park, with its row of setts.
static func way_in(side: StringName) -> StringName:
	return picture(StringName("way_in_%s" % side))

## The clump of reeds `clump`, a thing of its own that stands before whoever is north of it.
static func reeds(clump: StringName) -> StringName:
	return picture(StringName("pond_reeds_%s" % clump))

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
