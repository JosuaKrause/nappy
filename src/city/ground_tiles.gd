class_name GroundTiles
extends RefCounted
## Chooses the tile art for every ground cell.
##
## The city used to draw its ground with `draw_rect` and computed lines. That is now
## `assets/ground_tileset.tres`, and this is the single place that decides which tile a cell
## gets — kerbs, centre lines and crossings included, so those are authored art rather than
## geometry recomputed every redraw.
##
## Source ids mirror the order the tileset was built in. Keep them in step.

const ROAD := 0
const ROAD_LINE_E := 1
const ROAD_LINE_W := 2
const ROAD_LINE_N := 3
const ROAD_LINE_S := 4
const CROSSING_V := 5
const CROSSING_H := 6
const SIDEWALK := 7
const SIDEWALK_KERB_N := 8
const SIDEWALK_KERB_S := 9
const SIDEWALK_KERB_E := 10
const SIDEWALK_KERB_W := 11
const GRASS := 12
const SAND := 13
const ALLEY := 14
const PLAZA := 15
const STOOP := 16
const FOREST := 17
const QUIET_SQUARE := 18
const COURTYARD := 19
const SPOILED := 20
const ROAD_MAIN := 21
const ROAD_MAIN_LINE_E := 22
const ROAD_MAIN_LINE_W := 23
const ROAD_MAIN_LINE_N := 24
const ROAD_MAIN_LINE_S := 25
const SIDEWALK_KERB_MAIN_N := 26
const SIDEWALK_KERB_MAIN_S := 27
const SIDEWALK_KERB_MAIN_E := 28
const SIDEWALK_KERB_MAIN_W := 29
const PRECINCT := 30

## The land the city stops at. These five are the **only** sources no `GameEnums.TileType` maps
## to, and that is deliberate: they are painted outside `map.size_in_tiles()` by
## `City._paint_outside_the_map` and nothing in the game can stand on them, so giving them tile
## types would put five entries nobody can reach into every `match` that walks the enum — and
## into `Tile.is_walkable`, which is the one place a mistake would be silent and expensive.
##
## See `City._paint_outside_the_map` for which side gets which.
##
## No tile set source carries `WATER`: the ground draws a water cell on the south water's surfaces
## (`SceneryWater`), never in its regions.
const WATER := 31
## The sea wall, an opaque tile: its coping at the promenade's level and its face dropping a tile
## to the water, which begins on the row south of it (`art/tiles/bulkhead.svg`).
const BULKHEAD := 32
const FENCE := 33
const MOUNTAIN := 34
const SCREE := 35
const CROSSING_MAIN_N := 36
const CROSSING_MAIN_S := 37
const CROSSING_MAIN_W := 38
const CROSSING_MAIN_E := 39

## Two patterns at each of three damage levels, for the three tile types a day can crack. Drop-in
## replacements for the *plain* road/sidewalk/alley source alone — a kerb, a road line, a crossing
## and the main road keep their own markings, since no cracked variant of those exists and none
## should: the milestone asked for variety and gradient on the ground she actually walks, not a
## second edge-marking family to keep in step with the first.
const ROAD_CRACKED_HAIRLINE_A := 40
const ROAD_CRACKED_HAIRLINE_B := 41
const ROAD_CRACKED_CRACKED_A := 42
const ROAD_CRACKED_CRACKED_B := 43
const ROAD_CRACKED_BROKEN_A := 44
const ROAD_CRACKED_BROKEN_B := 45
const SIDEWALK_CRACKED_HAIRLINE_A := 46
const SIDEWALK_CRACKED_HAIRLINE_B := 47
const SIDEWALK_CRACKED_CRACKED_A := 48
const SIDEWALK_CRACKED_CRACKED_B := 49
const SIDEWALK_CRACKED_BROKEN_A := 50
const SIDEWALK_CRACKED_BROKEN_B := 51
const ALLEY_CRACKED_HAIRLINE_A := 52
const ALLEY_CRACKED_HAIRLINE_B := 53
const ALLEY_CRACKED_CRACKED_A := 54
const ALLEY_CRACKED_CRACKED_B := 55
const ALLEY_CRACKED_BROKEN_A := 56
const ALLEY_CRACKED_BROKEN_B := 57

