class_name Building
extends StaticBody2D
## A 2.5D extruded block, assembled from 32px facade and roof tiles.
##
## The node origin is the SOUTH edge centre of the lot, so y-sorting against the player
## uses the same ground plane the collision does. The lot spans local y in [-depth, 0].
##
## The building's drawn mass fills its lot: the front wall takes the southern
## `_height` px and the roof takes what is left. That is what an oblique view of a taller
## building actually looks like — more wall, less roof — and it keeps every extrusion off
## the *ground* the player walks on, **but for the roof's far edge, which reaches a little over
## the sidewalk behind the building** (`reach_over_the_sidewalk()`), so whoever walks right behind it
## is partly behind the roof. Only the picture reaches: the body, the ground and the shadows on it stay
## where the lot is.
##
## **A building stands among the world's y-sorted entities at its origin, walls and roof as one
## picture** (docs/CITY.md, "Rendering"). The mass extends a whole block north of that origin, so
## whatever stands with its feet north of the lot's south edge, beside the building or behind it, is
## hidden by the wall and the roof as far as its picture reaches over the lot, and whatever stands
## south of it, in front of the wall, is drawn over both. Roof equipment (`RoofObject`) and the
## power station's stacks (`StationStack`) are children of the building, so they sort with it and
## rise past the lot over whatever stands behind it.
##
##                 ┌──────────┐  the roof's reach over a sidewalk
##      lot top ─▶ ├──────────┤  roof   y = -depth .. -height
##                 ├──────────┤
##                 │          │  wall   y = -height .. 0
##   origin (0,0)  └──────────┘
##
## Both bands are whole tiles. Heights used to be continuous floats, which meant a facade
## tile had to be stretched to fit; snapping to the tile grid is what lets the art be
## authored art. It also makes the old "a roof always shows" clamp exact rather than
## approximate — see `wall_tiles()`.
##
## Fills are authored near-white and multiplied by the variant's colour; edges, plinth and
## windows are overlays drawn at full colour on top. That is why a corner cell needs no
## dedicated corner tile: it simply takes two edge overlays and the parapet turns.
##
## **A column with no walkable ground directly south of it has no ground floor** —
## `_covered_ground_cols` — and whichever building stands there instead draws its own roof further
## north over it, `_roof_extension_rows` deep past its own lot's own north edge and as far as its own
## house is high (`rows_up_the_wall_of()`): to the roof line of a house as high as itself or lower, and
## to a floor line of a higher one, whose upper floors go on above it. So the two read as built against
## each other rather than as a floating wall with nobody able to stand in front of it. See each
## property's own doc.

const TILE := float(Tuning.TILE_SIZE)
## What rounding may leave of a cell in a lot that is a whole number of them.
const _HAIR := 0.001

## How far the collision body's own north edge sits south of the lot's own north edge — the top
## of the wall in this projection, which is ground she may step a little way into rather than a
## wall she stops a tile short of. *(2026-09-11, the player, PLAYTEST-57.md: "also allow going in
## a little bit for northern edges of roofs.")* 6px, pinned here and open to overturn. The south
## edge is untouched: `_rebuild()` shrinks the shape's half depth by half of this and shifts the
## shape's centre south by the same half, so the south edge (the lot's own kerb, where the
## building meets the street) stays exactly where it was.
const NORTH_EDGE_INSET := 6.0

const WALL_EDGE_W := &"buildings/wall_edge_w"
const WALL_EDGE_E := &"buildings/wall_edge_e"
const ROOF := &"buildings/roof"
const ROOF_EDGE_N := &"buildings/roof_edge_n"
const ROOF_EDGE_S := &"buildings/roof_edge_s"
const ROOF_EDGE_W := &"buildings/roof_edge_w"
const ROOF_EDGE_E := &"buildings/roof_edge_e"
## The four parapet overlays as flags, the answer `_roof_cell_edges()` gives for one roof cell.
const ROOF_EDGE_BIT_N := 1
const ROOF_EDGE_BIT_S := 2
const ROOF_EDGE_BIT_W := 4
const ROOF_EDGE_BIT_E := 8

## The share of a lived-in house's windows that show a light in full day, and at the day's last light. The
## lights go on one after another between the two (`show_daylight()`).
const LIT_BY_DAY := 0.12
const LIT_AT_DUSK := 0.62

# ------------------------------------------------------------------- fronts ---
# A house's front is put together from the kit's parts (`HouseFront`, `CityKit`): what each bay of it
# has is decided here, and which part covers which there. Only the bricks take the house's color
# (`Palette.building_wall()`); every other part is laid in its own. The roof, the power station and a
# yard's low building are drawn in tiles from the `buildings` page.

# ------------------------------------------------------------- power station ---
# The power station is a big building drawn as two parts: a hall over its door block and the
# street it was built across, with the front door on its facade and two stacks on its roof, and a
# fenced transformer yard over its other block, drawn as ground with the yard's upright things
# standing on it rather than as wall and roof. The collision is the whole lot either way — the
# yard is fenced, not walkable. The stacks are pictures of their own standing on the building
# (`StationStack`, `stand_on_roof()`), and rise past the lot's north edge.

const POWER_STATION_DOOR := &"buildings/power_station_door"
const POWER_STATION_STACK := &"buildings/power_station_stack"
const POWER_STATION_YARD := &"buildings/power_station_yard"
const POWER_STATION_WALL := &"buildings/power_station_wall"
const POWER_STATION_BASE := &"buildings/power_station_base"
const POWER_STATION_CLERESTORY := &"buildings/power_station_clerestory"
## The same band with the hall lit inside, registering with it exactly: dim, since a turbine hall
## at night is lit for the men on shift rather than for anybody outside. Drawn only on the last
## night and only while the city has power — see `_clerestory_texture()` — so the hall is seen to go
## out with everything else.
const POWER_STATION_CLERESTORY_LIT := &"buildings/power_station_clerestory_lit"
## Where the two stacks stand on the hall's roof, as a column counted from the hall's own west end
## and a roof row counted from the south. Taste, open to overturn. Farthest first, since the stacks
## are drawn in this order (`stack_feet()`).
const _STACK_CELLS: Array[Vector2i] = [Vector2i(9, 2), Vector2i(4, 1)]

## How many kinds of shop there are.
const _GOODS_SOLD := CityKit.Goods.SIGNS + 1
## The share of shops with an awning; the others stand under a board with lamps.
const STOREFRONT_AWNING_SHARE := 0.5
## Share of `RESIDENTIAL` buildings tall enough for one (`FIRE_ESCAPE_MIN_FLOORS`) that get a
## fire escape at all.
const FIRE_ESCAPE_SHARE := 0.3
## A front with fewer floors than this carries no fire escape: it hangs from the first floor over the ground
## floor, so a house of one has nowhere to hang it.
const FIRE_ESCAPE_MIN_FLOORS := 2
## How many bays an escape hangs over.
const FIRE_ESCAPE_BAYS := 2
## Share of any one balcony — a stair piece or the ground-floor platform, on either escape a front
## carries — that shows the potted-plant picture, rolled independently balcony by balcony rather
## than once for the whole escape. *(2026-09-23, the player, PLAYTEST-124.md statement 19: "the
## flower pot version should be chosen at random.")* A third reads as lived-in without turning busy.
const FIRE_ESCAPE_POT_SHARE := 1.0 / 3.0
## How many bays apart the first bays of two escapes on one front stand at least: their own two and one between.
const FIRE_ESCAPES_APART := FIRE_ESCAPE_BAYS + 1
## How many variants in a row share a door's color: no divisor of the wall colors' count, or every yellow house
## would have the same door.
const DOOR_TURNS_AFTER := 7
## The doors a house that is no workshop has, by its variant.
const _STREET_DOORS: Array[CityKit.Door] = [CityKit.Door.GREEN, CityKit.Door.BLACK, CityKit.Door.BLUE]
## The share of windows boarded up or broken once the city has fallen as far as it does.
const _BROKEN_WINDOW_SHARE := 0.12
## Of the windows with nobody behind them, the share that is boarded and not broken.
const _BOARDED_OF_BROKEN := 0.7
## How far up its door the point of a way in is (`way_in_local_point()`), in pixels over the ground
## line: half a tile. **Not half a floor**: it is where a touch made from the sidewalk is measured to
## (`door_reach()`, worked out from it), so it stays as near the sidewalk as it is
## whatever a floor's height is, and is on the door of any.
const WAY_IN_HEIGHT := TILE * 0.5
## Share of a front wide enough for a second escape (`_second_escape_min_bays()`, and already
## carrying the first) that rolls one.
const SECOND_FIRE_ESCAPE_SHARE := 0.4
## Share of a `LIVED_IN` commercial storefront that has gone shuttered by the time
## `Tuning.degradation_for(day)` reaches 1.0 — read against each cell's own fixed severity roll
## the same way `GroundTiles._cracked()` reads the ground's. A `BOARDED` block ignores this and
## shutters every storefront outright; this is the ordinary street closing a few shops early.
const AMBIENT_SHUTTER_SHARE := 0.3

# ------------------------------------------------------------- roof furniture ---
# One roof unit per interior cell: never on the perimeter row or column, so nothing overhangs
# the silhouette the parapet and edge tiles already draw. City-owned roof objects are placed in
# Entities at their feet, because tall art can reach into the walkable row north of its roof.

const VENT_HOUSING := &"illustrated/roof-equipment/industrial_vent"
const VENT_ROTOR := &"props/industrial_vent_rotor"
const VENT_ROTOR_B := &"props/industrial_vent_rotor_b"
## The generated housing's circular opening, relative to its new 44×44 canvas.
const VENT_ROTOR_RECT := Rect2(22, 15, 14, 14)
const HVAC_A := &"illustrated/roof-equipment/hvac_large"
const HVAC_B := &"illustrated/roof-equipment/condenser"
const DUCT_RUN := &"illustrated/roof-equipment/duct_run"
const SKYLIGHT_A := &"illustrated/roof-equipment/skylight_long"
const SKYLIGHT_B := &"illustrated/roof-equipment/skylight_pyramid"
const VENT_STACK := &"illustrated/roof-equipment/vent_stack"
const WATER_TANK := &"illustrated/roof-equipment/water_tank"
const SERVICE_BULKHEAD := &"illustrated/roof-equipment/service_bulkhead"
const EXHAUST_FAN := &"illustrated/roof-equipment/exhaust_fan"
const PIPE_MANIFOLD := &"illustrated/roof-equipment/pipe_manifold"
## Every picture of a thing on a roof that casts its own outline as its shadow (`RoofSilhouettes`); a
## duct section is cut from its picture and casts the ground it covers.
const CASTS_ITS_OUTLINE: Array[StringName] = [VENT_HOUSING, HVAC_A, HVAC_B, SKYLIGHT_A, SKYLIGHT_B,
	VENT_STACK, WATER_TANK, SERVICE_BULKHEAD, EXHAUST_FAN, PIPE_MANIFOLD, POWER_STATION_STACK]
## Relative equipment proportions: standalone pipes and fans are smaller than HVAC cabinets;
## the access room's door reads at the same height as a regular building doorway.
const STANDALONE_EQUIPMENT_SCALE := 2.0 / 3.0
const ACCESS_ROOM_SCALE := 4.0 / 3.0

## What stands on a roof. Existing values stay fixed because they are part of the seeded roof
## layout: removing the old separate corner may not reroll every water tank and skylight.
enum _Furniture { VENT = 0, HVAC_A = 1, HVAC_B = 2, DUCT_RUN = 3,
	_UNUSED_DUCT_CORNER = 4, SKYLIGHT_A = 5, SKYLIGHT_B = 6, VENT_STACK = 7,
	WATER_TANK = 8, SERVICE_BULKHEAD = 9, EXHAUST_FAN = 10, PIPE_MANIFOLD = 11 }
## Public recipe names are independent of the internal seeded layout enum.
const RECIPE_FURNITURE_KINDS := ["VENT", "HVAC_A", "HVAC_B", "DUCT_STRAIGHT", "DUCT_CORNER",
	"SKYLIGHT_A", "SKYLIGHT_B", "VENT_STACK", "WATER_TANK", "SERVICE_BULKHEAD",
	"EXHAUST_FAN", "PIPE_MANIFOLD"]

## Which units a district's roof may roll. Industrial ducts reserve connected interior cells
## before the remaining furniture is placed, sharing the same roof budget.
const _INDUSTRIAL_KINDS: Array = [_Furniture.HVAC_A, _Furniture.HVAC_B, _Furniture.VENT,
	_Furniture.VENT_STACK, _Furniture.EXHAUST_FAN, _Furniture.PIPE_MANIFOLD]
const _CIVIC_KINDS: Array = [_Furniture.SKYLIGHT_A, _Furniture.SKYLIGHT_B,
	_Furniture.SERVICE_BULKHEAD]
const _RESIDENTIAL_KINDS: Array = [_Furniture.WATER_TANK, _Furniture.WATER_TANK,
	_Furniture.WATER_TANK, _Furniture.VENT, _Furniture.SERVICE_BULKHEAD,
	_Furniture.EXHAUST_FAN, _Furniture.PIPE_MANIFOLD]
const _KINDS_BY_DISTRICT := {
	GameEnums.BlockPurpose.INDUSTRIAL: _INDUSTRIAL_KINDS,
	GameEnums.BlockPurpose.CIVIC: _CIVIC_KINDS,
	GameEnums.BlockPurpose.RESIDENTIAL: _RESIDENTIAL_KINDS,
	GameEnums.BlockPurpose.COMMERCIAL: _RESIDENTIAL_KINDS,
}
## A one-cell fallback per district. Each named PNG is at most 32px wide at its roof foot, so a
## narrow roof or a shuffled last cell keeps the ordinary-unit count without overlapping a base.
const _COMPACT_KINDS_BY_DISTRICT := {
	GameEnums.BlockPurpose.INDUSTRIAL: [_Furniture.HVAC_B, _Furniture.EXHAUST_FAN],
	GameEnums.BlockPurpose.CIVIC: [_Furniture.SKYLIGHT_B],
	GameEnums.BlockPurpose.RESIDENTIAL: [_Furniture.EXHAUST_FAN],
	GameEnums.BlockPurpose.COMMERCIAL: [_Furniture.EXHAUST_FAN],
}

## Share of a district's interior cells that carry a unit at all — the count the milestone asked
## to scale with the footprint, stated as a density rather than a fixed number so a wide roof
## carries more of them than a narrow one without a second table to keep in step with the first.
const _FURNITURE_DENSITY := {
	GameEnums.BlockPurpose.INDUSTRIAL: 0.4,
	GameEnums.BlockPurpose.CIVIC: 0.22,
	GameEnums.BlockPurpose.RESIDENTIAL: 0.15,
	GameEnums.BlockPurpose.COMMERCIAL: 0.15,
}

## The fixed cosmetic cadence the vent keeps after its housing becomes a feet-anchored object.
const VENT_FRAME_INTERVAL := 1.4

## Lot size in px: x = width, y = depth (how far north it extends).
var _footprint := Vector2(96.0, 96.0)

## How the front is divided into bays and floors: what a window's column, a shop's width, a floor's
## height and the row a fire escape's balcony stands on are counted in. Handed in as the building is
## made, the one the city divides every front by; a building makes none of its own. The wall and the
## roof stay in tiles, and so do `columns()` and `wall_tiles()`, which say how many.
var _grid: FrontGrid

## **How far a touch at a door reaches from the door's point** (`CityFronts.way_in_behind()`): the whole tile
## of sidewalk in front of the door, its bottom corners included, for day 8's burnt building and the last
## night's station. *(sandy-egret: "or better to the door but the acceptance radius centered at the door should
## have a large enough radius for half the sidewalk to be covered".)* The sidewalk is two tiles
## (`StreetLattice.sidewalk()`), so its near half is the one frontage-lane tile below the door. **Every front
## faces down the screen**, so that is a tile of a street running across, as deep as that street's sidewalk
## makes it: the door's point is `door_over_frontage()` above its middle, so its far corners are half a tile
## across and half its depth more down, √(16² + 48²) ≈ 50.6px where it is 32px deep. Straight in front of the
## door that reaches 2.6px past the line between the frontage lane and the kerb lane and no further, so the
## kerb lane's far side and the street never count. A way in on a column line rather than a column's middle (a
## storefront pair, a portico on an even-width front) covers the frontage lane a tile either side of the line,
## less those two tiles' outer far corners.
static func door_reach(lattice: StreetLattice) -> float:
	return Vector2(TILE * 0.5, door_over_frontage(lattice) + lattice.across().frontage_tile_px() * 0.5).length()

## How far a door's point stands over the middle of the frontage-lane tile below it: that tile's upper half,
## and how far up the door its point is (`WAY_IN_HEIGHT`). Worked out from the building's own number and the
## street's, so a door's point cannot move out of `door_reach()`, and the same on every front, since neither is
## a size of its bays or floors.
static func door_over_frontage(lattice: StreetLattice) -> float:
	return lattice.across().frontage_tile_px() * 0.5 + WAY_IN_HEIGHT

## A building whose front is divided into the bays and floors of `grid`, the city's.
func _init(grid: FrontGrid) -> void:
	_grid = grid

## Requested extruded height in px (`height()`). Snapped down to whole tiles, and always left at
## least one tile of roof on a lot two or more tiles deep, which every lot the city stands is
## (`CityMap.least_building_rows()`). Handed over with the lot's other facts by `stand_on()` or
## `draw_as()`.
var _height := 64.0

## Selects the roof colour and the window pattern (`look_variant()`), handed over by `stand_on()`
## or `draw_as()`.
var _variant := 0

