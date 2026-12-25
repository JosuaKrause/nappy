class_name GroundTiles
extends RefCounted
## Chooses the source of every ground cell: which floor it has, whether it is cracked today and how badly, and which curb
## runs on it, so that a route can have its own tinted. What lies on the floor, a road's line and a crossing among it, is
## `GroundPaving`'s to place.
##
## Source ids are those of `assets/ground_tileset.tres`; a cracked source and a curb have none there, since each is drawn as
## its floor (`GroundPieces`) with a picture over it.

const ROAD := 0
const SIDEWALK := 7
const SIDEWALK_KERB_N := 8
const SIDEWALK_KERB_S := 9
const SIDEWALK_KERB_E := 10
const SIDEWALK_KERB_W := 11
const GRASS := 12
## The two soft floors a playground may have: rubber poured in one piece, and rubber tiles.
const PLAY_POURED := 13
const PLAY_TILES := 36
const PLAY_FLOORS: Array[int] = [PLAY_POURED, PLAY_TILES]
const ALLEY := 14
const PLAZA := 15
const STOOP := 16
const FOREST := 17
const QUIET_SQUARE := 18
const COURTYARD := 19
const SPOILED := 20
const SIDEWALK_KERB_MAIN_N := 26
const SIDEWALK_KERB_MAIN_S := 27
const SIDEWALK_KERB_MAIN_E := 28
const SIDEWALK_KERB_MAIN_W := 29
const PRECINCT := 30

## The land the city stops at. These are the **only** sources no `GameEnums.TileType` maps
## to, and that is deliberate: they are painted outside `map.size_in_tiles()` by
## `City._paint_outside_the_map` and nothing in the game can stand on them, so giving them tile
## types would put entries nobody can reach into every `match` that walks the enum — and
## into `Tile.is_walkable`, which is the one place a mistake would be silent and expensive.
##
## See `City._paint_outside_the_map` for which side gets which.
##
## No tile set source carries `WATER`: the ground draws a water cell on the south water's surfaces
## (`SceneryWater`), never in its regions.
const WATER := 31
## The sea wall: its coping at the promenade's level and its face dropping a tile
## to the water, which begins on the row south of it. Its picture comes round every 320 px.
const BULKHEAD := 32
## The fence round the city at the west, leaning out at its head, and the same turned over at the east.
const FENCE := 33
const FENCE_EAST := 37
## The mountainside: its foot, with the low wall along the sidewalk, is one picture 384 px high; further up, where
## only a view of the whole city reaches, what is above the wall on it repeats.
const MOUNTAIN := 34
const MOUNTAIN_FOOT := 35

## Two patterns at each of three damage levels, for the three tile types a day can crack, in the place of the *plain*
## road, sidewalk or alley alone: a curb, a crossing, the main road and the tiles at a road's line never crack. Which of its
## six pictures a level shows is `GroundPaving`'s lot; the pattern is what a scene recipe's list of cracks names.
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
			return _cracked(map, tile, day, ROAD, ROAD, _ROAD_CRACKS, _ROAD_CRACK_FACTOR) if _may_crack(map, tile) else ROAD
		GameEnums.TileType.CROSSING:
			return ROAD
		GameEnums.TileType.PARK:
			return GRASS
		GameEnums.TileType.PLAYGROUND:
			return play_floor_of(map, map.anchor_of(Vector2i(map.lattice().up().index_at(tile.x),
					map.lattice().across().index_at(tile.y))))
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

## The floor of the playground in the lot anchored at block `lot`: one or the other by the city's seed, half and half.
static func play_floor_of(map: CityMap, lot: Vector2i) -> int:
	# Drawn and not read off the hash's last bit, which is no more than the parity of the digits hashed.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("play_floor:%d:%d:%d" % [map.city_seed(), lot.x, lot.y])
	return PLAY_FLOORS[rng.randi_range(0, PLAY_FLOORS.size() - 1)]

## Picks a cracked replacement for `source`, or leaves it alone. `source` only ever becomes
## `plain` (`ROAD`, `SIDEWALK` or `ALLEY`) here — a kerb is a different source and
## passes straight through, which is what keeps a crack from ever eating it.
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

## Whether a road tile may crack: not on the main road, and not where the road's middle lies in the tile or on its edge,
## since the line is there and a crack never eats a marking. A junction has no line. Where the line itself lies is
## `GroundPaving`'s, in px of the street.
static func _may_crack(map: CityMap, tile: Vector2i) -> bool:
	var up := map.lattice().up()
	var across := map.lattice().across()
	var x := up.offset_at(tile.x)
	var y := across.offset_at(tile.y)
	if (x >= 0 and map.street_kind_at(true, tile) == GameEnums.StreetKind.MAIN) \
			or (y >= 0 and map.street_kind_at(false, tile) == GameEnums.StreetKind.MAIN):
		return false
	if x >= 0 and y >= 0:
		return true
	return not (x >= 0 and _is_at_the_middle(up, x) or y >= 0 and _is_at_the_middle(across, y))

## Whether the middle of `street` lies in its tile at `offset` or on that tile's edge.
static func _is_at_the_middle(street: StreetSection, offset: int) -> bool:
	var middle := street.width_px() * 0.5
	return street.px_of(offset) <= middle and middle <= street.px_of(offset + 1)