## `[level][pattern]`, level 0 hairline through 2 broken — the order `_cracked()` picks from.
const _ROAD_CRACKS := [[ROAD_CRACKED_HAIRLINE_A, ROAD_CRACKED_HAIRLINE_B],
	[ROAD_CRACKED_CRACKED_A, ROAD_CRACKED_CRACKED_B],
	[ROAD_CRACKED_BROKEN_A, ROAD_CRACKED_BROKEN_B]]
const _SIDEWALK_CRACKS := [[SIDEWALK_CRACKED_HAIRLINE_A, SIDEWALK_CRACKED_HAIRLINE_B],
	[SIDEWALK_CRACKED_CRACKED_A, SIDEWALK_CRACKED_CRACKED_B],
	[SIDEWALK_CRACKED_BROKEN_A, SIDEWALK_CRACKED_BROKEN_B]]
const _ALLEY_CRACKS := [[ALLEY_CRACKED_HAIRLINE_A, ALLEY_CRACKED_HAIRLINE_B],
	[ALLEY_CRACKED_CRACKED_A, ALLEY_CRACKED_CRACKED_B],
	[ALLEY_CRACKED_BROKEN_A, ALLEY_CRACKED_BROKEN_B]]

## The eight kerb sources a route may run along — ordinary and main-road, all four directions.
## `City.tint_the_route()` walks this list rather than a range, and `GroundLayers.
## build_tile_set()` registers this list's twins (`ROUTE_KERB_TWIN`), so the painter and the
## builder cannot come to disagree about which sources the route tint applies to. A route never
## runs alongside the main road (`RouteTree`, "the main road"), so in practice only the ordinary
## four ever qualify at corridor depth zero; the set is stated in full anyway, because the rule is
## "a kerb source on an inside street" and not a list of which kerbs a route happens to use today.
const ROUTE_KERB_SOURCES := [
	SIDEWALK_KERB_N, SIDEWALK_KERB_S, SIDEWALK_KERB_E, SIDEWALK_KERB_W,
	SIDEWALK_KERB_MAIN_N, SIDEWALK_KERB_MAIN_S, SIDEWALK_KERB_MAIN_E, SIDEWALK_KERB_MAIN_W,
]

## Each kerb source's tinted twin (M145's route cast — see `GroundLayers.build_tile_set()`, which
## composites the twin's texture, and `City.tint_the_route()`, which paints it). The ids are
## the first free of everything else `build_tile_set` assigns a source id: 58 is one past the last
## damage source, `ALLEY_CRACKED_BROKEN_B` (57).
const ROUTE_KERB_TWIN := {
	SIDEWALK_KERB_N: 58, SIDEWALK_KERB_S: 59, SIDEWALK_KERB_E: 60, SIDEWALK_KERB_W: 61,
	SIDEWALK_KERB_MAIN_N: 62, SIDEWALK_KERB_MAIN_S: 63, SIDEWALK_KERB_MAIN_E: 64,
	SIDEWALK_KERB_MAIN_W: 65,
}

## A road's whole center line on one tile, for the middle tile of a road with an odd number of them, on
## a street running up the screen and on one running across it. No tile set source carries these: each is
## laid as the two halves of its line (`GroundPieces.halves_of()`), so it has no picture of its own.
const ROAD_MIDDLE_UP := 66
const ROAD_MIDDLE_ACROSS := 67
const ROAD_MAIN_MIDDLE_UP := 68
const ROAD_MAIN_MIDDLE_ACROSS := 69

## The tinted twin for a kerb source, or -1 if `source` is not one of `ROUTE_KERB_SOURCES`.
static func route_twin_of(source: int) -> int:
	return ROUTE_KERB_TWIN.get(source, -1)