## The block's own starting purpose — fixed for the run, the same fact `City._height_for` already
## reads — and what picks the roof furniture's district table. Never today's purpose: a requisitioned
## park does not change what is bolted to a roof. Handed over by `stand_on()` or `draw_as()`, and
## asked by `district()`.
var _district := GameEnums.BlockPurpose.RESIDENTIAL

## What has happened to this building's block. The footprint never changes — the street
## lattice and the block boundaries are fixed for the run — so a block that goes dark or
## burns says so here rather than by moving walls around.
enum Condition {
	LIVED_IN, ## Lights on after dark, as generated.
	BOARDED,  ## Nobody home. Every window dark.
	BURNT,    ## Burnt out: blackened, windows and doors gone, the parapet charred (`HouseFront.after_a_fire()`).
}

## Whether this building is the city's power station — see the section above, and
## `CityMap.power_station_blocks()`. `_station_door_col` and `_station_yard_cols` say where its parts are;
## all three are handed over at once by `dress_as_power_station()`, and asked by
## `is_power_station()`.
var _power_station := false

## The facade column the power station's door starts at (it is `CityMap.POWER_STATION_DOOR_TILES`
## wide), counted from the west end of the lot. Read only when `_power_station` is set.
var _station_door_col := 0

## The columns the transformer yard covers, as `(first, count)` from the west end of the lot — one
## whole block, the one without the door. Everything else is the hall.
var _station_yard_cols := Vector2i.ZERO

## Whether this building is the city's power station, which draws its own hall, yard and stacks in
## place of the ordinary front and roof.
func is_power_station() -> bool:
	return _power_station

## Makes this building the city's power station, before the city adds it: its door starts at facade
## column `door_col` and its transformer yard covers `yard_cols`, as `(first, count)`, both counted
## from the west end of the lot (see `_station_door_col` and `_station_yard_cols`). `City` dresses
## the one lot the station's mass stands on.
func dress_as_power_station(door_col: int, yard_cols: Vector2i) -> void:
	_power_station = true
	_station_door_col = door_col
	_station_yard_cols = yard_cols
	_rebuild()
	queue_redraw()

## Whether this building stands on her own block, where no fire escape hangs and nobody pastes: her building has a
## stair inside instead of an escape (the player, PLAYTEST-128.md: "the home building shouldn't have a fire escape (it
## has a double staircase inside)"). Set
## through `stand_on_home_block()` by `City._spawn_buildings()` from the building's own lot and
## `CityMap.home_block_coordinate()`, so every building on the home block counts, not only the one her door stands in
## (`_is_her_building`). The fire escape's roll still runs on every front regardless of this flag, and only whether it
## is kept depends on it, so flipping this never moves any other roll on `_build_front()`'s own stream. Flipping it
## after the front is built rebuilds the front (`_rebuild()`), so an escape rolled before does not survive it.
var _is_home_building := false
## Whether this lot is a front yard beside her steps, and on which side of them (`show_as_a_front_yard()`).
var _is_a_yard := false
var _yard_is_east := false

## Shows the lot as the front yard east or west of her steps in place of a building: its body stays, a lot a
## floor and a roof do not fit on.
func show_as_a_front_yard(east: bool) -> void:
	_is_a_yard = true
	_yard_is_east = east

func is_a_front_yard() -> bool:
	return _is_a_yard


## Whether this is her own building: the home-block lot her street door stands in front of. Handed
## over by `City._spawn_buildings()`, which works the lot out once (`City._is_door_lot()`), through
## `mark_as_her_building()`; `CityFronts` asks it through `is_her_building()`.
var _is_her_building := false

## The world-space x-span, `[min, max)`, of her street door when this is her building, else
## `Vector2.ZERO`. The door is the city's own picture, laid before the wall, and may straddle two bays; those
## have plain wall on the ground floor rather than a window showing around the door (PLAYTEST-124, statement 11).
var _door_span := Vector2.ZERO

## Tells the building whether it is her own (see `_is_her_building`) and, when it is, where her
## street door stands (`door_x_range`, `City._door_world_x_range()`): a rebuild, since both decide
## which windows there are to deal (`WindowDeal`).
func mark_as_her_building(hers: bool, door_x_range: Vector2) -> void:
	_is_her_building = hers
	_door_span = door_x_range if hers else Vector2.ZERO
	_rebuild()
	queue_redraw()

## Whether this is her own building, the lot her street door stands in front of.
func is_her_building() -> bool:
	return _is_her_building

## Per-column: true where the tile directly south of this front's own ground row is another
## building rather than walkable ground, so nobody can ever stand in front of that column, and that
## building's roof reaches up its wall (`docs/CITY.md`, "A front is district and block
## purpose"), over how many rows of it `_covered_rows` says; a column nothing covers stays false and
## keeps its facade. Set by `City`,
## read off `CityMap.is_walkable()` — the fixed lattice fact, never `is_open()`'s per-day closures,
## since "no purpose change may move a walkable tile" (the **city** skill) — so a covered column
## stays covered for the whole run and never for her own building, which `_spawn_buildings()` never
## asks this of. Sized to `columns()`, or empty for a front with nothing in front of it;
## `_is_covered()` reads an index past the end as false, the same "nobody told this building about
## one" convention `_windows`' own out-of-range read already uses. A geometry fact, not a roll, but
## the door's own column depends on it (`_build_entrance()` filters covered columns out of every
## tier), so `mark_covered_ground_cols()` rebuilds rather than only redrawing — before
## `add_child()`, where `City` already hands it over, that is a no-op, as `_rebuild()` is for any
## building outside the tree. `_draw()`
## skips what is covered of the column, wall and window alike — see `_roof_extension_rows` for
## what stands in its place.
var _covered_ground_cols: Array[bool] = []

## Per ground-floor column, whether another building's roof covers it rather than walkable ground
## standing in front of it (see `_covered_ground_cols`): a copy, empty for a front nobody told about
## any. `City.assign_roof_extensions()` reads it to find the roof that has to reach up to it.
func covered_ground_cols() -> Array[bool]:
	return _covered_ground_cols.duplicate()

## Per-column: true where another building's roof covers part of the column and walkable ground or
## another front the rest, as at the end of a lot laid over a street, whose tiles are wider than a
## column. Its facade is drawn, since part of it shows, with windows only on the floors over that roof
## (`_wall_shows_at()`) and nothing else standing in it (`_bay_is_open()`). Column -> how far, in px, the
## column would move to stand clear of the cover: its front lip is drawn along the part it would still lie over (`_part_still_under()`), so the lip ends where the cover begins.
var _partly_covered_cols: Dictionary[int, float] = {}

## Per column that is covered, whole or in part: how many rows of its wall, from the ground, the roofs in
## front lie over, `x` across all of the column and `y` somewhere in it. The two differ where a column stands
## behind houses of two heights, or behind one and open ground beside it. The wall is drawn from row `x`
## up and a window stands only from row `y` up. Empty, or short of a column, for one covered up to its head.
var _covered_rows: Array[Vector2i] = []

## Hands this front which of its ground-floor columns are covered, one entry per column (see
## `_covered_ground_cols`), which are in part (`_partly_covered_cols`), and how far up each is
## (`_covered_rows`), and rebuilds it, since the door's column depends on the first two.
func mark_covered_ground_cols(cols: Array[bool], in_part: Dictionary[int, float] = {},
		rows_up: Array[Vector2i] = []) -> void:
	_covered_ground_cols = cols
	_partly_covered_cols = in_part
	_covered_rows = rows_up
	_rebuild()

## Per column of the front, whether an alley or a courtyard's passage lies right before it. **A wall that faces
## one is no front** (inbox #2699: "alleyways wouldn't have doors... or windows?"): its ground floor is bricks, their
## stone foot and the rain pipes. A fact of the map, as `_covered_ground_cols` is, and empty or short of a column for ground
## a front stands on: a street, a court, a square, a park.
var _alley_cols: Array[bool] = []

## Hands this front which of its columns an alley or a courtyard's passage lies before, one entry per column
## (`_alley_cols`), and rebuilds it, since the door's bay depends on it.
func stand_at_an_alley(cols: Array[bool]) -> void:
	_alley_cols = cols
	_rebuild()

## Whether an alley or a courtyard's passage lies before column `col` (`_alley_cols`).
func _is_at_an_alley(col: int) -> bool:
	return _alley_cols[col] if col >= 0 and col < _alley_cols.size() else false

## **Whether `bay` is part of a plain wall**: any of its columns has an alley before it (`_is_at_an_alley()`).
func _bay_is_plain(bay: int) -> bool:
	return range(_grid.tiles_of_bays(bay), _grid.tiles_of_bays(bay + 1)).any(_is_at_an_alley)

## How many rows of column `col`'s wall, from the ground, another roof covers across all of it
## (`_covered_rows`): none in a column that is open or covered only in part.
func _rows_under_a_roof(col: int) -> int:
	if not _is_covered(col):
		return 0
	return mini(_covered_rows[col].x, wall_tiles()) if col < _covered_rows.size() else wall_tiles()

## The first row of column `col`'s wall that shows whole, none of it under another roof
## (`_covered_rows`).
func _first_whole_row(col: int) -> int:
	if not _is_covered(col) and not _is_partly_covered(col):
		return 0
	return mini(_covered_rows[col].y, wall_tiles()) if col < _covered_rows.size() else wall_tiles()

## **How many rows of the wall of `behind`, the house right behind this one, this roof runs up**: a floor
## for each floor of this house. All of a wall with no more floors than this one has, so the two roofs meet,
## and the floors past this house's own stay in view. Always the ground floor, since nobody can stand at it.
## `one_roof` says the two are pieces of one building, whose roof runs on over all of the wall.
func rows_up_the_wall_of(behind: Building, one_roof: bool) -> int:
	if one_roof or behind._floors() <= maxi(1, _floors()):
		return behind.wall_tiles()
	return _grid.tiles_of_floors(maxi(1, _floors()))

## Whether another roof covers part of ground-floor column `col` and not the rest
## (`_partly_covered_cols`).
func _is_partly_covered(col: int) -> bool:
	return _partly_covered_cols.has(col)

## Whether ground-floor column `col` is covered (`_covered_ground_cols`), defaulting to false for an
## index the array does not reach.
func _is_covered(col: int) -> bool:
	return _covered_ground_cols[col] if col >= 0 and col < _covered_ground_cols.size() else false

## **Whether `bay` is a bay something can stand in on the ground floor**: a whole one under no other house's roof
## (`_bay_is_uncovered()`) that is no part of a plain wall (`_bay_is_plain()`). The one answer the door, the shops, the
## portico, the ground floor's windows and the sheets all take.
func _bay_is_open(bay: int) -> bool:
	return _bay_is_uncovered(bay) and not _bay_is_plain(bay)

## Whether `bay` is one of the front's whole ones (`bays()`) with no tile of it covered (`_covered_ground_cols`), so
## nothing stands in part of a bay, nor on a wall whose foot is another house's roof: where a
## front leaves part of a bay, at its east end or beside a covered tile, the tiles that are left are
## blank wall. A fire escape asks it, which hangs over an alley as over a street; a window of an upper floor asks how far
## up its own bay is covered (`_wall_shows_at()`).
func _bay_is_uncovered(bay: int) -> bool:
	if bay < 0 or bay >= bays():
		return false
	for column in range(_grid.tiles_of_bays(bay), _grid.tiles_of_bays(bay + 1)):
		if _is_covered(column) or _is_partly_covered(column):
			return false
	return true

## The bays something can stand in (`_bay_is_open()`), from the west.
func _open_bays() -> Array[int]:
	var open: Array[int] = []
	for bay in bays():
		if _bay_is_open(bay):
			open.append(bay)
	return open

## **Whether floor `level` of `bay` shows whole**: a whole bay and floor with none of its tiles under
## another house's roof (`_first_whole_row()`).
func _wall_shows_at(level: int, bay: int) -> bool:
	if bay < 0 or bay >= bays() or level < 0 or level >= _floors():
		return false
	for column in range(_grid.tiles_of_bays(bay), _grid.tiles_of_bays(bay + 1)):
		if _grid.tiles_of_floors(level) < _first_whole_row(column):
			return false
	return true

## Per-column: how many extra roof rows this front draws north of its own lot, continuing its own
## roof tiles and colour up the wall of whichever building stands north of it, so the hidden part of
## that front reads as one house built against another, never a patch. Set by `City.assign_roof_extensions()` for every building, hers included (a
## building providing the cover is a fact about what stands north of it, not about whose front it
## covers — the exemption in `_covered_ground_cols` is the other side of this relationship). The
## count at column `col` is `rows_up_the_wall_of()`'s: up to the exact world row that building's own
## roof starts at, so the two textures meet edge to edge with no gap and no overlap, or to the floor
## line where a higher one's wall goes on. Sized to `columns()`, or empty for a front covering
## nothing; `_extension_rows()` reads an index past the end as 0, the same convention
## `_is_covered()` already uses. A geometry fact, not a roll, but the roof furniture's own pool
## reaches onto the extension (`_roof_layout()`), so `extend_roof_over()` rebuilds rather than
## only redrawing — before `add_child()`, where `City` already hands it over, that is a no-op.
var _roof_extension_rows: Array[int] = []

## Column -> how far from the column's own place, in px, its extension is drawn: a column over the end of
## the building it covers, which over a street is no whole number of columns from this one's own edge, is
## drawn back to that end, so no roof hangs over the ground beside it. The column's own top row, which is not
## moved, keeps its north lip along the part of it that ground lies behind (`_part_beside()`).
var _roof_extension_shifts: Dictionary[int, float] = {}

## Hands the front the rows its roof runs on north over the covered building, one entry per
## column (`_roof_extension_rows`), and how far from their own place the columns at its ends stand
## (`_roof_extension_shifts`), and rebuilds it (`City.assign_roof_extensions()`'s call).
func extend_roof_over(rows: Array[int], shifts: Dictionary[int, float] = {}) -> void:
	_roof_extension_rows = rows
	_roof_extension_shifts = shifts
	_rebuild()

## Per column of the front, how many px the roof is drawn up the screen past the lot's north edge, over
## the sidewalk behind the building, a cell at most; 0 where something else lies behind, and read as 0 past the end
## (`_reach()`). `City._roof_reach_over()` says which columns and how far. Drawing only.
var _roof_reach: Array[float] = []

## Hands the building how far its roof reaches over the sidewalk behind it, in px, one entry per
## column (`_roof_reach`), and redraws it.
func reach_over_the_sidewalk(px_by_column: Array[float]) -> void:
	_roof_reach = px_by_column
	queue_redraw()

## How many px column `col`'s roof is drawn past the lot's north edge (`_roof_reach`): none where no roof
## stands, as over the power station's yard.
func _reach(col: int) -> float:
	var hall := hall_cols()
	return _roof_reach[col] if col >= hall.x and col < hall.y and col < _roof_reach.size() else 0.0

## Per-column: true where this front's covered column is covered by another piece of the same
## courtyard lot. A single-block or apartment-complex courtyard is cut into up to four rectangles around
## its hole (`City.assign_roof_extensions()`'s own doc), each its own `Building`, but physically it is one
## building with one roof that turns its corners, so the roof in front carries on
## into this one and this column's first roof row draws no `ROOF_EDGE_S` lip. Between two separate houses
## that lip is the one line between their roofs. Set by
## `City.assign_roof_extensions()`; empty for everything else, read as false past the end
## (`_is_seamlessly_covered()`). Drawing only, so a redraw is all a change needs.
var _seamless_cover_cols: Array[bool] = []

## Hands this front its columns whose first roof row another piece of its own courtyard lot carries its roof
## on into, one entry per column (`_seamless_cover_cols`), and redraws it.
func mark_courtyard_seams(covered: Array[bool]) -> void:
	_seamless_cover_cols = covered
	queue_redraw()

## The palette entry this building's wall and roof are tinted from, or -1 for its own `_variant`.
## `City` sets it so every piece of one courtyard lot carries the same colour, since the pieces are
## one building and three tints read as three. A separate field rather than a shared `_variant`,
## because `_variant` also seeds the windows, the front, the door, the fire escape and the roof
## furniture, and sharing it would give every piece the same rolls as well as the same colour.
## Drawing only, so a redraw is all a change needs.
var _tint_variant := -1

## Hands the front the palette entry its wall and roof are tinted from, so every piece of one
## courtyard lot carries the same colour (`City._share_courtyard_tint()`), and redraws it.
func share_tint(variant: int) -> void:
	_tint_variant = variant
	queue_redraw()

## How many extra roof rows column `col` draws (`_roof_extension_rows`), defaulting to 0 for an
## index the array does not reach.
func _extension_rows(col: int) -> int:
	return _roof_extension_rows[col] if col >= 0 and col < _roof_extension_rows.size() else 0

## Whether column `col` is covered by another piece of its own courtyard lot
## (`_seamless_cover_cols`), defaulting to false for an index the array does not reach.
func _is_seamlessly_covered(col: int) -> bool:
	return _seamless_cover_cols[col] if col >= 0 and col < _seamless_cover_cols.size() else false

## The upper-floor bay the neighbor's boarded window (`CityKit.WindowLook.SEALED`) stands in, from day 11 on,
## or -1 for every building but the one `CityFronts.board_neighbor_window()` picked: the one lot the door notch
## stands in front of, on its top floor (`neighbor_window_floor()`), in the nearest bay above the
## door itself. Her own floor, down the hall from her own door (PLAYTEST-131). That lot's height is fixed
## rather than rolled (`City.HOME_BUILDING_FLOORS`), as many floors as the escape has from the street up, so the floor is always there: off the top of the screen at the
## normal camera on her doorstep, facing away down the street, but in frame once she turns to face the
## building. Set once and never rolled itself, so a redraw is all a change needs.
var _neighbor_window_bay := -1

## The upper-floor bay the neighbor's boarded window draws over, or -1 while none is boarded
## (see `_neighbor_window_bay`).
func neighbor_window_bay() -> int:
	return _neighbor_window_bay

## Boards the neighbor's window over upper-floor bay `bay`, on the floor `neighbor_window_floor()`
## names, for the rest of the run (see `_neighbor_window_bay`): `CityFronts.board_neighbor_window()`
## picks the bay.
func board_neighbor_window_at(bay: int) -> void:
	_neighbor_window_bay = bay
	queue_redraw()

## The posters on this front, by the tile column each hangs over (`sheet_places()`): column -> a cell as `PosterState` holds
## it (`kind`, `tear`, `under`, `under_tear`, `side`). Handed over whole by `PosterWalls.refresh()`,
## which owns what is pasted where; this only draws it. A column with no place for a sheet is never handed
## one, so nothing here asks again.
var _posters: Dictionary = {}

## Whether the neighbor has been taken, which draws this front's wanted notices with her face
## crossed out (`PosterArt.part_for()`). Handed over with `_posters` by `PosterWalls.refresh()`,
## which asks the run; a front holds no run of its own.
var _neighbor_taken := false

## The resistance's tags on this front, by the tile column each stands over, column -> `GraffitiLook`: the
## ones whose paint lies over the cell's sheet, or on bare wall, and the ones beneath a sheet. Handed
## over by `PosterWalls`, which owns which tag stands where and the rule of paint and paper; this
## only draws them (`_on_the_wall()`).
var _graffiti_over: Dictionary = {}
var _graffiti_under: Dictionary = {}

## Equips the building before the city adds it: its atlas and the roof and front drawers it draws
## through. The city registers it with the scenery itself, so it is not resident on its own
## (`residence()`). See `_atlas`, `_roof_drawer` and `_front_drawer`.
func equip(library: AtlasLibrary, roofs: RoofDrawer, fronts: FrontDrawer) -> void:
	_atlas = library
	_roof_drawer = roofs
	_front_drawer = fronts
	_residence = _new_residence(false)

## Which of a public building's seven fronts this one wears, handed over by the city (`wear()`): the portico until then.
var _look := PublicFront.Look.PORTICO_OX
## What of stone it wears, worked out once from that; null for a house, and for a public building with no way in to see.
var _stone: PublicFront = null

## The fronts this building may wear: none where it is no public one with its way in before the street, which stays as
## it is, the power station's own front among them. Asked once the lot, its height and the roofs round it are handed over.
func looks_it_may_wear() -> Array[PublicFront.Look]:
	var found: Array[PublicFront.Look] = []
	if _power_station or not _portico_is_drawn():
		return found
	for look: PublicFront.Look in PublicFront.Look.values():
		if PublicFront.fits(look, bays(), _floors(), _has_an_even_roof()):
			found.append(look)
	return found

## Has the building wear `look`, one it may (`looks_it_may_wear()`).
func wear(look: PublicFront.Look) -> void:
	_look = look
	_rebuild()

func _build_the_stone() -> void:
	_stone = null
	if _power_station or not _portico_is_drawn():
		return
	var open: Array[bool] = []
	for bay in bays():
		open.append(_bay_is_open(bay))
	_stone = PublicFront.new(_look, hash([_variant, _lot.position]), _grid, _footprint.x, _floors(),
			_civic_entrance_bays()[0], open)

## Whether the roof is one rectangle that ends at one height all along its back, over no other house and under none of
## its own lot's.
func _has_an_even_roof() -> bool:
	for col in columns():
		if _extension_rows(col) > 0 or _is_seamlessly_covered(col) or not is_equal_approx(_reach(col), _reach(0)):
			return false
	return columns() > 2

## Hands the building the shadows on the city's roofs and what its own are drawn through, before the
## city adds it.
func stand_in_the_light(shadows: RoofShadows, drawer: ShadowDrawer) -> void:
	_roof_shadows = shadows
	_shadow_drawer = drawer

## Works out the shadow on this roof anew and draws it: a roof in the city was furnished anew.
func relight() -> void:
	if not _residence.is_resident():
		return
	_take_the_shade()
	queue_redraw()

## This building as the light meets it (`RoofShadows.add()`), one of the pieces of the roof numbered
## `piece_of`, or -1 for a roof of its own. Read once its lot, its wall and its roof's reach over a
## covered front are all handed over.
func as_a_roof(piece_of: int) -> RoofShadows.Roof:
	return RoofShadows.Roof.new(_lot, wall_tiles(), _roof_extension_rows, hall_cols(), piece_of,
			_things_on_the_roof, _roof_reach)

## What stands on this roof and casts a shadow: every unit of its layout and the station's stacks.
## Asked of a building in the tree, resident or not, since a roof beside this one wants to know.
func _things_on_the_roof() -> Array[RoofShadows.Thing]:
	var things: Array[RoofShadows.Thing] = []
	for entry in _roof_layout():
		var picture := _furniture_texture(entry["kind"])
		things.append(RoofShadows.Thing.new(picture, _roof_equipment_scale(picture),
				entry.get("links", -1), global_position + _foot_of(entry)))
	for foot in stack_feet():
		things.append(RoofShadows.Thing.new(POWER_STATION_STACK, 1.0, -1, global_position + foot))
	return things

## Takes the shade on this roof from the city's.
func _take_the_shade() -> void:
	if _roof_shadows == null:
		return
	_roof_shade = _roof_shadows.on_roof(_lot).moved(-global_position)

## Sizes the building to its lot before the city adds it: `size` px wide and deep, `with_variant`
## picking the roof colour and windows, in a block that starts as `purpose`, `wall_height` px tall,
## standing on `lot_rect_in_tiles`. See `_footprint`, `_variant`, `_district`, `_height` and `_lot`.
## A building in the tree rebuilds once the facts are all in.
func stand_on(lot_rect_in_tiles: Rect2i, size: Vector2, with_variant: int,
		purpose: GameEnums.BlockPurpose, wall_height: float) -> void:
	_footprint = size
	_variant = with_variant
	_district = purpose
	_height = wall_height
	_lot = lot_rect_in_tiles
	_rebuild()

## Re-dresses the building as a recipe says, before any derived geometry or tint is computed: its
## block's starting `purpose`, `with_variant` and `wall_height` px. See `_district`, `_variant` and
## `_height`. A building in the tree rebuilds once the three are all in.
func draw_as(purpose: GameEnums.BlockPurpose, with_variant: int, wall_height: float) -> void:
	_district = purpose
	_variant = with_variant
	_height = wall_height
	_rebuild()

## The lot the building stands on, in tiles (`_lot`).
func lot_rect() -> Rect2i:
	return _lot

## What picks the roof colour and the window pattern (`_variant`).
func look_variant() -> int:
	return _variant

## The block's own starting purpose, which picks the front and the roof furniture (`_district`).
func district() -> GameEnums.BlockPurpose:
	return _district

## The requested extruded height in px, before `wall_tiles()` snaps it to whole tiles (`_height`).
func height() -> float:
	return _height

## Whether this building is on the home block, which is hers (`_is_home_building`).
func is_on_home_block() -> bool:
	return _is_home_building

## Sets whether the building is on the home block (see `_is_home_building`), rebuilding a front
## already built when it changes.
func stand_on_home_block(on_it: bool) -> void:
	if _is_home_building == on_it:
		return
	_is_home_building = on_it
	_rebuild()

## Hands this front the cells it draws and whether the neighbor was taken (see `_posters` and
## `_neighbor_taken`): `PosterWalls.refresh()`'s one hand-over, which redraws the front.
func hand_over_posters(cells: Dictionary, taken: bool) -> void:
	_neighbor_taken = taken
	_posters = cells
	queue_redraw()

## Hands this front the resistance's tags on its cells, column -> `GraffitiLook`: `over` drawn over
## the sheets, `under` beneath them (see `_graffiti_over`). `PosterWalls`' one hand-over of the
## paint, made with the sheets', which redraws the front.
func hand_over_graffiti(over: Dictionary, under: Dictionary) -> void:
	_graffiti_over = over
	_graffiti_under = under
	queue_redraw()

var _condition := Condition.LIVED_IN

## What has happened to this building's block (`_condition`).
func condition() -> Condition:
	return _condition

## Shows the building as `now` says its block is: a redraw, and nothing once it already shows it,
## so the city's every dawn dressing and the fronts' per-day overrides cost nothing when nothing
## changed.
func show_condition(now: Condition) -> void:
	if _condition == now:
		return
	_condition = now
	queue_redraw()

## Whether the building is burnt out (`Condition.BURNT`).
func is_burnt() -> bool:
	return _condition == Condition.BURNT

## Today's day number, for the shops that shut early (`AMBIENT_SHUTTER_SHARE`) — read against
## `Tuning.degradation_for(day)`, not stored anywhere the roll itself depends on, so changing it
## only ever needs a redraw rather than a full `_rebuild()` — and for whether the power station's
## hall is lit (`_clerestory_texture()`).
var _day := 1

## Shows the building as day `day` says it is: a redraw, and nothing once it already shows it
## (`City._dress_blocks()` hands it the day on every dress).
func show_day(day: int) -> void:
	if _day == day:
		return
	_day = day
	queue_redraw()

## Whether the city has power. With it off every window, door and shop is dark whatever `_condition` and the
## build-time roll say, and the power station's hall is dark too — the blackout's whole effect on a
## building, set on every one of them in the same frame by `Blackout`. Only a redraw: which windows
## *would* be lit is still `_windows`, untouched, so the power coming back (a retried day) puts
## exactly the same lights back on.
var _powered := true

## Switches the building's power on or off (`Blackout`'s one effect on a building): a redraw, and
## nothing once it already is that way.
func switch_power(on: bool) -> void:
	if _powered == on:
		return
	_powered = on
	queue_redraw()

## The tile rect this building stands on, so the city can find its block again (`lot_rect()`).
var _lot := Rect2i()

## This building's own ground shape — a rectangle the one place `GroundShape` is a rectangle
## rather than a point or a band: nothing else in the game has a footprint that is not already one
## of those two. Half `_footprint` on the south-north axis less `NORTH_EDGE_INSET`, not half
## `_footprint` outright — see `_rebuild()` — so the body's own north edge sits `NORTH_EDGE_INSET`
## south of the lot's. Kept in step with `_footprint` in `_rebuild()`, since `stand_on()`
## can reassign it. Read for its body alone: the one-tile shadow every building casts is
## computed from the whole city's lot rectangles at once (`BuildingShadows`, so two buildings that
## share an edge shade as one), not from this shape.
var _shape: GroundShape

var _collision: CollisionShape2D
## Identity and frontage facts remain live for collision and poster placement. Only windows,
## roof descriptions and retained drawing are resident around the camera (`residence()`). An
## unequipped building stands resident on its own; `equip()` hands it to the residency unprepared.
var _residence := _new_residence(true)
var _scenery_clock: SceneryGround

## Hands the building the city's scenery clock, the one its vents' frames follow
## (`City._spawn_buildings()`'s call).
func use_scenery_clock(clock: SceneryGround) -> void:
	_scenery_clock = clock
## Each window's own rolls, in floors from the ground and bays from the west: what lights it
## (`_lit()`) and how late in the run it breaks. Empty while the scenery is not resident.
var _windows := PackedFloat32Array()
var _window_wear := PackedFloat32Array()
## What each window shows (`WindowDeal`), made with those rolls.
var _deal: WindowDeal
## Whether anything moves in this house's rooms: not unless the city says so (`let_rooms_move()`).
var _rooms_move := false

## The house wall to wall with it on the west, on the same line, or null.
var _west_neighbor: Building = null

## Lets something move in some rooms of the house, before the city adds it: `WindowDeal` picks what and where. `west` is the
## house wall to wall with it there, if any, so that the two never have the same beside each other.
func let_rooms_move(west: Building = null) -> void:
	_rooms_move = true
	_west_neighbor = west
## How many of its windows show a light, of all that would at the last of the light (`show_daylight()`).
var _lit_share := LIT_BY_DAY
## What each shop of a `COMMERCIAL` front sells (`CityKit.Goods`), and whether it is under an awning.
var _storefront_variant: Array[int] = []
var _storefront_awning: Array[bool] = []
## One fixed roll per shop, compared against `Tuning.degradation_for(day) * AMBIENT_SHUTTER_SHARE` — a shop with a low roll here closes early
## in the run and stays shuttered, the same "fixed severity, the day decides how far it has been
## crossed" shape `GroundTiles._cracked()` uses for a crack.
var _storefront_shutter_severity: Array[float] = []
## The column(s) a `RESIDENTIAL` building's fire escape(s) climb, floor by floor: empty for the
## share that rolled none, one entry for the ordinary share, two for a wide front that also rolled
## the second (`_second_escape_min_bays()`, `SECOND_FIRE_ESCAPE_SHARE`), first-rolled first.
var _fire_escape_bays: Array[int] = []
## Per escape column, whether each of its landings (`_fire_escape_landings()`'s own rows) shows the
## potted-plant picture — `col` to `{row: bool}` — rolled independently balcony by balcony rather
## than once for the whole escape (`FIRE_ESCAPE_POT_SHARE`). Empty wherever `_fire_escape_bays` is.
var _fire_escape_pots: Dictionary = {}
## The ground-floor column an entrance door would stand in, rolled for every building by
## `_build_entrance()` whether or not it ends up with one — `_entrance_door_bay()` is what decides
## that, so the home flag and the district's own entrance can change without rolling anything.
var _door_bay := 0
## The roof layout the roof layers draw (`_roof_layout()`, one entry per unit), cached at build
## time and cleared while the building's scenery is not resident. Sorted north-most (highest row)
## first, so the roof layers can paint far units before near ones without re-sorting every frame —
## the same back-to-front order a unit taller than one tile (the water tank) needs to lie correctly
## over whatever is in the row behind it.
var _roof_furniture: Array[Dictionary] = []
## Null uses the ordinary seeded layout; an authored array replaces this roof's units.
var _recipe_roof_furniture: Variant = null
var _has_vent := false
var _vent_frame_b := false
var _vent_timer := 0.0
var _rotor_layers: Array[SceneryLayer] = []
var _roof_objects: Array[RoofObject] = []
var _station_layer: Node2D
## What the roof units are drawn through (`RoofDrawer`), one `draw()` per unit of the roof layout:
## handed by the city before the building enters the tree, the same one to every building it
## builds; a building nobody handed one makes its own over its `_atlas` when it first enters the
## tree.
var _roof_drawer: RoofDrawer = null
## What the front's pictures are painted through (`FrontDrawer`), one call per picture `_draw()`
## puts on the wall and the roof: handed by the city before the building enters the tree, the same
## one to every building it builds; a building nobody handed one makes its own over its `_atlas`
## when it first enters the tree.
var _front_drawer: FrontDrawer = null
## What lies in shadow on every roof (`RoofShadows`), or null where nobody handed one: a roof with no
## shadow on it. Handed over with `_shadow_drawer` by `stand_in_the_light()`.
var _roof_shadows: RoofShadows = null
## What the shadow on this roof is drawn through (`ShadowDrawer`).
var _shadow_drawer: ShadowDrawer = null
## The shadow on this roof, in the building's own space, worked out with the roof
## (`_prepare_scenery()`): nothing up there moves, so no redraw works it out again.
var _roof_shade := ShadeArea.new()
## The baked atlas pages this front draws from (`AtlasLibrary`), handed by the city before the
## building enters the tree and handed on to its roof objects; a building nobody handed one (a
## suite's) makes its own when it first enters the tree.
var _atlas: AtlasLibrary = null
## The lit glass of the windows and the node that shines it (`--window-shine`), or null where no window shines.
var _glass: WindowGlass = null
var _shine: WindowShine = null

## Lets the lit windows shine where the day's light would dim them, `glass` saying what of them and how strongly, before
## the city adds the building. No light falls on the ground from them.
func let_its_windows_shine(glass: WindowGlass) -> void:
	_glass = glass
	_shine = WindowShine.new(glass.strength())
	add_child(_shine)

## Acquires the `buildings` atlas group rather than `_ready()`, so a building added and removed
## from the tree more than once stays paired with `_exit_tree()` — `_ready()` only ever runs the
## first time. `AtlasLibrary` reference-counts, so any number of buildings acquiring the same
## group is one page load.
func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	if _roof_drawer == null:
		_roof_drawer = RoofDrawer.new(_atlas)
	if _front_drawer == null:
		_front_drawer = FrontDrawer.new(_atlas)
	_atlas.acquire(&"buildings")
	_atlas.acquire(CityKit.ATLAS_GROUP)

func _exit_tree() -> void:
	_clear_roof_layers()
	_clear_roof_objects()
	_atlas.release(CityKit.ATLAS_GROUP)
	_atlas.release(&"buildings")
	request_ready()

func _ready() -> void:
	if _collision == null:
		_collision = CollisionShape2D.new()
		add_child(_collision)
	_rebuild()

func _process(delta: float) -> void:
	_vent_timer += delta
	if _vent_timer < VENT_FRAME_INTERVAL:
		return
	_vent_timer = fmod(_vent_timer, VENT_FRAME_INTERVAL)
	_vent_frame_b = not _vent_frame_b
	for rotor in _rotor_layers:
		rotor.show_frame_b(_vent_frame_b)