## How far into `Tuning.degradation_for(day)` each base type starts cracking. **Pavement before
## road** — she walks the pavement and looks at it, the carriageway is behind her — so the
## sidewalk (and the alley behind it, already the back of the block) read the curve at face value
## while the road needs it further along before the same tile qualifies.
const _SIDEWALK_CRACK_FACTOR := 1.0
const _ALLEY_CRACK_FACTOR := 1.0
const _ROAD_CRACK_FACTOR := 0.6

## Tileset source id for a cell, or -1 where no ground should be drawn at all. `day` is today's —
## the crack level a tile shows follows `Tuning.degradation_for(day)`.
static func source_for(map: CityMap, tile: Vector2i, day: int) -> int:
	match map.tile_at(tile):
		GameEnums.TileType.BUILDING:
			return -1  # A building covers its whole lot; nothing shows through.
		GameEnums.TileType.SIDEWALK:
			return _cracked(map, tile, day, _sidewalk_variant(map, tile), SIDEWALK,
					_SIDEWALK_CRACKS, _SIDEWALK_CRACK_FACTOR)
		GameEnums.TileType.ROAD:
			return _cracked(map, tile, day, _road_variant(map, tile), ROAD,
					_ROAD_CRACKS, _ROAD_CRACK_FACTOR)
		GameEnums.TileType.CROSSING:
			return _crossing_variant(map, tile)
		GameEnums.TileType.PARK:
			return GRASS
		GameEnums.TileType.PLAYGROUND:
			return SAND
		GameEnums.TileType.ALLEY:
			return _cracked(map, tile, day, ALLEY, ALLEY, _ALLEY_CRACKS, _ALLEY_CRACK_FACTOR)
		GameEnums.TileType.SQUARE:
			return PLAZA
		GameEnums.TileType.HOME:
			return STOOP
		GameEnums.TileType.FOREST:
			return FOREST
		GameEnums.TileType.QUIET_SQUARE:
			return QUIET_SQUARE
		GameEnums.TileType.COURTYARD:
			return COURTYARD
		GameEnums.TileType.SPOILED:
			return SPOILED
		_:
			return -1

## Picks a cracked replacement for `source`, or leaves it alone. `source` only ever becomes
## `plain` (`ROAD`, `SIDEWALK` or `ALLEY`) here — a kerb or a road line is a different source and
## passes straight through, which is what keeps a crack from ever eating a marking.
##
## Deterministic per tile from the city's own seed, not the day: `severity` is a tile's fixed
## place in the queue, rolled once, and only how much of `Tuning.degradation_for(day) * factor`
## has passed it decides whether it shows yet and how far. A tile that has already crossed
## `severity` at a lower day stays cracked — the share only ever grows — and the level itself
## gets worse as the scaled density pushes further past where the tile sits, which is the
## gradient in time the milestone asked for; the pattern (`a`/`b`) is a second, independent roll,
## so which half of a level's variety a tile gets does not correlate with how bad the crack is.
##
## **A stretch draws the recipe's cracks instead** (`CityMap.stretch_crack_at()`): a task scene is
## authored, so which tiles are cracked and how badly is what the recipe lists, not a roll on the
## seed. `crack_at()` is the roll, for the tool that drafts the list.
static func _cracked(map: CityMap, tile: Vector2i, day: int, source: int, plain: int,
		levels: Array, factor: float) -> int:
	if source != plain:
		return source
	if map.has_stretch():
		var listed: Variant = map.stretch_crack_at(tile)
		if listed == null:
			return source
		var crack: Vector2i = listed
		return levels[crack.x][crack.y]
	var scaled := Tuning.degradation_for(day) * factor
	if scaled <= 0.0:
		return source
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crack:%d:%d:%d" % [map.city_seed(), tile.x, tile.y])
	var severity := rng.randf()
	if severity > scaled:
		return source
	var pattern := 0 if rng.randf() < 0.5 else 1
	var level := 2
	if severity > scaled * (2.0 / 3.0):
		level = 0
	elif severity > scaled * (1.0 / 3.0):
		level = 1
	return levels[level][pattern]

## The crack the seeded roll gives `tile` today, as `Vector2i(level, pattern)` into the damage
## levels `_cracked()` picks from, or `Vector2i(-1, -1)` for a tile it leaves whole — what a
## stretch recipe lists for the tile (`CityMap.stretch_crack_at()`). Asked of the witness, never of
## the recipe's own list.
static func crack_at(map: CityMap, tile: Vector2i, day: int) -> Vector2i:
	var source := source_for(map, tile, day)
	for levels: Array in [_ROAD_CRACKS, _SIDEWALK_CRACKS, _ALLEY_CRACKS]:
		for level in levels.size():
			var at: int = (levels[level] as Array).find(source)
			if at >= 0:
				return Vector2i(level, at)
	return Vector2i(-1, -1)

## The kerb runs along the pavement's edge against the carriageway — but only alongside a
## block. Through a junction there is no kerb, because that is the mouth of the junction.
##
## Two exceptions, and both are a street kind saying what it is. A **pedestrianised** corridor is
## brick from frontage to frontage: no kerb, because there is nothing on the other side of it to
## step down to. A **main road** keeps its kerb and adds the doubled clearway marking, so a
## pavement says which street it belongs to even when the road itself is off-screen.
static func _sidewalk_variant(map: CityMap, tile: Vector2i) -> int:
	var x := map.lattice().up().offset_at(tile.x)
	var y := map.lattice().across().offset_at(tile.y)
	var x_kind := map.street_kind_at(true, tile)
	var y_kind := map.street_kind_at(false, tile)
	if (x >= 0 and x_kind == GameEnums.StreetKind.PEDESTRIAN) \
			or (y >= 0 and y_kind == GameEnums.StreetKind.PEDESTRIAN):
		return PRECINCT

	var main: bool

	# In a vertical corridor, running alongside a block.
	if x >= 0 and y < 0:
		var curbs := map.lattice().up().curb_lanes()
		main = x_kind == GameEnums.StreetKind.MAIN
		if x == curbs[0]:
			return SIDEWALK_KERB_MAIN_E if main else SIDEWALK_KERB_E
		if x == curbs[1]:
			return SIDEWALK_KERB_MAIN_W if main else SIDEWALK_KERB_W
	# In a horizontal corridor, running alongside a block.
	if y >= 0 and x < 0:
		var curbs := map.lattice().across().curb_lanes()
		main = y_kind == GameEnums.StreetKind.MAIN
		if y == curbs[0]:
			return SIDEWALK_KERB_MAIN_S if main else SIDEWALK_KERB_S
		if y == curbs[1]:
			return SIDEWALK_KERB_MAIN_N if main else SIDEWALK_KERB_N
	return SIDEWALK

## The center line runs down the road's middle, whatever its tiles: where the middle is the seam between
## two of them, each carries half of the line, and where it lies inside one, the middle tile of an odd
## number, that tile carries all of it and the others are plain. Junctions get plain asphalt: a center
## line does not run through one.
##
## A main road is the same geometry in a darker asphalt with an unbroken double line, and the
## carriageway is the half of the difference that has to read from a distance — it is what a
## player sees before she sees the traffic on it.
static func _road_variant(map: CityMap, tile: Vector2i) -> int:
	var up := map.lattice().up()
	var across := map.lattice().across()
	var x := up.offset_at(tile.x)
	var y := across.offset_at(tile.y)
	var x_main := map.street_kind_at(true, tile) == GameEnums.StreetKind.MAIN
	var y_main := map.street_kind_at(false, tile) == GameEnums.StreetKind.MAIN

	var line := -1
	if x >= 0 and y < 0:
		line = _center_line(up, x, ROAD_MAIN_LINE_E, ROAD_MAIN_LINE_W, ROAD_MAIN_MIDDLE_UP) if x_main \
				else _center_line(up, x, ROAD_LINE_E, ROAD_LINE_W, ROAD_MIDDLE_UP)
	elif y >= 0 and x < 0:
		line = _center_line(across, y, ROAD_MAIN_LINE_S, ROAD_MAIN_LINE_N, ROAD_MAIN_MIDDLE_ACROSS) if y_main \
				else _center_line(across, y, ROAD_LINE_S, ROAD_LINE_N, ROAD_MIDDLE_ACROSS)
	if line >= 0:
		return line
	# Off the middle, inside a junction, or a stretch of main-road carriageway where a side street's
	# zebra would have been. Either way it is the main road's own surface if either corridor is one.
	return ROAD_MAIN if (x_main and x >= 0) or (y_main and y >= 0) else ROAD