func _rebuild() -> void:
	if not is_inside_tree():
		return
	# Collision is the whole lot, including the strip the roof is drawn over, so the player
	# can never walk into the space the building's mass occupies on screen — except a few pixels
	# of the north edge, `NORTH_EDGE_INSET`, ground she may step into rather than a wall she stops
	# a tile short of. Built from `_shape` rather than a `RectangleShape2D` sized separately, so the
	# body and the shape cannot disagree. The south-north half-extent shrinks by half the inset and
	# the shape's centre (`_collision.position`) shifts south by the same half, which is what keeps
	# the south edge — the lot's own kerb — exactly where it was.
	var depth := maxf(_footprint.y - NORTH_EDGE_INSET, TILE)
	_shape = GroundShape.rect(Vector2(_footprint.x * 0.5, depth * 0.5))
	_collision.shape = _shape.collision_shape()
	_collision.position = Vector2(0.0, -_shape.rect_half_extents().y)
	_knows_its_roof = false
	_build_the_stone()
	_build_front()
	_build_entrance()
	if _residence.is_resident():
		_prepare_scenery()
	else:
		_windows.clear()
		set_process(false)

## What the scenery residency asks of this building: whether its windows, roof and retained drawing
## are resident, the ground they cover, and the switch between the two.
func residence() -> SceneryResidence:
	return _residence

## A standing with the residency that starts `resident` or not, counted as a building's job in the
## frame record.
func _new_residence(resident: bool) -> SceneryResidence:
	return SceneryResidence.new(self, _scenery_bounds, _apply_residence, FrameTiming.Job.BUILDING,
			resident)

## Builds the windows, roof and furniture when the building turns resident, and clears them and
## its retained drawing when it stops being.
func _apply_residence(resident: bool) -> void:
	if resident:
		_prepare_scenery()
	else:
		_clear_roof_layers()
		_clear_roof_objects()
		if _fallen_wall != null:
			_fallen_wall.free()
			_fallen_wall = null
		_windows.clear()
		_roof_furniture.clear()
		_roof_shade = ShadeArea.new()
		set_process(false)
		RenderingServer.canvas_item_clear(get_canvas_item())
		queue_redraw()
		if _shine != null:
			_shine.lay([] as Array[WindowGlass.Pane])

func _scenery_bounds() -> Rect2:
	var extension := 0
	for rows_above in _roof_extension_rows:
		extension = maxi(extension, rows_above)
	# Furniture may rise above the extended roof; the bound includes the full tile canvases.
	return Rect2(global_position - Vector2(_footprint.x * 0.5 + TILE,
			_footprint.y + extension * TILE + TILE * 2),
			_footprint + Vector2(TILE * 2, extension * TILE + TILE * 3))

## The wall of this house that lies in the street today, or null.
var _fall: WallFall = null
var _fallen_wall: FallenWall = null
## The pier, by the bay east of it, about which its front may fall one day, or -1: the two bays at it hold windows alone and the two
## beside those no door (`deal_for_a_fall()`).
var _falls_at := -1

## **Deals this front so that it can fall about the pier west of bay `bay`**, before it enters the tree and so before its windows and
## its door are dealt: its door stands in another bay than the four at the pier, and no fire escape hangs over them.
func deal_for_a_fall(bay: int) -> void:
	_falls_at = bay

## Whether bay `bay` is one its front keeps free of a door and a fire escape, since it may fall there.
func _is_kept_bare(bay: int) -> bool:
	return _falls_at >= 0 and bay >= _falls_at - 2 and bay <= _falls_at + 1

## The bays west of which there is a pier this front could be dealt to fall about: both bays at it in the open, on a house with rooms
## and a door of its own that has another bay for the door. None on a house of shops and on one that may not lose its front
## (`_may_lose()`).
func piers_to_fall_at() -> Array[int]:
	var found: Array[int] = []
	if not _may_lose(WallFall.Wall.SOUTH) or _district == GameEnums.BlockPurpose.COMMERCIAL:
		return found
	var open := _open_bays()
	for bay in range(2, bays() - 1):
		if range(bay - 2, bay + 2).all(func(one: int) -> bool: return one in open) \
				and open.any(func(one: int) -> bool: return one < bay - 2 or one > bay + 1):
			found.append(bay)
	return found

## Whether this house may lose its `side` at all: not hers, a public building in stone, the power station or a yard, not one
## that burnt, which day 8's task leads to, and none too high for the pictures of a house without that wall (`FallenWall.shows()`).
func _may_lose(side: WallFall.Wall) -> bool:
	return FallenWall.shows(side, _floors()) and _has_rooms() and _stone == null and not _is_home_building and _condition != Condition.BURNT \
			and _district != GameEnums.BlockPurpose.CIVIC

## Whether its `side` can fall into the street with its heap's middle at `middle`, in the world: gap and heap both lie on this house
## (`docs/VISUALS.md`, "A fallen house front") and nothing on its roof stands in the gap or right before it. A south wall falls only
## about the pier it was dealt for (`where_its_front_may_fall()`).
func can_lose(side: WallFall.Wall, middle: Vector2) -> bool:
	if not _may_lose(side):
		return false
	var lot := Rect2(global_position - Vector2(_footprint.x * 0.5, _footprint.y), _footprint)
	if side == WallFall.Wall.NORTH:
		return middle.x > lot.position.x + 74.0 and middle.x < lot.end.x - 74.0 \
				and not _has_a_unit_in(Rect2(middle.x - 88.0, lot.position.y - 96.0, 176.0, 192.0))
	var gap := middle.y - wall_tiles() * TILE
	if gap - WallFall.HALF_A_GAP < lot.position.y - 16.0 or middle.y + WallFall.HALF_A_GAP > lot.end.y:
		return false
	var west := lot.position.x if side == WallFall.Wall.WEST else lot.end.x - 72.0
	return not _has_a_unit_in(Rect2(west, gap - WallFall.HALF_A_GAP, 72.0, WallFall.HALF_A_GAP * 2.0 + 70.0))

func _has_a_unit_in(part: Rect2) -> bool:
	if not _knows_its_roof:
		_knows_its_roof = true
		_feet_on_the_roof.clear()
		for unit in _roof_layout():
			_feet_on_the_roof.append(global_position + _foot_of(unit))
	for foot in _feet_on_the_roof:
		if part.has_point(foot):
			return true
	return false

## Where the units of its roof stand in the world, worked out once for a house that stands, since each dawn asks many places of it.
var _feet_on_the_roof := PackedVector2Array()
var _knows_its_roof := false

## The world x its front may fall about, or INF for a front that may not.
func where_its_front_may_fall() -> float:
	if _falls_at < 0 or not _may_lose(WallFall.Wall.SOUTH):
		return INF
	for level in _floors():
		for bay: int in [_falls_at - 1, _falls_at]:
			if not _draws_window_at(level, bay):
				return INF
	return pier_at(_falls_at)

## The world x of the pier west of bay `bay`.
func pier_at(bay: int) -> float:
	return global_position.x + _bay_west_x(bay)

## The number of the color of its bricks (`Palette.building_wall()`).
func bricks() -> int:
	return Palette.color_of_brick(_variant if _tint_variant < 0 else _tint_variant)

## How many whole floors its wall has.
func floors() -> int:
	return _floors()

## Shows the house without the wall of `fall`: broken open where it stood. Its body stays as it is.
func lose_a_wall(fall: WallFall) -> void:
	_fall = fall
	_show_the_fall()

## Shows the house whole again; nothing on one that is.
func stand_whole() -> void:
	if _fall != null:
		_fall = null
		_show_the_fall()

func _show_the_fall() -> void:
	if not is_inside_tree() or not _residence.is_resident():
		return
	_lay_the_fallen_wall()
	queue_redraw()

## Lays what is left of a fallen wall: the gap in the roof under whatever stands on the roof, and an open front over the front.
func _lay_the_fallen_wall() -> void:
	if _fallen_wall != null:
		_fallen_wall.free()
		_fallen_wall = null
	if _fall == null:
		return
	var empty: Array[Vector2] = []
	for level in range(1, _floors()):
		for bay: int in [_falls_at - 2, _falls_at + 1]:
			if _is_beside_the_break(bay) and _draws_window_at(level, bay):
				empty.append(_ground_point_in(bay, level) + Vector2(_west(), -CityKit.FLOOR))
	_fallen_wall = FallenWall.new(_fall, global_position, _footprint, empty, _atlas)
	add_child(_fallen_wall)
	if _fall.side() != WallFall.Wall.SOUTH:
		move_child(_fallen_wall, 0)

## Whether bay `bay` is one of the two beside its open front, whose windows have nothing left in them and boards before the lowest.
func _is_beside_the_break(bay: int) -> bool:
	return _fall != null and _fall.side() == WallFall.Wall.SOUTH and (bay == _falls_at - 2 or bay == _falls_at + 1)

func _prepare_scenery() -> void:
	if _scenery_clock:
		_vent_timer = fmod(_scenery_clock.elapsed(), VENT_FRAME_INTERVAL)
		_vent_frame_b = int(_scenery_clock.elapsed() / VENT_FRAME_INTERVAL) % 2 == 1
	_build_windows()
	_build_roof_furniture()
	_build_roof_layers()
	_lay_the_fallen_wall()
	_take_the_shade()
	set_process(_has_vent)
	queue_redraw()

# ------------------------------------------------------------------- layout ---

## **How many cells of `TILE` px cover the lot's width**, the last one there for what is left. A lot
## laid over a street is not a whole number of cells wide, since the street's tiles are not `TILE` px
## (`StreetLattice.grid()`): its last cell is drawn back to the lot's own edge, over part of the one
## before it (`_cell()`).
func columns() -> int:
	return maxi(1, ceili(_footprint.x / TILE - _HAIR))

## How many of the front's cells stand clear of each other, from its west edge: all of them but a last
## one drawn back over its neighbor. A bay, a shop and a sheet are counted in these.
func _whole_columns() -> int:
	return maxi(1, floori(_footprint.x / TILE + _HAIR))

## How many cells of `TILE` px cover the lot's depth, the last one there for what is left (`columns()`).
func _rows() -> int:
	return maxi(1, ceili(_footprint.y / TILE - _HAIR))

## Where front cell `col` lies along the ground line, west edge and east, in the world: what the city
## finds the lot's tiles under it by (`City._tiles_under()`).
func column_span(col: int) -> Vector2:
	var west := global_position.x if is_inside_tree() else position.x
	west += _cell(col, 0).x
	return Vector2(west, west + TILE)

## Rows of front wall: at least one, and never the lot's last row, so a lot two rows deep (the
## fewest the city stands, `CityMap.least_building_rows()`) shows one row of wall and one of roof.
## A lot one row deep would be all wall, since a roof there would overhang the lot behind it.
func wall_tiles() -> int:
	return clampi(roundi(_height / TILE), 1, maxi(1, _rows() - 1))

## Rows of visible roof once the wall has taken its share of the lot.
func roof_tiles() -> int:
	return _rows() - wall_tiles()

## How many whole bays the front has: one window's width of it each (`FrontGrid`).
func bays() -> int:
	return _grid.bays_in(_whole_columns())

## How many whole floors the wall has (`FrontGrid`).
func _floors() -> int:
	return _grid.floors_in(wall_tiles())

## Whether the front is its ground floor alone, with the roof's ledge right over it.
func _has_one_floor() -> bool:
	return _floors() < 2

## Whether a window is showing a light: a lived-in block's do, more of them the later the day, and none with
## the power out.
func _lit(index: int) -> bool:
	if not _powered or _condition != Condition.LIVED_IN:
		return false
	return _windows[index] < _lit_share if index < _windows.size() else false

## The day's light, 1.0 at dawn and 0.0 at dusk: the darker it is, the more windows are lit. Every window keeps
## the light it once lit, and the city hands the light on in steps (`City.set_daylight()`), since each one
## that changes a front draws it again.
func show_daylight(light: float) -> void:
	var share := lerpf(LIT_AT_DUSK, LIT_BY_DAY, light)
	if is_equal_approx(share, _lit_share):
		return
	_lit_share = share
	queue_redraw()

## Every window's rolls are made at build time, not per frame, or the city would flicker. The windows of one room
## have one light between them (`WindowDeal.lights_with()`).
func _build_windows() -> void:
	_windows.clear()
	_window_wear.clear()
	var places := _deal_the_windows(_windows, _window_wear)
	for cell in places:
		_windows[_index_of(cell)] = _windows[_index_of(_deal.lights_with(cell))]
	# Somebody is in a room where something moves, so it is lit all day; only a light that goes on and off by itself
	# is the day's.
	for cell in _deal.moving_windows():
		if _deal.mover_at(cell).kind() != RoomMoves.Kind.LIGHT:
			_windows[_index_of(cell)] = 0.0

## Deals the windows by the house's own rolls, each one's light and wear into `lights` and `wear`, and gives the places there are.
func _deal_the_windows(lights: PackedFloat32Array, wear: PackedFloat32Array) -> Dictionary[Vector2i, WindowDeal.Place]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%d" % [_variant, int(position.x), int(position.y)])
	for i in bays() * _floors():
		lights.append(rng.randf())
		wear.append(rng.randf())
	var places := _places_of_the_windows()
	var beside: Dictionary[int, RoomMoves.Kind] = {}
	if _west_neighbor != null:
		beside = _west_neighbor.moving_at_its_east_end()
	_deal = WindowDeal.new(bays(), _floors(), places, rng, _rooms_move and _has_rooms(), beside)
	return places

## Whether there are rooms behind its front: the power station draws a front of its own, and a yard has none.
func _has_rooms() -> bool:
	return not _power_station and not _is_a_yard

## What moves behind the windows of its last bay, by floor: what the house wall to wall with it there may not have beside them.
## It is asked whether the house is resident or not.
func moving_at_its_east_end() -> Dictionary[int, RoomMoves.Kind]:
	if _windows.is_empty():
		_deal_the_windows(PackedFloat32Array(), PackedFloat32Array())
	return _deal.moving_in_bay(bays() - 1)

## The windows behind which something may move, each by its bay and floor with the top left corner of its picture in the
## building's own space; none while the house's scenery is not resident.
func windows_that_may_move() -> Dictionary[Vector2i, Vector2]:
	var found: Dictionary[Vector2i, Vector2] = {}
	if _residence.is_resident() and not _windows.is_empty():
		for cell in _deal.moving_windows():
			found[cell] = Vector2(_west(), 0.0) + _ground_point_in(cell.x, cell.y) \
					- CityKit.window(_window_look(cell.x, cell.y), false).ground_point()
	return found

## The first window of the room behind the one at `cell`, which may be itself.
func first_window_of_the_room_at(cell: Vector2i) -> Vector2i:
	return _deal.lights_with(cell)

## Whether nothing loops in the room behind the window at `cell`, where something may move, and only its light goes on and off.
func is_only_a_light(cell: Vector2i) -> bool:
	return _deal.mover_at(cell).kind() == RoomMoves.Kind.LIGHT

## What lies over the window at `cell` now, `seconds` into the city's own time, or null where it is as the front has it.
## **Whatever else has happened to the house or its window wins**: only a room of a lived-in house with the power on moves,
## behind a window that shows it, so not one that is boarded, broken or burnt.
func seen_moving_in(cell: Vector2i, seconds: float) -> RoomMoves.Piece:
	if not _residence.is_resident() or _windows.is_empty() or not _powered or _condition != Condition.LIVED_IN:
		return null
	var lit := _lit(_index_of(cell))
	if _window_look(cell.x, cell.y) != _deal.look_at(cell, lit):
		return null
	return _deal.mover_at(cell).piece(cell, lit, seconds)

## The picture of the window at `cell` with its lamp on, as the front would draw it.
func lit_window_at(cell: Vector2i) -> StringName:
	return CityKit.window(_deal.look_at(cell, true), cell.y == 0, _deal.cage()).picture()

## Every window this front draws, by its bay and floor, and what may stand in it: over an alley nothing that stands out
## before it, and nothing in the way of whoever steps out on a fire escape's landing.
func _places_of_the_windows() -> Dictionary[Vector2i, WindowDeal.Place]:
	var places: Dictionary[Vector2i, WindowDeal.Place] = {}
	for level in _floors():
		for bay in bays():
			if _draws_window_at(level, bay):
				var bare := _is_behind_an_escape(bay, level) \
						or _stone != null and _stone.keeps_to_its_opening(Vector2i(bay, level))
				places[Vector2i(bay, level)] = WindowDeal.Place.BEHIND_A_LANDING if bare \
						else WindowDeal.Place.PLAIN if _bay_is_plain(bay) else WindowDeal.Place.OPEN
	return places

## Where the window at `cell`, its bay and floor, is among the rolls.
func _index_of(cell: Vector2i) -> int:
	return cell.y * bays() + cell.x

## The ground floor's own shops, and the fire escape(s) a `RESIDENTIAL` facade may carry. A
## district's own seed, distinct from `_build_windows()`'s, so an awning roll or a fire-escape
## roll never shifts which windows are lit. The first escape's own presence and column are this
## stream's own roll, unchanged from before there was a second escape or a per-balcony pot; both
## of those newer rolls come from `_build_fire_escape_extras()`'s own stream instead, so neither can
## move this one on any seed.
func _build_front() -> void:
	_storefront_variant.clear()
	_storefront_awning.clear()
	_storefront_shutter_severity.clear()
	_fire_escape_bays.clear()
	_fire_escape_pots.clear()
	var bay_count := bays()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("front:%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	if _district == GameEnums.BlockPurpose.COMMERCIAL:
		# A shuffled bag gives one frontage a varied mixture while keeping the same building's
		# storefront choices stable across redraws, day changes, and condition changes.
		var bag: Array[int] = []
		var previous_variant := -1
		for bay in range(0, bay_count - 1, _grid.shop_bays()):
			if bag.is_empty():
				for index in _GOODS_SOLD:
					bag.append(index)
				for index in range(bag.size() - 1, 0, -1):
					var swap_index := rng.randi_range(0, index)
					var swapped := bag[index]
					bag[index] = bag[swap_index]
					bag[swap_index] = swapped
				if previous_variant >= 0 and bag.size() > 1 and bag[0] == previous_variant:
					var swapped := bag[0]
					bag[0] = bag[1]
					bag[1] = swapped
			_storefront_variant.append(bag.pop_front())
			previous_variant = _storefront_variant[-1]
			_storefront_awning.append(rng.randf() < STOREFRONT_AWNING_SHARE)
			_storefront_shutter_severity.append(rng.randf())
	elif _district == GameEnums.BlockPurpose.RESIDENTIAL and _floors() >= 2 \
			and rng.randf() < FIRE_ESCAPE_SHARE:
		# In any two bays of the front: over a west end of the house there is no rain pipe (`_pipe_ends()`).
		var first_bay := rng.randi_range(0, maxi(0, bay_count - FIRE_ESCAPE_BAYS))
		# Rolled on every front of two rows or more and only then dropped from the ones too short
		# to carry it, so the stream is consumed exactly as far on every front and the bound can
		# move without moving a roll. Her own building rolls this the same as any other
		# `RESIDENTIAL` front and then drops it the same way this front already drops one that is
		# too short to carry it — she has a stair inside instead (the player, PLAYTEST-128.md:
		# "the home building shouldn't have a fire escape (it has a double staircase inside)") — so
		# `_is_home_building` moves nothing else on this stream either. A covered column
		# (`_bay_is_uncovered()`) drops it the same way: no platform or brackets ever reach a
		# column nobody can stand in front of, and no picture exists for a stair with nothing
		# under its lowest landing, so the whole escape goes rather than only its ground floor.
		if _floors() >= FIRE_ESCAPE_MIN_FLOORS and not _is_home_building and _escape_hangs_clear_at(first_bay):
			_fire_escape_bays.append(first_bay)
	if not _fire_escape_bays.is_empty():
		_build_fire_escape_extras(bay_count)

## The rolls a fire escape needs beyond whether it exists and its own column — which balconies show
## the potted-plant picture, and whether a wide front carries a second escape — drawn from a seed of
## their own so that neither can shift `_build_front()`'s own `front:` stream: "the flower pot
## version should be chosen at random" and "a wide building front could support two fire escapes"
## (PLAYTEST-124.md statements 19 and 20). Read only once the first escape's own column is fixed, so
## the second escape's own gap check always has a first column to measure against.
##
## A second escape's own bay can land on a covered one (`_bay_is_uncovered()`) even where the
## first did not, since the two are independent bays; dropped afterward, the same "roll still
## runs, only the result is dropped" way `_build_front()` already drops a covered first bay,
## rather than reaching into `_roll_fire_escape_extras()`'s own candidate list to keep that pure
## function's stream untouched by anything but its own arguments.
func _build_fire_escape_extras(bay_count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("escape:%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	var extras := _roll_fire_escape_extras(bay_count, FIRE_ESCAPES_APART, _fire_escape_bays[0],
			_fire_escape_landings(), rng)
	var kept_bays: Array[int] = []
	var kept_pots := {}
	for bay: int in extras["bays"]:
		if _escape_hangs_clear_at(bay):
			kept_bays.append(bay)
			kept_pots[bay] = extras["pots"][bay]
	_fire_escape_bays = kept_bays
	_fire_escape_pots = kept_pots

## Whether an escape beginning at bay `first` has no other house's roof under it.
func _escape_hangs_clear_at(first: int) -> bool:
	return range(first, first + FIRE_ESCAPE_BAYS).all(func(bay: int) -> bool: return _bay_is_uncovered(bay) and not _is_kept_bare(bay))

## The fewest bays a front needs to even try for a second escape, where two stand `gap` bays apart at least.
static func _second_escape_min_bays(gap: int) -> int:
	return gap + FIRE_ESCAPE_BAYS

## The pure roll behind `_build_fire_escape_extras()`, split out as a function of its inputs the way
## `_door_bay_from()` already is. `gap` is `FIRE_ESCAPES_APART`, and `first_bay` is the bay `_build_front()`'s
## own `front:` stream already fixed; `landing_floors` is `_fire_escape_landings()`'s own floor list,
## the same for every escape on one front since it comes from `_floors()` alone. Returns
## `{"bays": Array[int], "pots": Dictionary}` — `bays` holds `first_bay` alone, or both, if the
## front is wide enough (`_second_escape_min_bays()`) and the second escape's own roll lands;
## `pots` maps each of those bays to its own `{floor: bool}`, from `_roll_pots()`.
static func _roll_fire_escape_extras(bay_count: int, gap: int, first_bay: int,
		landing_floors: Array[int], rng: RandomNumberGenerator) -> Dictionary:
	var escape_bays: Array[int] = [first_bay]
	var pots := {first_bay: _roll_pots(landing_floors, rng)}
	if bay_count >= _second_escape_min_bays(gap) and rng.randf() < SECOND_FIRE_ESCAPE_SHARE:
		var candidates: Array[int] = []
		for bay in bay_count - FIRE_ESCAPE_BAYS + 1:
			if absi(bay - first_bay) >= gap:
				candidates.append(bay)
		if not candidates.is_empty():
			var second_bay: int = candidates[rng.randi_range(0, candidates.size() - 1)]
			escape_bays.append(second_bay)
			pots[second_bay] = _roll_pots(landing_floors, rng)
	return {"bays": escape_bays, "pots": pots}

## One `randf() < FIRE_ESCAPE_POT_SHARE` draw per landing, in the order `landing_floors` lists them —
## lowest first, the same order `_fire_escape_landings()` returns.
static func _roll_pots(landing_floors: Array[int], rng: RandomNumberGenerator) -> Dictionary:
	var pots := {}
	for level in landing_floors:
		pots[level] = rng.randf() < FIRE_ESCAPE_POT_SHARE
	return pots

## Which ground-floor bay the entrance door stands in. A seed of its own, distinct from
## `_build_windows()`'s and `_build_front()`'s, so the door moves no window, style, storefront,
## awning, shutter or fire-escape roll. Only the bays in the open are offered (`_open_bays()`).
func _build_entrance() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("door:%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	_door_bay = _door_bay_from(bays(), _open_bays().filter(func(bay: int) -> bool: return not _is_kept_bare(bay)), rng)

## The door's bay, of the `bay_count` the front has: an interior one of the `open_bays` where there is one,
## else any of them. An escape's landing hangs over a door as over a window, so it is asked nothing of. One
## `randi_range()` call whatever is open, and -1 with no open bay: a front nobody can stand before has no door, and
## neither has a house whose wall in view faces an alley, since its door is on the side toward its street.
static func _door_bay_from(bay_count: int, open_bays: Array[int], rng: RandomNumberGenerator) -> int:
	var interior: Array[int] = []
	for bay in open_bays:
		if bay_count < 3 or (bay > 0 and bay < bay_count - 1):
			interior.append(bay)
	var offered := open_bays if interior.is_empty() else interior
	return offered[rng.randi_range(0, offered.size() - 1)] if not offered.is_empty() else -1

## The ground-floor bay this front's entrance door stands in, or -1 for a front that has none:
## every front is a way in, one of one floor too, a front that already has one gets no second, and a plain wall
## (`_bay_is_plain()`) has none. A storefront
## is a commercial front's way in and the portico is a civic front's; her own building has her
## street door already cut into her block; the power station draws its own. A commercial front too narrow for a
## single whole shop, one bay wide, is the one commercial front that gets a door. Reading
## whether the storefront or portico actually *draws* (`_has_visible_storefront()`,
## `_portico_is_drawn()`) rather than only whether one was rolled matters: a front whose only way
## in rolled entirely onto covered bays still needs its own door, in whatever open bay
## `_door_bay` already is.
func _entrance_door_bay() -> int:
	if _power_station or _is_home_building:
		return -1
	if _district == GameEnums.BlockPurpose.CIVIC and _portico_is_drawn():
		return -1
	if _district == GameEnums.BlockPurpose.COMMERCIAL and _has_visible_storefront():
		return -1
	return _door_bay

## The bay with a door in it, or -1: its way in (`_entrance_door_bay()`), or on a row of shops the door to the
## homes over them, in the bay the shops leave at the house's east end. Shops of one floor have no home over them.
func _drawn_door_bay() -> int:
	var way_in := _entrance_door_bay()
	if way_in >= 0 or _power_station or _has_one_floor() or not _has_visible_storefront():
		return way_in
	var left := bays() - 1
	return left if bays() % _grid.shop_bays() == 1 and _bay_is_open(left) else -1

## Whether this front shows a house's door, one that is not a shop's own way in nor a public building's entrance.
func has_a_house_door() -> bool:
	return not _is_a_yard and _drawn_door_bay() >= 0

## The world x of the middle of its house's door (`has_a_house_door()`).
func house_door() -> float:
	return bay_centre_x(_drawn_door_bay())

## The door of this front: burnt with its house, boarded up with it, a workshop's of steel, and else one of three colors.
func _door() -> CityKit.Part:
	if _condition == Condition.BURNT:
		return CityKit.door(CityKit.Door.BURNT, false, _has_one_floor())
	var which := CityKit.Door.STEEL if _district == GameEnums.BlockPurpose.INDUSTRIAL \
			else _STREET_DOORS[posmod(_variant / DOOR_TURNS_AFTER, _STREET_DOORS.size())]
	if _condition == Condition.BOARDED:
		return CityKit.boarded_door(which)
	return CityKit.door(which, not _powered)

## Where this front's way in stands, as a local x on its ground line: the entrance door's column
## (`_entrance_door_bay()`), else the middle of the civic portico (`_civic_entrance_bays()`),
## else the drawn shop nearest `near` — and `near` itself on a front with none of them, one nobody can stand
## before. Day 8's task ends at the burnt
## building's door (`CityFronts.way_in_behind()`): *"or better to the door"* (sandy-egret).
func _way_in_local_x(near: float) -> float:
	var door := _entrance_door_bay()
	if door >= 0:
		return _bay_middle_x(door)
	if _portico_is_drawn():
		return _bay_west_x(_civic_entrance_bays()[1])
	var best_x := near
	var best := INF
	var shop := _grid.shop_bays()
	for store in _storefront_variant.size():
		if not _shop_is_drawn(store * shop):
			continue
		var x := _bay_west_x(store * shop) + _grid.width_of(shop) * 0.5
		if absf(x - near) < best:
			best = absf(x - near)
			best_x = x
	return best_x

## Where this front's way in stands in local space: `_way_in_local_x()` along the ground line,
## `WAY_IN_HEIGHT` up the door. `CityFronts.way_in_behind()` ends day 8's task there.
func way_in_local_point(near: float) -> Vector2:
	return Vector2(_way_in_local_x(near), -WAY_IN_HEIGHT)

# ------------------------------------------------------------------ drawing ---

## Whether floor `level` has a window in bay `bay`: every whole bay whose wall shows, but those of the ground
## floor with a door, a shop or a portico in them (her street door's among them, which is no part of her
## building), and on the floor over a portico its two bays, since it rises past that floor's line, but for the one window
## that belongs to an entrance; nor where a big relief is carved (`PublicFront.leaves_a_window_at()`). **No window gives way to
## the posters** (inbox #2651: "all the windows stay and posters only go in the gaps"). A plain wall has them from the
## first floor over the ground up (`_bay_is_plain()`). The one
## answer the drawing and `facade()` both take, so what is drawn and what burns are the same windows. **None where
## the wall shows in part**, on a floor another house's roof lies over (`_wall_shows_at()`).
func _draws_window_at(level: int, bay: int) -> bool:
	if not _wall_shows_at(level, bay):
		return false
	if _stone != null and not _stone.leaves_a_window_at(Vector2i(bay, level)):
		return false
	return level > 0 or _ground_floor_has_room_at(bay)

## Whether bay `bay` of the ground floor is a front's (`_bay_is_open()`) with nothing else standing in it: no door,
## hers among them, and no shop.
func _ground_floor_has_room_at(bay: int) -> bool:
	if not _bay_is_open(bay) or _is_her_building and _bay_under_door(bay):
		return false
	return bay != _drawn_door_bay() and not _shop_is_drawn(bay - bay % _grid.shop_bays())

## Whether this front draws a window at floor `level`, bay `bay`: `_draws_window_at()`'s answer, for
## the one caller that places something over a window (`CityFronts.board_neighbor_window()`).
func has_window_at(level: int, bay: int) -> bool:
	return _draws_window_at(level, bay)

## The world x of the middle of every window something can hang from down to the ground: those of the first floor over
## the ground (`has_window_at()`), but one in a bay with a way in, the house's door, her street door or a public building's
## entrance, or behind a fire escape. None on the power station, which draws its own front, and on a yard.
func windows_to_hang_from() -> Array[float]:
	var found: Array[float] = []
	if _power_station or _is_a_yard:
		return found
	for bay in bays():
		if has_window_at(1, bay) and bay != _drawn_door_bay() and not bay in _civic_entrance_bays() \
				and not (_is_her_building and _bay_under_door(bay)) and not _is_behind_an_escape(bay, 1):
			found.append(bay_centre_x(bay))
	return found

## The world x of the middle of every way into this house: its door, a public building's entrance, each of its shops, her
## street door and the power station's.
func ways_in() -> Array[float]:
	var found: Array[float] = []
	if _is_a_yard:
		return found
	if _power_station:
		found.append(position.x + _cell(_station_door_col, 0).x + TILE * CityMap.POWER_STATION_DOOR_TILES * 0.5)
		return found
	if _is_her_building:
		found.append((_door_span.x + _door_span.y) * 0.5)
	if _drawn_door_bay() >= 0:
		found.append(bay_centre_x(_drawn_door_bay()))
	for bay in _civic_entrance_bays():
		found.append(bay_centre_x(bay))
	var shop := _grid.shop_bays()
	for store in _storefront_variant.size():
		if _shop_is_drawn(store * shop):
			found.append(position.x + _way_in_local_x(_bay_west_x(store * shop) + _grid.width_of(shop) * 0.5))
	return found

## Whether ground-floor bay `bay`'s world-space footprint overlaps her street door
## (`_door_span`): the door may straddle two bays, and both draw plain wall. False without a span.
func _bay_under_door(bay: int) -> bool:
	var min_x := global_position.x + _bay_west_x(bay)
	return min_x < _door_span.y and min_x + _grid.bay_width() > _door_span.x

## Bay `bay`'s own world-space horizontal centre — `CityFronts.board_neighbor_window()`'s own way of
## finding the bay nearest the door without reaching into the local grid, which stays private to
## this file.
func bay_centre_x(bay: int) -> float:
	return global_position.x + _bay_middle_x(bay)

## The world x of the point `px` from the front's west end.
func front_x(px: float) -> float:
	return global_position.x + _west() + px

## What shows on this front, as numbers (`BuildingFacade`), for what is drawn over it without being
## part of it: the fire that burns on it. Null for the power station, which draws a front of its own.
## Read off the same rolls the drawing is, resident or not, so the two agree; it stands in the world,
## so it is asked of a building in the tree.
func facade() -> BuildingFacade:
	if _power_station:
		return null
	# Asked of a house whose scenery is not resident too, which holds no rolls for its windows.
	if _windows.is_empty():
		_build_windows()
	var open: Array[Vector2i] = []
	for col in columns():
		if _rows_under_a_roof(col) >= wall_tiles():
			continue
		if not open.is_empty() and open[-1].y == col:
			open[-1].y = col + 1
		else:
			open.append(Vector2i(col, col + 1))
	var windows: Dictionary[Vector2i, Vector2] = {}
	var tall: Array[Vector2i] = []
	var left_out: Array[Vector2i] = []
	var in_stone: Array[Vector2i] = []
	for bay in bays():
		for level in _floors():
			if _draws_window_at(level, bay):
				var cell := Vector2i(bay, level)
				if _is_tall(bay, level):
					tall.append(cell)
				if KitFire.leaves_out(_window_look(bay, level), level == 0):
					left_out.append(cell)
				windows[cell] = _ground_point_in(bay, level)
				if _stone != null:
					windows[cell] += _stone.shift_of_a_window(cell)
					if _stone.is_in_stone(cell):
						in_stone.append(cell)
	# A low house may have nothing but such windows, and a house on fire burns in one at least.
	if left_out.size() == windows.size():
		left_out.clear()
	var shops: Array[Vector2] = []
	for first in range(0, bays(), _grid.shop_bays()):
		if _shop_is_drawn(first):
			shops.append(_ground_point_in(first, 0))
	var units: Array[Vector2i] = []
	for unit in _roof_layout():
		units.append_array(unit["cells"] as Array[Vector2i])
	var shown := BuildingFacade.new(global_position + Vector2(_west(), 0.0), wall_tiles(), roof_tiles(),
			open).ending_at(_footprint.x).with_windows(windows, tall, left_out) \
			.with_windows_in_stone(in_stone).with_shops(shops).with_standing_out(_bare_front().with_escapes(_fire_escape_parts()).standing_out()) \
			.with_roof_units(units)
	if _drawn_door_bay() >= 0:
		shown.with_an_entrance(_ground_point_in(_drawn_door_bay(), 0))
	if _stone != null:
		var way_in := _ground_point_in(_civic_entrance_bays()[0], 0)
		if _stone.has_an_entrance():
			shown.with_a_stone_entrance(_stone.entrance(), way_in)
		else:
			shown.with_a_portico(way_in)
	return shown

## Where the ground point of what stands in `bay` on floor `level` lies, from the front's foot.
func _ground_point_in(bay: int, level: int) -> Vector2:
	return Vector2(_grid.width_of(bay), -level * _grid.floor_height())

## This house's front with nothing on it but its wall.
func _bare_front() -> HouseFront:
	var tinted_as := _variant if _tint_variant < 0 else _tint_variant
	var color := Palette.her_wall(tinted_as) if _is_her_building else Palette.building_wall(tinted_as)
	return HouseFront.new(_grid, _footprint.x, _floors(),
			Palette.burnt_wall(color) if _condition == Condition.BURNT else color)

## **This house's front as it stands now**, part by part in the order it is laid (`HouseFront`): the wall, what
## each bay of it has, what is pasted on it, and its fire escapes.
func front() -> HouseFront:
	var windows: Dictionary[Vector2i, CityKit.Part] = {}
	for level in _floors():
		for bay in bays():
			if _draws_window_at(level, bay):
				windows[Vector2i(bay, level)] = CityKit.window(_window_look(bay, level), level == 0, _deal.cage())
	var below: Dictionary[int, CityKit.Part] = {}
	for first in range(0, bays(), _grid.shop_bays()):
		if _shop_is_drawn(first):
			below[first] = _shop_at(first)
	if _drawn_door_bay() >= 0:
		below[_drawn_door_bay()] = _door()
	if _stone != null:
		below[_civic_entrance_bays()[0]] = _stone.way_in(_condition == Condition.BURNT)
	var shown := _bare_front().seen_from_floor(_first_floor_in_sight()).with_a_ledge_along(_ledge_stretches()) \
			.with_pipes(_pipe_ends()).with_windows(windows).with_a_ground_floor(below) \
			.wearing(_stone) \
			.with_on_the_wall(_on_the_wall()).with_escapes(_fire_escape_parts())
	return shown.after_a_fire() if _condition == Condition.BURNT else shown

## The lowest floor of which any of the wall shows: what lies under it is behind another house's roof.
func _first_floor_in_sight() -> int:
	var rows := wall_tiles()
	for col in columns():
		rows = mini(rows, _rows_under_a_roof(col))
	return mini(_grid.floor_of_tile(rows), _floors())

## Where the wall's head has its ledge, west end and east end from the front's foot: all along it but where
## another piece of the same courtyard lot carries its roof on into this one's (`_is_seamlessly_covered()`).
func _ledge_stretches() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for col in columns():
		var from := _cell(col, 0).x - _west()
		var part := Vector2(from, from + TILE)
		if _is_seamlessly_covered(col):
			if not _is_partly_covered(col):
				continue
			part = Vector2(from, from) + _part_still_under(_partly_covered_cols[col])
		if not found.is_empty() and part.x <= found[-1].y:
			found[-1].y = part.y
		else:
			found.append(part)
	return found

## The ends of the house a rain pipe runs down, false for the west and true for the east: one or both by the
## house's variant, and none at an end a fire escape hangs at, since its ladder needs the room, nor beside corner
## stones, which stand where it would.
func _pipe_ends() -> Array[bool]:
	var ends: Array[bool] = []
	if _stone != null and _stone.has_corner_stones():
		return ends
	var pick := posmod(_variant / _STREET_DOORS.size(), 3)
	if pick != 1 and not _fire_escape_bays.has(0):
		ends.append(false)
	if pick != 0 or ends.is_empty():
		ends.append(true)
	return ends

## What is pasted and sprayed on the ground floor, in the order it is laid: the tags under a sheet, the sheets,
## an older one first, and the tags over them, each on what it is sprayed on and again on the paper over that.
## A fire takes all of it with the paint, and nothing hangs at a place the front no longer has.
func _on_the_wall() -> Array[HouseFront.Laid]:
	var found: Array[HouseFront.Laid] = []
	if _condition == Condition.BURNT or (_posters.is_empty() and _graffiti_over.is_empty() and _graffiti_under.is_empty()):
		return found
	var there: Dictionary[int, SheetPlace] = {}
	var in_a_row: Dictionary[int, bool] = {}
	var places := sheet_places()
	for i in places.size():
		there[places[i].column()] = places[i]
		in_a_row[places[i].column()] = i > 0 and i < places.size() - 1 \
				and places[i].is_beside(places[i - 1]) and places[i].is_beside(places[i + 1])
	for col: int in _graffiti_under:
		if there.has(col):
			_spray(found, _graffiti_under[col] as GraffitiLook, there[col], there[col].ground())
	for col: int in _posters:
		if there.has(col):
			_paste(found, _posters[col] as Dictionary, there[col].at(), in_a_row[col])
	for col: int in _graffiti_over:
		if there.has(col):
			var tag: GraffitiLook = _graffiti_over[col]
			_spray(found, tag, there[col], there[col].ground())
			if _posters.has(col):
				_spray(found, tag, there[col], CityKit.Ground.PAPER)
	return found

## Sprays `tag` at `place` as paint on `on`. On an open shop's glass there is no paint, and on the sheet before it
## only the small sprout, which stays on the paper.
func _spray(found: Array[HouseFront.Laid], tag: GraffitiLook, place: SheetPlace, on: CityKit.Ground) -> void:
	if place.ground() == CityKit.Ground.GLASS:
		if on == CityKit.Ground.PAPER:
			_pin(found, CityKit.small_sprout(tag.pair()), place.at())
		return
	_pin(found, CityKit.sprayed(tag.which_sign(), tag.pair(), on), place.at() + Vector2(place.shift_of_a_sign(tag.shift()), 0.0))

## Lays the sheets of `cell` at `at`: the newer one, and beside its edge the older one it was pasted over only
## `in_a_row`, with a sheet's place next to it on each side, where the two lie whole on the ground of the row. In a gap
## between two windows, before a window's boards and at the end of a row the newer one covers the older, since the older
## one's edge would lie on a lintel, a cage or a door's stones there: a gap holds one sheet (inbox #2651: "posters only
## go in the gaps").
func _paste(found: Array[HouseFront.Laid], cell: Dictionary, at: Vector2, in_a_row: bool) -> void:
	var side := float(cell["side"])
	var over := Vector2.ZERO
	if in_a_row and int(cell["under"]) != PosterState.NONE:
		_pin(found, _sheet(int(cell["under"]), int(cell["under_tear"])), at + PosterArt.UNDER_OFFSET * Vector2(side, 1.0))
		over = PosterArt.OVER_OFFSET * Vector2(side, 1.0)
	_pin(found, _sheet(int(cell["kind"]), int(cell["tear"])), at + over)

func _pin(found: Array[HouseFront.Laid], part: CityKit.Part, at: Vector2) -> void:
	found.append(HouseFront.Laid.new(part, at, Vector2(0.0, _footprint.x)))

func _sheet(kind: int, tear: int) -> CityKit.Part:
	return PosterArt.part_for(kind, tear, _neighbor_taken)

## The floor the neighbor's sealed window is on: the top one, down the hall from her own door.
func neighbor_window_floor() -> int:
	return _floors() - 1

func _draw() -> void:
	if not _residence.is_resident():
		return
	if _is_a_yard:
		var past := CityKit.BAY
		_front_drawer.lay(self, HouseFront.Laid.new(CityKit.her_garden(_yard_is_east), Vector2.ZERO,
				Vector2(-past, _footprint.x + past)), Vector2(_west(), 0.0))
		return
	var wall_rows := wall_tiles()
	var roof_rows := roof_tiles()
	var roof_colour := Palette.building_roof(_variant if _tint_variant < 0 else _tint_variant)
	if _condition == Condition.BURNT:
		roof_colour = Palette.burnt(roof_colour)
	# The columns the wall and roof are drawn over: all of them, except a power station's yard.
	var hall := hall_cols()

	# The roof goes first and the front over it, since the ledge at the wall's head and a burnt window's soot
	# reach up over the roof's first row.
	# A covered column's own extension (`_roof_extension_rows`) makes this roof taller than
	# `roof_rows` there, continuing this same fill and colour north up the covered front's wall, so the row
	# bound is read per column rather than once for the whole building. Which lips each cell draws is
	# `_roof_cell_edges()`'s answer, the one place it is decided; a cell that is an edge along part of its
	# width only has no such lip there, and the part is drawn beside it.
	var max_rows := roof_rows
	for col in range(hall.x, hall.y):
		max_rows = maxi(max_rows, roof_rows + _extension_rows(col))
	var notched := _stone != null and _stone.is_notched()
	for row in max_rows:
		for col in range(hall.x, hall.y):
			if row >= roof_rows + _extension_rows(col):
				continue
			var at := _cell(col, wall_rows + row)
			if notched:
				_paint_under_the_notches(at, row == roof_rows - 1, roof_colour)
				continue
			if row >= roof_rows:
				at.x += _roof_extension_shifts.get(col, 0.0)
			var edges := _roof_cell_edges(col, row)
			if edges & ROOF_EDGE_BIT_N and _reach(col) > 0.0:
				_draw_reach(col, at, edges, roof_colour)
				edges &= ~ROOF_EDGE_BIT_N
			_front_drawer.paint(self, ROOF, at, roof_colour)
			if edges & ROOF_EDGE_BIT_S and _power_station:
				_front_drawer.paint(self, ROOF_EDGE_S, at)
			if edges & ROOF_EDGE_BIT_N:
				_front_drawer.paint(self, ROOF_EDGE_N, at)
			elif row == roof_rows - 1 and _roof_extension_shifts.has(col):
				_front_drawer.paint_across(self, ROOF_EDGE_N, at, _part_beside(_roof_extension_shifts[col]))
			if edges & ROOF_EDGE_BIT_W:
				_front_drawer.paint_top(self, ROOF_EDGE_W, at, _step_beside(col - 1, row))
			if edges & ROOF_EDGE_BIT_E:
				_front_drawer.paint_top(self, ROOF_EDGE_E, at, _step_beside(col + 1, row))

	if notched:
		for laid in _stone.round_the_roof(-wall_rows * TILE, -_footprint.y - _reach_under_the_notches(), _condition == Condition.BURNT):
			_front_drawer.lay(self, laid, Vector2(_west(), 0.0))
	# Over the roof and its lips, and under everything that stands on it, since that is this
	# building's children.
	if not _roof_shade.is_empty():
		_shadow_drawer.shade(self, _roof_shade)

	if _power_station:
		_draw_the_station(wall_rows, hall)
	else:
		var parts := front().laid()
		for laid in parts:
			_front_drawer.lay(self, laid, Vector2(_west(), 0.0))
		if _shine != null:
			_shine.lay(_glass.of_front(parts), Vector2(_west(), 0.0))

	if _station_layer != null:
		_station_layer.queue_redraw()

## How far a roof with a notched edge reaches past its lot: so much less than another roof as the edge's teeth stand over
## it, so that over a sidewalk they end where that one would. **Never less than to the lot's end**, so that what one sees
## between two teeth is the ground behind the house, since none is drawn under a building; over ground no other roof
## reaches over the teeth alone stand.
func _reach_under_the_notches() -> float:
	return maxf(0.0, _reach(0) - CityKit.NOTCHES_OVER_THE_ROOF)

## The roof's cell at `at` under a notched edge, which has no lips of its own: past its `last` one it goes on as far as
## that roof reaches.
func _paint_under_the_notches(at: Vector2, last: bool, roof_colour: Color) -> void:
	_front_drawer.paint(self, ROOF, at, roof_colour)
	var past := _reach_under_the_notches()
	if last and past > 0.0:
		_front_drawer.paint_top(self, ROOF, at - Vector2(0.0, past), past, roof_colour)

## Column `col`'s roof over the sidewalk behind the building, on from its top cell, which is at `at` and has
## the lips `edges`: the north lip at the end of the reach, and a side lip where the cell has one or the
## roof beside it reaches less far.
func _draw_reach(col: int, at: Vector2, edges: int, roof_colour: Color) -> void:
	var far := at - Vector2(0.0, _reach(col))
	_front_drawer.paint_top(self, ROOF, far, _reach(col), roof_colour)
	_front_drawer.paint_top(self, ROOF_EDGE_N, far, _reach(col))
	if edges & ROOF_EDGE_BIT_W or _is_lower_beside(col, col - 1):
		_front_drawer.paint_top(self, ROOF_EDGE_W, far, _reach(col))
	if edges & ROOF_EDGE_BIT_E or _is_lower_beside(col, col + 1):
		_front_drawer.paint_top(self, ROOF_EDGE_E, far, _reach(col))

## Whether the roof over column `beside` ends south of column `col`'s reach over the sidewalk.
func _is_lower_beside(col: int, beside: int) -> bool:
	return _extension_rows(beside) == 0 and _reach(beside) < _reach(col)

## How much of roof row `row`, from its top, stands higher than the roof over column `beside`: all of it,
## but in the first row past that column's own roof, whose foot its reach over the sidewalk stands beside.
func _step_beside(beside: int, row: int) -> float:
	var first := roof_tiles() + _extension_rows(beside)
	return TILE - _reach(beside) if row == first else TILE

## The part of a cell's width, from px to px, that a cell moved `shift` px along the front no longer lies
## over: its east end where it moved west, its west end where it moved east.
static func _part_beside(shift: float) -> Vector2:
	return Vector2(TILE + shift, TILE) if shift < 0.0 else Vector2(0.0, shift)

## The rest of that cell's width, which the moved cell still lies over.
static func _part_still_under(shift: float) -> Vector2:
	return Vector2(maxf(shift, 0.0), TILE + minf(shift, 0.0))

## Which parapet overlays roof cell (`col`, `row`) draws, as `ROOF_EDGE_BIT_*` flags, or 0 for a
## cell that is not roof at all. Row 0 is the roof's front lip, directly above the wall, and a
## column's roof runs `roof_tiles()` rows plus its own extension. `_draw()` draws exactly this.
## - **S** on row 0, except where another piece of the same courtyard lot carries its roof on into
##   this one (`_is_seamlessly_covered()`).
## - **N** on a column's top row, except where the roof runs on north over another house: what lies behind
##   it there is that house's wall or its roof, and a raised edge before either reads as an alley between
##   the two *(inbox #2570: "otherwise it looks like there is an alley between the buildings")*.
## - **W**/**E** on the building's own ends, and on a taller column's face wherever the
##   neighbouring column's roof has already stopped: the step between an extended column and a
##   shorter one, the same picture the building's true end uses, so a partly covered front reads
##   as one roof with a step in it rather than a taller patch dropped beside a shorter one.
##
## The lips are the cell's; where the roof reaches over the sidewalk past its top cell, the N lip is
## drawn at the end of the reach (`_draw_reach()`), and a taller column's side starts there
## (`_step_beside()`).
func _roof_cell_edges(col: int, row: int) -> int:
	var hall := hall_cols()
	var roof_rows := roof_tiles()
	var col_rows := roof_rows + _extension_rows(col)
	if col < hall.x or col >= hall.y or row < 0 or row >= col_rows:
		return 0
	var edges := 0
	if row == 0 and not _is_seamlessly_covered(col):
		edges |= ROOF_EDGE_BIT_S
	if row == col_rows - 1 and _extension_rows(col) == 0:
		edges |= ROOF_EDGE_BIT_N
	if col == hall.x or row >= roof_rows + _extension_rows(col - 1):
		edges |= ROOF_EDGE_BIT_W
	if col == hall.y - 1 or row >= roof_rows + _extension_rows(col + 1):
		edges |= ROOF_EDGE_BIT_E
	return edges

## The power station's front: its cladding, the dark line down each side of the hall, and its door.
func _draw_the_station(wall_rows: int, hall: Vector2i) -> void:
	_draw_station_facade(wall_rows, hall)
	for row in wall_rows:
		_front_drawer.paint(self, WALL_EDGE_W, _cell(hall.x, row))
		_front_drawer.paint(self, WALL_EDGE_E, _cell(hall.y - 1, row))
	var x := _cell(_station_door_col, 0).x + TILE * CityMap.POWER_STATION_DOOR_TILES * 0.5
	_front_drawer.stand(self, POWER_STATION_DOOR, Vector2(x, 0.0))

## The power station hall's own facade in place of the ordinary wall, windows and ground floor —
## industrial rather than a block of flats: steel cladding, a hazard-striped ground course, and a
## clerestory band of tall, narrow windows filling the top two wall rows, lit or unlit by
## `_clerestory_texture()`. Its own colours, never the variant's tint. The parapet turns at either
## end are the ordinary edge overlays. A station's lot is always a block deep, so its wall is
## always tall enough for the base and a two-row clerestory; a shorter one would simply lose the
## band.
func _draw_station_facade(wall_rows: int, hall: Vector2i) -> void:
	var has_band := wall_rows >= 3
	for row in wall_rows:
		for col in range(hall.x, hall.y):
			var at := _cell(col, row)
			var tile := POWER_STATION_WALL
			if row == 0:
				tile = POWER_STATION_BASE
			_front_drawer.paint(self, tile, at)
	if has_band:
		var band := _clerestory_texture()
		for col in range(hall.x, hall.y):
			_front_drawer.paint(self, band, _cell(col, wall_rows - 1))
	for row in wall_rows:
		_front_drawer.paint(self, WALL_EDGE_W, _cell(hall.x, row))
		_front_drawer.paint(self, WALL_EDGE_E, _cell(hall.y - 1, row))

## The hall's high windows: dimly lit on the last night while the city still has power, unlit
## otherwise. The last night only, because that is the night the hall is watched going out — the
## one night she is sent to its door (`docs/NARRATIVE.md`, "What the tasks are for"); on every
## other day the station is a building she passes, drawn as it was approved, unlit.
func _clerestory_texture() -> StringName:
	if _powered and _day == Tuning.POWER_STATION_DAY:
		return POWER_STATION_CLERESTORY_LIT
	return POWER_STATION_CLERESTORY

## The `[first, end)` columns the wall and roof cover: the whole facade, or for the power station
## everything but its yard, which is one block at one end of the lot.
func hall_cols() -> Vector2i:
	var cols := columns()
	if not _power_station or _station_yard_cols.y <= 0:
		return Vector2i(0, cols)
	if _station_yard_cols.x == 0:
		return Vector2i(_station_yard_cols.y, cols)
	return Vector2i(0, _station_yard_cols.x)

## The power station's yard over its block, on the buildings' own layer under every entity
## (`_build_roof_layers()`): it is ground, so it hides nobody. The yard picture's
## lines run off its west edge towards the hall, so a yard west of the hall is drawn mirrored —
## through `Sprites.draw_standing`, the one place that mirrors, anchored at the yard's own bottom
## centre on the lot's south edge. The picture is smaller than its block, so the yard's gravel runs on
## round it to the block's edges. The stacks are pictures of their own (`stand_on_roof()`).
func _draw_station_yard(hall: Vector2i, canvas: CanvasItem = self) -> void:
	if _station_yard_cols.y <= 0:
		return
	for row in _rows():
		for col in range(_station_yard_cols.x, _station_yard_cols.x + _station_yard_cols.y):
			_front_drawer.paint(canvas, ROOF, _cell(col, row), Palette.STATION_YARD_GRAVEL)
	var left := _cell(_station_yard_cols.x, 0).x
	var foot := Vector2(left + _station_yard_cols.y * TILE * 0.5, 0.0)
	var mirrored := _station_yard_cols.x < hall.x
	_front_drawer.stand(canvas, POWER_STATION_YARD, foot, mirrored)

## Where the power station's stacks stand, in this building's own coordinates: the foot of each, at
## its roof cell's bottom centre (`_STACK_CELLS`, clamped to the hall and its roof). Empty for every
## other building. Read once by `City._spawn_buildings()`, which stands a `StationStack` on each
## foot (`stand_on_roof()`); it reads nothing but what `City` hands over before that (`stand_on()`,
## `dress_as_power_station()`).
func stack_feet() -> Array[Vector2]:
	var feet: Array[Vector2] = []
	if not _power_station:
		return feet
	var hall := hall_cols()
	var wall_rows := wall_tiles()
	var roof_rows := roof_tiles()
	for cell in _STACK_CELLS:
		var col := hall.x + mini(cell.x, hall.y - hall.x - 1)
		var row := mini(cell.y, roof_rows - 1)
		feet.append(_cell(col, wall_rows + row) + Vector2(TILE * 0.5, TILE))
	return feet

## Top-left corner of a cell, counting rows northward from the ground line. The lot's last column ends
## on its east edge and its last row on its north edge, whatever the lot measures (`columns()`), and a
## row past the last, of a roof drawn on over the building behind it, is counted from that north edge.
func _cell(col: int, row: int) -> Vector2:
	var past := row + 1 - _rows()
	var up := (row + 1) * TILE if past < 0 else _footprint.y + past * TILE
	return Vector2(minf(_west() + col * TILE, -_west() - TILE), -up)

## The lot's west edge along the ground line, in local space.
func _west() -> float:
	return -_footprint.x * 0.5

## Where bay `bay` begins along the ground line, in local space.
func _bay_west_x(bay: int) -> float:
	return _west() + _grid.width_of(bay)

## The middle of bay `bay` along the ground line, in local space.
func _bay_middle_x(bay: int) -> float:
	return _bay_west_x(bay) + _grid.bay_width() * 0.5

## Whether the shop beginning at bay `first`, a multiple of `FrontGrid.shop_bays()`, stands: one the front
## rolled, with every one of its bays whole and open (`_bay_is_open()`). The roll behind it ran in
## `_build_front()` regardless; this only says whether it is laid.
func _shop_is_drawn(first: int) -> bool:
	return first / _grid.shop_bays() < _storefront_variant.size() and _bays_are_open(first, _grid.shop_bays())

## Whether `count` bays from `first` on can all be stood in (`_bay_is_open()`).
func _bays_are_open(first: int, count: int) -> bool:
	for bay in range(first, first + count):
		if not _bay_is_open(bay):
			return false
	return true

## The shop beginning at bay `first`: burnt with its house, boarded up with its block, shut early once the
## city's decline has passed its own fixed roll (`Tuning.degradation_for()`), and else open under its awning
## or its board.
func _shop_at(first: int) -> CityKit.Part:
	if _condition == Condition.BURNT:
		return CityKit.burnt_shop(_has_one_floor())
	return CityKit.shop(_storefront_variant[first / _grid.shop_bays()] as CityKit.Goods, _trade_at(first),
			not _powered)

func _trade_at(first: int) -> CityKit.Trade:
	var store := first / _grid.shop_bays()
	if _condition == Condition.BOARDED:
		return CityKit.Trade.BOARDED
	if _storefront_shutter_severity[store] < Tuning.degradation_for(_day) * AMBIENT_SHUTTER_SHARE:
		return CityKit.Trade.SHUT
	return CityKit.Trade.AWNING if _storefront_awning[store] else CityKit.Trade.BOARD

## Whether this `COMMERCIAL` front's storefront draws anywhere at all — every rolled pair checked
## through `_shop_is_drawn()`, since a storefront that rolled but landed entirely on covered
## columns offers no way in after all, and `_entrance_door_bay()` reads this to decide whether
## the front still needs its own door.
func _has_visible_storefront() -> bool:
	for store in _storefront_variant.size():
		if _shop_is_drawn(store * _grid.shop_bays()):
			return true
	return false

## Whether this `CIVIC` front's portico actually draws: every bay of `_civic_entrance_bays()`
## reachable, since one picture cannot show a door on one bay and another house's roof on its
## covered neighbour, and none on a front too narrow for a bay. `_entrance_door_bay()` reads this the
## same way it reads `_has_visible_storefront()`.
func _portico_is_drawn() -> bool:
	var entrance := _civic_entrance_bays()
	for bay in entrance:
		if not _bay_is_open(bay):
			return false
	return not entrance.is_empty()

## **Where a sheet may hang on this ground floor**, from the west: beside each other along every stretch of bare
## brick, from one part's edge to the next's or to the house's end (`_sheets_along()`), and on a shop, where its
## part has the places; and over the boards of a window or a door that is boarded up today (inbox #2651: "you can place
## posters on boarded up windows / doors"), a window but where the wall beside it has the sheet of the same tile. Never on
## a window with glass, bars or a cage in sight or a door somebody uses. Each is named by the tile column it hangs over,
## no two by one, since a sheet is pasted and torn from the sidewalk tile before it (`PosterWalls`). None on the
## power station, which draws its own front, on the home block, which no crew pastes on, and before a front nobody
## can stand at.
func sheet_places() -> Array[SheetPlace]:
	var result: Array[SheetPlace] = []
	if _power_station or _is_home_building:
		return result
	# Asked of a house whose scenery is not resident too, which holds no rolls for its windows.
	if _windows.is_empty():
		_build_windows()
	var over_boards: Array[SheetPlace] = []
	var pipes := _pipe_ends()
	var corners := CityKit.HALF_BAY * 0.5 if _stone != null and _stone.has_corner_stones() else 0.0
	var bare_from := maxf(corners, CityKit.BESIDE_A_PIPE if pipes.has(false) else 0.0)
	var bay := 0
	while bay < bays():
		var here := _ground_floor_part(bay)
		var west := _grid.width_of(bay)
		if here != null:
			_sheets_along(bare_from, west + here.bare_west(), result)
			if here.bays() == _grid.shop_bays() and _shop_is_drawn(bay):
				for place in here.sheet_places():
					var room := float(GraffitiPlaces.MOST_SHIFT) if place.x == here.sign_place().x else SheetPlace.NO_SIGN
					result.append(SheetPlace.new(place + Vector2(west, 0.0), _ground_of_shop(bay), room))
			else:
				var onto := over_boards if _draws_window_at(0, bay) else result
				for place in here.sheet_places():
					onto.append(SheetPlace.new(place + Vector2(west, 0.0), CityKit.Ground.BOARDS, SheetPlace.NO_SIGN))
			bay += here.bays()
			bare_from = _grid.width_of(bay) - here.bare_east()
			continue
		bay += 1
		if not _bay_is_open(bay - 1):
			_sheets_along(bare_from, west, result)
			bare_from = _grid.width_of(bay)
	var end := _footprint.x
	if _is_covered(columns() - 1) or _is_partly_covered(columns() - 1) or _is_at_an_alley(columns() - 1):
		end = _grid.width_of(bays())
	_sheets_along(bare_from, end - maxf(corners, CityKit.BESIDE_A_PIPE if pipes.has(true) else 0.0), result)
	for place in over_boards:
		if not result.any(func(other: SheetPlace) -> bool: return other.column() == place.column()):
			result.append(place)
	result.sort_custom(func(a: SheetPlace, b: SheetPlace) -> bool: return a.at().x < b.at().x)
	return result

## Puts into `found` the sheets that fit side by side on the bare brick from `from` to `to`, as a crew pastes them:
## `CityKit.SHEETS_APART` from middle to middle or a little more, so that each hangs over a tile column of its own,
## and the row of them in the middle of the wall where their columns stay theirs. One alone, as between two windows,
## hangs in the middle.
func _sheets_along(from: float, to: float, found: Array[SheetPlace]) -> void:
	var half := CityKit.WALL_FOR_A_SHEET * 0.5
	var middles: Array[float] = []
	for column in range(floori((from + half) / TILE), ceili(to / TILE)):
		var middle := maxf(from + half, column * TILE)
		if not middles.is_empty():
			middle = maxf(middle, middles[-1] + CityKit.SHEETS_APART)
		if middle < (column + 1) * TILE and middle <= to - half + _HAIR:
			middles.append(middle)
	if middles.is_empty():
		return
	if middles.size() == 1:
		middles = [roundf((from + to) * 0.5)]
	middles = _evenly_apart(middles)
	var slack := floorf((to - half - middles[-1]) * 0.5) if middles.size() > 1 else 0.0
	for middle in middles:
		slack = minf(slack, (floorf(middle / TILE) + 1.0) * TILE - 1.0 - middle)
	for middle in middles:
		var at := middle + slack
		var room := minf(at - from, to - at) - CityKit.WALL_FOR_A_SIGN * 0.5
		found.append(SheetPlace.new(Vector2(at, 0.0), CityKit.Ground.WALL, room))

## `middles` with the same first and last and the ones between them as far from each other as each stays over its own
## tile column.
static func _evenly_apart(middles: Array[float]) -> Array[float]:
	var apart := (middles[-1] - middles[0]) / maxi(1, middles.size() - 1)
	var even: Array[float] = []
	for i in middles.size():
		var at := roundf(middles[0] + i * apart)
		if floori(at / TILE) != floori(middles[i] / TILE):
			return middles
		even.append(at)
	return even

## What stands on the ground floor in `bay`, as the part that begins there, or null where none does: bare brick,
## the rest of a shop or a portico, and a bay behind another house's roof.
func _ground_floor_part(bay: int) -> CityKit.Part:
	if _draws_window_at(0, bay):
		var round_it := _stone.surround_at(Vector2i(bay, 0)) if _stone != null else null
		if round_it != null:
			return round_it
		return CityKit.window(_window_look(bay, 0), true, _deal.cage())
	if bay == _drawn_door_bay():
		return _door()
	if _stone != null and bay == _civic_entrance_bays()[0]:
		return _stone.way_in(false)
	if bay % _grid.shop_bays() == 0 and _shop_is_drawn(bay):
		return _shop_at(bay)
	return null

func _ground_of_shop(first: int) -> CityKit.Ground:
	match _trade_at(first):
		CityKit.Trade.SHUT:
			return CityKit.Ground.SHUTTER
		CityKit.Trade.BOARDED:
			return CityKit.Ground.BOARDS
	return CityKit.Ground.GLASS

## One place a sheet may hang: its ground point from the front's foot, and what is behind it: the bricks, a
## shutter, boards, or an open shop's glass, which holds a sign on the paper alone; and what room a sign has there.
class SheetPlace extends RefCounted:
	## The room of a place no sign goes on.
	const NO_SIGN := -1.0

	var _at: Vector2
	var _ground: CityKit.Ground
	var _room_beside_a_sign: float

	## `room_beside_a_sign` is how many px of the same ground lie on each side of a sign there, under 0 where none fits.
	func _init(at_px: Vector2, on: CityKit.Ground, room_beside_a_sign: float) -> void:
		_at = at_px
		_ground = on
		_room_beside_a_sign = room_beside_a_sign

	func at() -> Vector2:
		return _at

	func ground() -> CityKit.Ground:
		return _ground

	## Whether it is the next place to `other` in one row on the same ground, with nothing between their two sheets.
	func is_beside(other: SheetPlace) -> bool:
		return _ground == other._ground and absf(_at.x - other._at.x) <= TILE

	## Whether a sign of the resistance may be sprayed there: on a wall where it stays on the bricks, on a shop at
	## the one place its part has for it.
	func takes_a_sign() -> bool:
		return _room_beside_a_sign >= 0.0

	## `shift` px along the wall, or as much of it as leaves a sign on the ground it is sprayed on.
	func shift_of_a_sign(shift: float) -> float:
		var room := maxf(0.0, _room_beside_a_sign)
		return clampf(shift, -room, room)

	## The tile column of the front it hangs over, which names it.
	func column() -> int:
		return floori(_at.x / TILE)

## The two bays of a `CIVIC` front's portico, the middle ones and of an odd number the two west of the last
## middle; none on another front and on one narrower than it.
func _civic_entrance_bays() -> Array[int]:
	if _district != GameEnums.BlockPurpose.CIVIC or bays() < 2:
		return []
	var first := (bays() - 2) / 2
	return [first, first + 1]

## What the window of `bay` on floor `level` shows: the neighbor's boards, a fire's soot, the boards and
## broken panes of a block nobody lives in and, late in the run, of a few windows anywhere, or a home's light
## or its dark. A window behind a fire escape's landing shows only what `CityKit` lets stand there.
func _window_look(bay: int, level: int) -> CityKit.WindowLook:
	if bay == _neighbor_window_bay and level == neighbor_window_floor():
		return CityKit.WindowLook.SEALED
	if _fall != null and _fall.side() == WallFall.Wall.SOUTH and _is_kept_bare(bay):
		return CityKit.WindowLook.BOARDED if level == 0 and _is_beside_the_break(bay) else CityKit.WindowLook.BROKEN
	var index := _index_of(Vector2i(bay, level))
	var tall := _is_tall(bay, level)
	if _condition == Condition.BURNT:
		var top := level == _floors() - 1
		if tall:
			return CityKit.WindowLook.TALL_BURNT_UNDER_THE_LEDGE if top else CityKit.WindowLook.TALL_BURNT
		return CityKit.WindowLook.BURNT_UNDER_THE_LEDGE if top else CityKit.WindowLook.BURNT
	var wear := _window_wear[index]
	var broken := 1.0 if _condition == Condition.BOARDED \
			else 0.0 if _is_home_building else Tuning.degradation_for(_day) * _BROKEN_WINDOW_SHARE
	if wear < broken:
		# Boards are wider than the opening: none are nailed before heavy stone or beside a corner's.
		var cell := Vector2i(bay, level)
		if _stone != null and (_stone.is_in_stone(cell) or _stone.is_beside_corner_stones(cell)):
			return CityKit.WindowLook.BROKEN
		return CityKit.WindowLook.BOARDED if wear < broken * _BOARDED_OF_BROKEN else CityKit.WindowLook.BROKEN
	return _deal.look_at(Vector2i(bay, level), _lit(index))

## Whether the window of `bay` on floor `level` is a tall one with a balcony (`WindowDeal.is_tall()`): none on a boarded
## block, whose boards are the ordinary windows'.
func _is_tall(bay: int, level: int) -> bool:
	return _condition != Condition.BOARDED and _deal.is_tall(Vector2i(bay, level))

## Whether a fire escape's landing hangs before the window of `bay` on floor `level`.
func _is_behind_an_escape(bay: int, level: int) -> bool:
	if level == 0:
		return false
	for first in _fire_escape_bays:
		if bay >= first and bay < first + FIRE_ESCAPE_BAYS:
			return true
	return false

## The floors whose floor line carries one of this front's fire-escape balconies, lowest first, or
## empty for a front with none. The same floors for every escape the front has — a floor's height
## does not depend on which bay the escape stands in. A floor's line is its bottom edge, so
## floor 1's balcony is the first floor's, standing on the ground floor's top edge, and the last is
## the top floor's: "you start at the bottom of the top floor then the same texture gets placed on
## each floor" (PLAYTEST-124.md, statement 13). Every balcony but the lowest hangs a flight down
## through the floor below it to the next balcony down; the lowest is the platform alone, so the
## ground floor carries only the brackets under it and nothing comes down to the sidewalk.
func _fire_escape_landings() -> Array[int]:
	var result: Array[int] = []
	if _fire_escape_bays.is_empty():
		return result
	for level in range(1, _floors()):
		result.append(level)
	return result

## Every fire escape's pieces by its first bay, from the lowest landing up: the lowest, a flight for each floor
## over it, each bare or with a pot by its own roll (`_fire_escape_pots`).
func _fire_escape_parts() -> Dictionary[int, Array]:
	var found: Dictionary[int, Array] = {}
	for bay in _fire_escape_bays:
		var pieces: Array[CityKit.Part] = []
		var pots: Dictionary = _fire_escape_pots[bay]
		for level in _fire_escape_landings():
			var pot: bool = pots[level]
			if level == 1:
				pieces.append(CityKit.escape(CityKit.Escape.LOWEST_WITH_A_POT if pot else CityKit.Escape.LOWEST))
			else:
				pieces.append(CityKit.escape(CityKit.Escape.FLIGHT_WITH_A_POT if pot else CityKit.Escape.FLIGHT))
		found[bay] = pieces
	return found

# ------------------------------------------------------------- roof furniture ---

## Caches this building's roof layout (`_roof_layout()`) for the roof layers to draw, once per
## `_rebuild()` rather than once per frame, the same contract `_build_windows()` already keeps,
## and notes whether any unit is a vent, whose rotor turns on the building's own clock.
func _build_roof_furniture() -> void:
	if _is_a_yard:
		return
	_roof_furniture.assign(_roof_layout())
	_has_vent = false
	for entry: Dictionary in _roof_furniture:
		_has_vent = _has_vent or entry.kind == _Furniture.VENT

## Where this building's roof units stand and what each one shows, farthest (highest row) first,
## so they draw back to front: the layout its roof layers draw (`_prepare_scenery()` caches it and
## `_build_roof_layers()` hands each unit to the `_roof_drawer`). One entry per unit:
## `{"cell": Vector2i, "cells": Array[Vector2i], "span": int, "kind": _Furniture, "texture":
## StringName}`, and on a duct section `"links"`, its west, east, south and north neighbours as
## bits 0 to 3. `cell` is the west cell of the unit's base, `cells` every roof cell its base
## reserves, `span` how many columns that is. An authored recipe (`_recipe_roof_furniture`)
## replaces the roll outright.
##
## Otherwise it is rolled over the cells `_roof_interior_cells()` offers, keyed on `_variant` and the
## building's position alone, so it is a pure function of the seed and the lot: asking twice gives
## the same layout, and nothing is written. It reads where the building stands, so it is asked of
## a building in the tree. Nothing is placed on a roof too shallow to have an interior cell at all:
## one under three columns wide, or whose tallest column, extension included, is under three rows
## deep.
##
## **An extended roof carries furniture too** (`_roof_extension_rows`): the pool reaches onto the
## extension as anywhere else on the roof, so a building whose own roof is too shallow for an
## interior cell carries units once its extension gives it one. A covering building's pool is
## larger than its unextended roof's, so its whole layout is a different shuffle from the one the
## same building would have with nothing to cover. A unit never sits on a cell the roof's own lips
## already draw: the perimeter, as on every roof, and on the extension any cell
## `_roof_cell_edges()` gives a lip, which is where a taller column steps down beside a shorter one.
func _roof_layout() -> Array[Dictionary]:
	var units: Array[Dictionary] = []
	if _recipe_roof_furniture != null:
		for entry: Dictionary in _recipe_roof_furniture:
			var unit := entry.duplicate(true)
			unit["texture"] = _furniture_texture(entry.kind)
			units.append(unit)
		units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return (a.cell as Vector2i).y > (b.cell as Vector2i).y)
		return units
	var kinds: Array = _KINDS_BY_DISTRICT.get(_district, [])
	var compact_kinds: Array = _COMPACT_KINDS_BY_DISTRICT.get(_district, [])
	var density: float = _FURNITURE_DENSITY.get(_district, 0.0)
	if kinds.is_empty() or density <= 0.0:
		return units
	var interior := _roof_interior_cells()
	if interior.is_empty():
		return units
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("roof:%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	_shuffle(interior, rng)
	var wanted := clampi(roundi(interior.size() * density), 1, interior.size())
	var used := {}
	var interior_set := {}
	for candidate in interior:
		interior_set[candidate] = true
	if _district == GameEnums.BlockPurpose.INDUSTRIAL:
		wanted -= _place_duct_network(units, interior, wanted, used, rng)
	var placed := 0
	for cell in interior:
		if placed >= wanted:
			break
		if used.has(cell):
			continue
		var kind: int = kinds[rng.randi() % kinds.size()]
		var span := _furniture_span(kind)
		var east := cell + Vector2i.RIGHT
		if span == 2 and (not interior_set.has(east) or used.has(east)):
			# Falling back changes only which ordinary unit fills this already-counted roll. It
			# prevents a broad base from silently dropping the unit on a one-column or fragmented row.
			kind = compact_kinds[rng.randi() % compact_kinds.size()]
			span = 1
		used[cell] = true
		var cells: Array[Vector2i] = [cell]
		if span == 2:
			used[east] = true
			cells.append(east)
		units.append({"cell": cell, "kind": kind, "span": span, "cells": cells,
			"texture": _furniture_texture(kind)})
		placed += 1
	# Farthest (highest row) first, so the roof layers paint back to front without
	# re-sorting on every redraw.
	units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (a["cell"] as Vector2i).y > (b["cell"] as Vector2i).y)
	return units

## Displayed bases up to one tile stand on one cell. Wider equipment is centered across two reserved
## cells; height is deliberately unrelated to this footprint and may extend several tiles north.
func _furniture_span(kind: int) -> int:
	var key := _furniture_texture(kind)
	return ceili(AtlasTable.baked().native_size(key).x * _roof_equipment_scale(key) / TILE)

static func _roof_equipment_scale(key: StringName) -> float:
	if key in [VENT_STACK, VENT_HOUSING, EXHAUST_FAN, PIPE_MANIFOLD]:
		return STANDALONE_EQUIPMENT_SCALE
	if key == SERVICE_BULKHEAD:
		return ACCESS_ROOM_SCALE
	return 1.0

## Exact recipe fixtures use the production interior, district and displayed equipment width.
## Validate the entire replacement before changing the resident or streamed description.
func author_roof_furniture(entries: Array) -> Array[String]:
	var errors: Array[String] = []
	var placed: Array[Dictionary] = []
	var used := {}
	var interior := _roof_interior_cells()
	var kinds: Array = (_KINDS_BY_DISTRICT.get(_district, []) as Array).duplicate()
	if _district == GameEnums.BlockPurpose.INDUSTRIAL:
		kinds.append(_Furniture.DUCT_RUN)
	for entry: Dictionary in entries:
		var public_kind := str(entry.kind).to_upper()
		if not RECIPE_FURNITURE_KINDS.has(public_kind):
			errors.append("roof_fixtures.kind: unknown fixture kind")
			continue
		var duct := public_kind in ["DUCT_STRAIGHT", "DUCT_CORNER"]
		var kind: int = _Furniture.DUCT_RUN if duct else _Furniture.get(public_kind, -1)
		var cell := Vector2i(int(entry.cell[0]), int(entry.cell[1]))
		if _power_station or not kinds.has(kind):
			errors.append("roof_fixtures.kind: fixture is not available on this production roof")
			continue
		var span := _furniture_span(kind) if not duct else (2 if public_kind == "DUCT_STRAIGHT" else 1)
		var cells: Array[Vector2i] = []
		for offset in span:
			var occupied := cell + Vector2i(offset, 0)
			if not interior.has(occupied) or used.has(occupied):
				errors.append("roof_fixtures.cell: outside the roof interior or overlapping another fixture")
			used[occupied] = true
			cells.append(occupied)
		if duct:
			# Public recipe shapes retain their reserved cells while sharing the mounted
			# component renderer: a two-cell east/west span or a west/north elbow.
			for occupied in cells:
				var duct_cells: Array[Vector2i] = [occupied]
				placed.append({"cell": occupied, "kind": kind, "span": 1,
					"cells": duct_cells, "links": 3 if span == 2 else 9})
		else:
			placed.append({"cell": cell, "kind": kind, "span": span, "cells": cells})
	if errors.is_empty():
		_recipe_roof_furniture = placed
		_rebuild()
	return errors

## The cells a roof unit may stand on, in the fixed order `_roof_layout()` shuffles:
## row by row from row 1, each row west to east over the interior columns, keeping a cell only
## below its own column's top (extension included) and leaving out any extension cell
## `_roof_cell_edges()` gives a lip and the cell whose north lip runs along part of it (`_roof_extension_shifts`). Empty for a roof under three columns wide or whose tallest
## column is under three rows deep, which has no interior cell at all. **The order is
## load-bearing:** the shuffle permutes positions, so a building with nothing to cover lands its
## units where an unextended roof always has only because its pool is the same cells in the same
## row-major order. The other cells below `roof_tiles()` take no lip check, since no step or seam lip
## reaches them.
func _roof_interior_cells() -> Array[Vector2i]:
	var interior: Array[Vector2i] = []
	var roof_rows := roof_tiles()
	var cols := columns()
	var tallest := roof_rows
	for col in cols:
		tallest = maxi(tallest, roof_rows + _extension_rows(col))
	if tallest < 3 or cols < 3:
		return interior
	for row in range(1, tallest - 1):
		for col in range(1, cols - 1):
			if row >= roof_rows + _extension_rows(col) - 1:
				continue
			if row >= roof_rows and _roof_cell_edges(col, row) != 0:
				continue
			if row == roof_rows - 1 and _roof_extension_shifts.has(col):
				continue
			interior.append(Vector2i(col, row))
	return interior

## Grow one connected tree inside the actual eligible roof, extensions included. A free cell
## joins only one occupied neighbor, so branches stay readable rather than filling a solid patch.
## Leave at least one ordinary equipment roll; a tiny roof keeps its compact furniture instead.
## Appends one unit per duct cell to `units` and returns how many it placed.
func _place_duct_network(units: Array[Dictionary], interior: Array[Vector2i], budget: int,
		used: Dictionary, rng: RandomNumberGenerator) -> int:
	if budget < 4:
		return 0
	var target := rng.randi_range(3, budget - 1)
	var network := {interior[0]: true}
	while network.size() < target:
		var frontier: Array[Vector2i] = []
		for cell in interior:
			if network.has(cell):
				continue
			var neighbors := 0
			for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				neighbors += int(network.has(cell + direction))
			if neighbors == 1:
				frontier.append(cell)
		if frontier.is_empty():
			break
		network[frontier[rng.randi_range(0, frontier.size() - 1)]] = true
	if network.size() < 3:
		return 0
	for cell: Vector2i in network:
		var links := 0
		for index in 4:
			var direction: Vector2i = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][index]
			if network.has(cell + direction):
				links |= 1 << index
		used[cell] = true
		var cells: Array[Vector2i] = [cell]
		units.append({"cell": cell, "kind": _Furniture.DUCT_RUN, "span": 1,
			"cells": cells, "links": links, "texture": DUCT_RUN})
	return network.size()

## A Fisher-Yates shuffle over `rng` rather than `Array.shuffle()`, which reads the engine's own
## global RNG and would make the roll different every launch — every other seeded pick in this
## file (and `_build_windows()` beside it) stays reproducible from `_variant` and position alone.
static func _shuffle(cells: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := cells[i]
		cells[i] = cells[j]
		cells[j] = tmp

## Hands each unit of the cached roof layout to the `_roof_drawer`, farthest first: a unit stands
## on the building itself, centred across its span of columns with its foot on the floor line of its
## cell's row, so it is drawn over the roof's cells and sorts with the building among the entities.
func _build_roof_layers() -> void:
	_clear_roof_layers()
	_clear_roof_objects()
	for entry in _roof_furniture:
		var cell: Vector2i = entry["cell"]
		var anchor := _foot_of(entry)
		# The picture comes from `kind`, which every entry carries, rather than the entry's
		# `texture`.
		var object := _roof_drawer.draw(self, cell, _furniture_texture(entry["kind"]), anchor,
				entry.get("links", -1), _vent_frame_b)
		_roof_objects.append(object)
		if object.rotor != null:
			_rotor_layers.append(object.rotor)
	if _power_station:
		_station_layer = Node2D.new()
		# Tagged before it enters the tree: the recorder classifies a node as it is added.
		_station_layer.set_meta(FrameTiming.DRAW_KIND_META, FrameTiming.Draw.SCENERY)
		# The yard is ground behind a fence and no wall, so it lies under everything standing in the
		# street, where the hall beside it hides what stands beside and behind the hall.
		DrawLayer.draw_on(_station_layer, DrawLayer.Layer.BUILDINGS)
		add_child(_station_layer)
		_station_layer.draw.connect(_draw_station_layer)

## Where the unit `entry` of the roof layout stands its foot: the middle of its span of columns, on the
## floor line of its cell's row.
func _foot_of(entry: Dictionary) -> Vector2:
	var cell: Vector2i = entry["cell"]
	var span: int = entry["span"]
	return _cell(cell.x, wall_tiles() + cell.y) + Vector2(TILE * span * 0.5, TILE)

## Stands `unit`, a picture that rises from this building's roof and outlives an eviction of its
## scenery (a power station's stack, `StationStack`), at `foot` in the building's own coordinates:
## a child, so it is drawn over the roof and sorts with the building among the entities.
func stand_on_roof(unit: Node2D, foot: Vector2) -> void:
	unit.position = foot
	add_child(unit)

func _clear_roof_layers() -> void:
	if _station_layer != null:
		_station_layer.free()
		_station_layer = null

func _clear_roof_objects() -> void:
	_rotor_layers.clear()
	for object in _roof_objects:
		if is_instance_valid(object):
			object.free()
	_roof_objects.clear()

func _draw_station_layer() -> void:
	_draw_station_yard(hall_cols(), _station_layer)

func _furniture_texture(kind: int) -> StringName:
	match kind:
		_Furniture.VENT:
			return VENT_HOUSING
		_Furniture.HVAC_A:
			return HVAC_A
		_Furniture.HVAC_B:
			return HVAC_B
		_Furniture.DUCT_RUN:
			return DUCT_RUN
		_Furniture.SKYLIGHT_A:
			return SKYLIGHT_A
		_Furniture.SKYLIGHT_B:
			return SKYLIGHT_B
		_Furniture.VENT_STACK:
			return VENT_STACK
		_Furniture.SERVICE_BULKHEAD:
			return SERVICE_BULKHEAD
		_Furniture.EXHAUST_FAN:
			return EXHAUST_FAN
		_Furniture.PIPE_MANIFOLD:
			return PIPE_MANIFOLD
		_:
			return WATER_TANK

## A roof picture standing on its building, a child of it. It has no body: the Building's
## lot collision remains the sole gameplay geometry, while this node gives tall art the correct
## depth origin at its roof foot.
class RoofObject extends Node2D:
	## The building's library, handed before the object enters the tree.
	var atlas: AtlasLibrary
	var texture_key: StringName
	## West, east, south and north neighbors in roof-cell coordinates; -1 draws the whole asset.
	var duct_links := -1
	## The vent housing's turning rotor (`add_rotor()`), whose frame the building flips on its own
	## clock; null on every other unit.
	var rotor: SceneryLayer = null

	func _enter_tree() -> void:
		atlas.acquire(&"buildings")
		# Uniform scale about the foot also scales any rotor child and preserves depth sorting.
		scale = Vector2.ONE * Building._roof_equipment_scale(texture_key)

	func _exit_tree() -> void:
		atlas.release(&"buildings")

	func _draw() -> void:
		var texture := atlas.region(texture_key)
		if duct_links >= 0:
			_draw_duct(texture)
			return
		Sprites.draw_standing(self, texture, Vector2.ZERO)

	## Reuse the approved mounted duct's straight spans as joined sections. Source rectangles
	## exclude its elbow and away-facing mouth: no rotation can expose a false west/north opening.
	func _draw_duct(texture: Texture2D) -> void:
		var west := (duct_links & 1) != 0
		var east := (duct_links & 2) != 0
		var south := (duct_links & 4) != 0
		var north := (duct_links & 8) != 0
		if north or south:
			var top := -40.0 if north else -24.0
			var bottom := -8.0
			draw_texture_rect_region(texture, Rect2(-5, top, 10, bottom - top),
					Rect2(53, 26, 10, 16))
		if west or east:
			var left := -16.0 if west else -5.0
			var right := 16.0 if east else 5.0
			draw_texture_rect_region(texture, Rect2(left, -20, right - left, 20),
					Rect2(18, 44, 24, 20))
		else:
			# The upright source span carries no foot; keep its original elbow's support
			# beneath it so a north/south-only network is mounted too.
			draw_texture_rect_region(texture, Rect2(-6, -9, 12, 9), Rect2(52, 55, 12, 9))

	## Adds the independently redrawn rotor over the stationary generated housing. The building
	## owns phase and timing, so rebuilding this child never resets the motion. The rotor's two
	## frames are laid through `drawer`, handed on by the roof drawer that stands this unit
	## (`RoofDrawer`); a rotor nobody handed one (a developer's preview rig) lays them through one of
	## its own.
	func add_rotor(frame_b: bool, drawer: SceneryDrawer = null) -> SceneryLayer:
		var layer := SceneryLayer.new()
		layer.draw_through(drawer if drawer != null else SceneryDrawer.new())
		layer.show_frame_b(frame_b)
		var size := AtlasTable.baked().native_size(texture_key)
		var top_left := -Vector2(size.x * 0.5, size.y)
		layer.append(atlas.region(VENT_ROTOR),
				Rect2(top_left + VENT_ROTOR_RECT.position, VENT_ROTOR_RECT.size),
				atlas.region(VENT_ROTOR_B))
		add_child(layer)
		rotor = layer
		return layer

## One of the power station's stacks, standing on the station at its foot (`Building.stack_feet()`,
## `Building.stand_on_roof()`). A stack rises past its lot's north edge — 192px tall from a foot a
## few tiles south of that edge, so it reaches well into the street north of it, where she walks
## behind it. *(PLAYTEST-143: "the chimneys of the power plant render behind the player. they should
## be in front.")* A child of the station, it sorts with it at the lot's south edge, so it hides
## whatever stands behind the station as far as the stack reaches. It is a node of its own because
## its residency is: it stands taller than the station's own bounds (`Building._scenery_bounds()`).
## It acquires the `buildings` atlas group itself, since the picture is drawn on its own residency.
class StationStack extends ScenerySprite:
	## The city's library, handed before the stack enters the tree.
	var atlas: AtlasLibrary

	func _enter_tree() -> void:
		atlas.acquire(&"buildings")

	func _exit_tree() -> void:
		atlas.release(&"buildings")

	func _draw() -> void:
		if not residence().is_resident():
			return
		Sprites.draw_standing(self, atlas.region(Building.POWER_STATION_STACK), Vector2.ZERO)