## Which part of `street`'s center line the tile at `offset` across it carries: `before` where the road's
## middle is the tile's high edge, `after` where it is its low one, `whole` where it lies inside the tile,
## and -1 where the tile is away from it. The two sidewalks are alike, so the road's middle is the street's.
static func _center_line(street: StreetSection, offset: int, before: int, after: int, whole: int) -> int:
	var middle := street.width_px() * 0.5
	var low := street.px_of(offset)
	var high := street.px_of(offset + 1)
	if high == middle:
		return before
	if low == middle:
		return after
	return whole if low < middle and middle < high else -1

## A crossing is where a carriageway passes over the *other* corridor's pavement, so the
## road's axis is whichever of the two offsets is on the carriageway.
##
## **On the main road it is not a zebra**, and that is a rule rather than a decoration. A zebra
## means *the traffic gives way to you*, and on the spine it does not — what stops it is the light,
## which is the whole contract of the signals check in `tests/test_tuning_fairness.gd`. Zebra paint there contradicts the rule at
## every junction of the one street where getting it wrong ends the day.
##
## What stands in its place is **two dotted lines** and not nothing: paint the crossing away and a
## walker crossing a side street is standing on open carriageway, when the one thing a zebra is for
## is saying where a person on a road is meant to be. The tile type is unchanged for that reason —
## every rule that reads `CROSSING`, from the traffic's give-way scan to where an event may stand,
## goes on meaning what it meant. Only the picture moved.
##
## The two lines run **along the way she is crossing**, one at each edge of the two-tile band, so
## each tile carries the one on its own outer side: the low tile of a pavement band the low line
## (`StreetSection.into_sidewalk()`).
static func _crossing_variant(map: CityMap, tile: Vector2i) -> int:
	var up := map.lattice().up()
	var across := map.lattice().across()
	var across_x := up.is_road(up.offset_at(tile.x))
	# The dotted-line paint belongs to the **junction**, not the arm being crossed: one light
	# governs every crossing where the spine meets a side street, so a crossing at that junction
	# reads the same whichever of the two corridors it actually happens to cross. Checked on
	# either corridor rather than only `across_x`'s, even though only the vertical one can answer
	# `MAIN` today — a main road is stated as "one axis" as a design fact about the city
	# (docs/CITY.md), not as a shortcut this predicate gets to take.
	var main := map.street_kind_at(true, tile) == GameEnums.StreetKind.MAIN \
			or map.street_kind_at(false, tile) == GameEnums.StreetKind.MAIN
	if not main:
		return CROSSING_V if across_x else CROSSING_H
	# The spine's last two tiles before the tunnel are the border junction's outward crossing, and
	# they are drawn as the road they lead on to rather than as a crossing: the picture in the mouth
	# of a tunnel is asphalt going into the dark, and the border paints these same tiles onward
	# under the portal, where crossing paint would be a ladder lying in the road. The tile type is
	# untouched — a walker on the outer pavement still crosses here — only the picture changes.
	# **The bridge end keeps its crossing paint.** The same two tiles lead on to the deck, and
	# there the crossing is a real crossing in the open, in front of a bridge anybody can see the
	# far side of; the tunnel is the one place the paint contradicts the picture.
	if across_x and tile.y < across.road_start():
		return _road_variant(map, tile)
	if across_x:
		# A north-south carriageway: she crosses east to west, so the lines run that way.
		return CROSSING_MAIN_N if across.into_sidewalk(across.offset_at(tile.y)) == 0 \
				else CROSSING_MAIN_S
	return CROSSING_MAIN_W if up.into_sidewalk(up.offset_at(tile.x)) == 0 \
			else CROSSING_MAIN_E
