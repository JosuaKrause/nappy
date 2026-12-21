class_name Building
extends StaticBody2D
## A 2.5D extruded block, assembled from 32px facade and roof tiles.
##
## The node origin is the SOUTH edge centre of the lot, so y-sorting against the player
## uses the same ground plane the collision does. The lot spans local y in [-depth, 0].
##
## The building's drawn mass fills exactly its lot: the front wall takes the southern
## `_height` px and the roof takes what is left. That is what an oblique view of a taller
## building actually looks like — more wall, less roof — and it keeps every extrusion off
## the *ground* the player walks on.
##
## **A building stands among the world's y-sorted entities at its origin, walls and roof as one
## picture** (docs/CITY.md, "Rendering"). The mass extends a whole block north of that origin, so
## whatever stands with its feet north of the lot's south edge, beside the building or behind it, is
## hidden by the wall and the roof as far as its picture reaches over the lot, and whatever stands
## south of it, in front of the wall, is drawn over both. Roof equipment (`RoofObject`) and the
## power station's stacks (`StationStack`) are children of the building, so they sort with it and
## rise past the lot over whatever stands behind it.
##
##      lot top ─▶ ┌──────────┐  roof   y = -depth .. -height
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
## **A column with no walkable ground directly south of it draws no facade at all** —
## `_covered_ground_cols` — and whichever building stands there instead draws its own roof further
## north to meet it, `_roof_extension_rows` deep past its own lot's own north edge, so the two
## roofs read as one continuous surface rather than a floating wall with nobody able to stand in
## front of it. See each property's own doc.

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

## Every picture below is a region name on the `buildings` atlas group — `AtlasLibrary.
## region_name_for()`'s own rule, written as a literal since the group is baked before this file
## ever runs. `_enter_tree()`/`_exit_tree()` acquire and release the group on `_atlas`, so
## `_atlas.region()` only ever runs while it is held.
const WALL := &"buildings/wall"
const WALL_BASE := &"buildings/wall_base"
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
const WINDOW_DARK := &"buildings/window_dark"
const WINDOW_LIT := &"buildings/window_lit"
const WINDOW_TALL_DARK := &"buildings/window_tall_dark"
const WINDOW_TALL_LIT := &"buildings/window_tall_lit"
const WINDOW_SHUTTERED_DARK := &"buildings/window_shuttered_dark"
const WINDOW_SHUTTERED_LIT := &"buildings/window_shuttered_lit"

## Share of the wall cells that are lit at all. Fixed at build time, never per frame.
const LIT_WINDOW_CHANCE := 0.28
## Which window pair a building's upper floors use — rolled once per building, ordinary street
## variety rather than anything `_condition` or the day changes. `SHUTTERED` here is a building that
## was built that way, lit or dark like any other; a `BOARDED` block forces every building to it
## regardless of this roll, and forces it dark, since `_lit()` already answers false off
## `LIVED_IN` — see `window_texture()`.
enum _WindowStyle { PLAIN, TALL, SHUTTERED }
const TALL_WINDOW_CHANCE := 0.3
const SHUTTERED_WINDOW_CHANCE := 0.15

# ------------------------------------------------------------------- fronts ---
# A storefront replaces `WALL_BASE` across a two-column ground row (its own fill is opaque over the
# wall it sits on, the same way `WALL_BASE`'s plinth sits over the wall); an entrance door, a fire
# escape and a civic portico are overlays drawn after the wall, in front of everything a
# ground-floor cell already drew. The tint rules are untouched either way: none of these
# textures is multiplied by `Palette.building_wall` — they are already-coloured overlays, the
# same footing `WINDOW_DARK`/`WINDOW_LIT` already stand on. A door's transparent margin is what
# lets the building's own tinted wall show round its surround.

const STOREFRONT_TEXTURES: Array[StringName] = [
	&"buildings/storefront_a",
	&"buildings/storefront_b",
	&"buildings/storefront_c",
	&"buildings/storefront_d",
]
const STOREFRONT_AWNING_TEXTURES: Array[StringName] = [
	&"buildings/storefront_a_awning",
	&"buildings/storefront_b_awning",
	&"buildings/storefront_c_awning",
	&"buildings/storefront_d_awning",
]
## A shuttered shopfront: always on a `BOARDED` block, and — beneath the curve's own threshold —
## on a share of ordinary `LIVED_IN` commercial ground too, the city's own services failing ahead
## of any one block turning. See `_ground_floor_texture()`.
const STOREFRONT_SHUTTERED_TEXTURES: Array[StringName] = [
	&"buildings/storefront_a_shuttered",
	&"buildings/storefront_b_shuttered",
	&"buildings/storefront_c_shuttered",
	&"buildings/storefront_d_shuttered",
]
## One floor of a fire escape — a balcony with its flight hanging below it to the balcony one floor
## down — and the same balcony with the flight taken out, for the first floor's floor line. `a` has a
## potted plant on its balcony, `b` does not, and which one shows is rolled balcony by balcony
## rather than once for the whole escape — see `FIRE_ESCAPE_POT_SHARE` and `_draw_fire_escape()`.
## Every flight faces the same way on both.
const FIRE_ESCAPE_A := &"buildings/fire_escape_a"
const FIRE_ESCAPE_B := &"buildings/fire_escape_b"
const FIRE_ESCAPE_PLATFORM_A := &"buildings/fire_escape_platform_a"
const FIRE_ESCAPE_PLATFORM_B := &"buildings/fire_escape_platform_b"
const CIVIC_PORTICO := &"props/civic_portico"
## The one way in a multi-story front with no storefront and no portico has — see
## `_entrance_door_bay()`. 32×36px, a whole wall cell wide and rising four pixels into the row above
## the way a storefront does, drawn standing on the ground line at its column's centre. An
## `INDUSTRIAL` front gets the heavier steel one; every other purpose that gets a door gets the
## plain one.
const ENTRANCE_DOOR := &"buildings/entrance_door"
const ENTRANCE_DOOR_INDUSTRIAL := &"buildings/entrance_door_industrial"
## The neighbor's boarded window, from day 11 on: a 32×32 overlay, the same cell and registration
## as `WINDOW_DARK`, drawn over whichever window picture `_neighbor_window_bay` already has so the
## front's own lintel and sill stay. `CityFronts.board_neighbor_window()` picks the bay and boards it through
## `board_neighbor_window_at()`, the setter, its one caller in the game.
const NEIGHBOR_WINDOW_SEALED := &"buildings/window_boarded_sealed"
## **A burnt building is drawn burnt, not only dark**: *"the *building* is what needs to be burnt"*
## (olive-koala, statement 4). Under `Condition.BURNT` every window is the burnt-out
## one (black to the back of the room, glass in shards, soot over the lintel), the tall one where the
## building's windows are tall, an entrance door is
## the burnt doorway boarded shut, a storefront pair is the gutted shop, and the front parapet is
## the charred, broken coping — each in its intact picture's own canvas and registration, drawn
## where the intact one would be. The wall and roof keep their own tinted fills: the wall drained
## to ash (`Palette.burnt_wall()`) so the soot shows black on it, the roof blackened
## (`Palette.burnt()`).
const WINDOW_BURNT := &"buildings/window_burnt"
const WINDOW_TALL_BURNT := &"buildings/window_tall_burnt"
const ENTRANCE_DOOR_BURNT := &"buildings/entrance_door_burnt"
const STOREFRONT_BURNT := &"buildings/storefront_burnt"
## The charred parapet comes as two pictures broken in different places, drawn on alternate
## columns, so a long front does not repeat one bite every tile.
const ROOF_EDGE_S_BURNT: Array[StringName] = [
	&"buildings/roof_edge_s_burnt",
	&"buildings/roof_edge_s_burnt_b",
]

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

## Share of a storefront cell that gets the sloped-awning variant instead of the plain one.
const STOREFRONT_AWNING_SHARE := 0.35
## Share of `RESIDENTIAL` buildings tall enough for one (`FIRE_ESCAPE_MIN_FLOORS`) that get a
## fire escape at all.
const FIRE_ESCAPE_SHARE := 0.3
## The fewest floors a front carries a fire escape on — three floors, the top one plain, one
## flight and the ground floor's platform (`_fire_escape_landings()`). *(2026-09-23, the player,
## PLAYTEST-124.md statement 17: "a two floor building cannot have a fire escape".)* On two, the
## escape would be the platform alone, a balcony with no way down.
const FIRE_ESCAPE_MIN_FLOORS := 3
## Share of any one balcony — a stair piece or the ground-floor platform, on either escape a front
## carries — that shows the potted-plant picture, rolled independently balcony by balcony rather
## than once for the whole escape. *(2026-09-23, the player, PLAYTEST-124.md statement 19: "the
## flower pot version should be chosen at random.")* A third reads as lived-in without turning busy.
const FIRE_ESCAPE_POT_SHARE := 1.0 / 3.0
## How wide the picture of a fire escape is, in pixels.
const FIRE_ESCAPE_WIDTH := 48.0
## How far apart (in pixels, centre to centre) two escapes on the same front must stand at least.
## *(2026-09-23, the player, PLAYTEST-124.md statement 20: "a wide building front could support two
## fire escapes but only if there is enough of a gap between them (at least 1.5 full fire escape
## widths between them)".)* 1.5 widths of gap between the pictures' own edges and half a width at each
## end of it, so 2.5 widths. It is a distance on the wall, whatever a bay is; how many bays make it is
## the grid's answer (`_escape_gap_bays()`).
const FIRE_ESCAPES_APART := 2.5 * FIRE_ESCAPE_WIDTH
## How far (in pixels, centre to centre) a door keeps clear of a fire escape where it can: half of the
## escape's picture and half of the door's, 32px wide, so the landing hides none of the door.
const DOOR_CLEAR_OF_ESCAPE := (FIRE_ESCAPE_WIDTH + _DOOR_PICTURE_WIDTH) * 0.5
## How far up its door the point of a way in is (`way_in_local_point()`), in pixels over the ground
## line: half a tile. **Not half a floor**: it is where a touch made from the sidewalk is measured to
## (`door_reach()`, worked out from it), so it stays as near the sidewalk as it is
## whatever a floor's height is, and is on the door of any.
const WAY_IN_HEIGHT := TILE * 0.5
## How high the ground floor's pictures of a door and a shop are: four pixels more than a tile.
const _GROUND_PICTURE_HEIGHT := 36.0
## How wide the pictures of an entrance door and of the civic portico are.
const _DOOR_PICTURE_WIDTH := 32.0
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
	VENT_STACK, WATER_TANK, SERVICE_BULKHEAD, EXHAUST_FAN, PIPE_MANIFOLD, POWER_STATION_STACK,
	&"illustrated/house-roofs/water_tower", &"illustrated/house-roofs/chimney",
	&"illustrated/house-roofs/chimney_small", &"illustrated/house-roofs/skylight_long",
	&"illustrated/house-roofs/skylight_small", &"illustrated/house-roofs/stair_house",
	&"illustrated/house-roofs/air_handler", &"illustrated/house-roofs/condenser",
	&"illustrated/house-roofs/blower_a", &"illustrated/house-roofs/mushroom",
	&"illustrated/house-roofs/flues", &"illustrated/house-roofs/pipe_run"]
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
	BURNT,    ## Burnt out: blackened, windows and doors gone, the parapet charred — see `WINDOW_BURNT`.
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

## Whether this building is her own — the one exception to the ground floor's blank-wall-or-shops
## rule (`_draws_window_at()`) and to a `RESIDENTIAL` front's fire escape (`_build_front()`): every
## other multi-story building's ground floor never shows a window, and a `RESIDENTIAL` front rolls
## one fire escape in `FIRE_ESCAPE_SHARE` of the time; her own building carries neither, since she
## has a stair inside instead (the player, PLAYTEST-128.md: "the home building shouldn't have a fire
## escape (it has a double staircase inside)"). Set through `stand_on_home_block()` by
## `City._spawn_buildings()` from the building's own lot and `CityMap.home_block_coordinate()`, so every Building on the home block counts as hers, not only
## whichever lot the door notch happens to touch. The fire-escape roll itself still runs on every
## front regardless of this flag — only whether the column is kept depends on it — so flipping this
## never moves any other roll on `_build_front()`'s own stream. Flipping it after the front is
## already built rebuilds the front (`_rebuild()`), so a fire escape rolled before the flag was set
## does not survive it. Her own building (`_is_her_building`) draws a window in every column of every floor.
var _is_home_building := false

## Whether this is her own building: the home-block lot her street door stands in front of. Handed
## over by `City._spawn_buildings()`, which works the lot out once (`City._is_door_lot()`), through
## `mark_as_her_building()`; `CityFronts` asks it through `is_her_building()`.
var _is_her_building := false

## The world-space x-span, `[min, max)`, of her street door when this is her building, else
## `Vector2.ZERO`. The door is a separate sprite in front of the wall, 26px wide against a 32px
## column, so it may straddle two columns; those draw plain wall on the ground floor rather than a
## window showing around the door (PLAYTEST-124, statement 11).
var _door_span := Vector2.ZERO

## Tells the building whether it is her own (see `_is_her_building`) and, when it is, where her
## street door stands (`door_x_range`, `City._door_world_x_range()`): a redraw, since both decide
## which windows are drawn.
func mark_as_her_building(hers: bool, door_x_range: Vector2) -> void:
	_is_her_building = hers
	_door_span = door_x_range if hers else Vector2.ZERO
	queue_redraw()

## Whether this is her own building, the lot her street door stands in front of.
func is_her_building() -> bool:
	return _is_her_building

## Per-column: true where the tile directly south of this front's own ground row is another
## building rather than walkable ground, so nobody can ever stand in front of that column, and that
## building's roof reaches up to cover it (`docs/CITY.md`, "A front is district and block
## purpose"); a column nothing covers stays false and keeps its facade. Set by `City`,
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
## skips a covered column's whole facade, wall and window alike — see `_roof_extension_rows` for
## what stands in its place.
var _covered_ground_cols: Array[bool] = []

## Per ground-floor column, whether another building's roof covers it rather than walkable ground
## standing in front of it (see `_covered_ground_cols`): a copy, empty for a front nobody told about
## any. `City.assign_roof_extensions()` reads it to find the roof that has to reach up to it.
func covered_ground_cols() -> Array[bool]:
	return _covered_ground_cols.duplicate()

## Per-column: true where another building's roof covers part of the column and walkable ground or
## another front the rest, as at the end of a lot laid over a street, whose tiles are wider than a
## column. Its facade is drawn, since part of it shows, and nothing stands in it (`_bay_is_open()`).
var _partly_covered_cols: Array[bool] = []

## Hands this front which of its ground-floor columns are covered, one entry per column (see
## `_covered_ground_cols`), and which are in part (`_partly_covered_cols`), and rebuilds it, since the
## door's column depends on both.
func mark_covered_ground_cols(cols: Array[bool], in_part: Array[bool] = []) -> void:
	_covered_ground_cols = cols
	_partly_covered_cols = in_part
	_rebuild()

## Whether another roof covers part of ground-floor column `col` and not the rest
## (`_partly_covered_cols`).
func _is_partly_covered(col: int) -> bool:
	return col >= 0 and col < _partly_covered_cols.size() and _partly_covered_cols[col]

## Whether ground-floor column `col` is covered (`_covered_ground_cols`), defaulting to false for an
## index the array does not reach.
func _is_covered(col: int) -> bool:
	return _covered_ground_cols[col] if col >= 0 and col < _covered_ground_cols.size() else false

## **Whether `bay` is a bay something can stand in**: one of the front's whole ones (`bays()`) with no
## tile of it covered (`_covered_ground_cols`). A window, a door, a shop, a fire escape and a portico
## each ask it, so none stands in part of a bay: where a front leaves part of one, at its east end or
## beside a covered tile, the tiles that are left are blank wall.
func _bay_is_open(bay: int) -> bool:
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

## Per-column: how many extra roof rows this front draws north of its own lot, continuing its own
## roof tiles and colour up to the roof line of whichever building stands north of it and covers
## one of its columns — so a covered front's hidden facade reads as one roof meeting another,
## never a patch. Set by `City.assign_roof_extensions()` for every building, hers included (a
## building providing the cover is a fact about what stands north of it, not about whose front it
## covers — the exemption in `_covered_ground_cols` is the other side of this relationship). The
## count at column `col` is exactly the covered building's own `wall_tiles()`: enough rows of roof
## to reach the exact world row that building's own roof already starts at, so the two textures
## meet edge to edge with no gap and no overlap. Sized to `columns()`, or empty for a front covering
## nothing; `_extension_rows()` reads an index past the end as 0, the same convention
## `_is_covered()` already uses. A geometry fact, not a roll, but the roof furniture's own pool
## reaches onto the extension (`_roof_layout()`), so `extend_roof_over()` rebuilds rather than
## only redrawing — before `add_child()`, where `City` already hands it over, that is a no-op.
var _roof_extension_rows: Array[int] = []

## Hands the front the rows its roof runs on north over the covered building, one entry per
## column (`_roof_extension_rows`), and rebuilds it (`City.assign_roof_extensions()`'s call).
func extend_roof_over(rows: Array[int]) -> void:
	_roof_extension_rows = rows
	_rebuild()

## Per column of the front, how many px the roof is drawn up the screen past the lot's north edge, over
## the sidewalk behind the building; 0 where something else lies behind. Drawing only.
var _roof_reach: Array[float] = []

## Hands the building how far its roof reaches over the sidewalk behind it, in px, one entry per
## column (`_roof_reach`), and redraws it.
func reach_over_the_sidewalk(px_by_column: Array[float]) -> void:
	_roof_reach = px_by_column
	queue_redraw()

## How many px column `col`'s roof is drawn past the lot's north edge.
func _reach(col: int) -> float:
	return _roof_reach[col] if col >= 0 and col < _roof_reach.size() else 0.0

## Per-column: whether this front's own extension at that column reaches into another rectangle
## of the *same* courtyard lot rather than a genuinely separate building. A single-block or
## apartment-complex courtyard is cut into up to four rectangles around its hole
## (`City.assign_roof_extensions()`'s own doc), each its own `Building`, but physically it is one
## building with one roof that turns its corners — so where one piece's extension meets another
## piece's roof, neither draws a lip: this piece withholds `ROOF_EDGE_N` at the extension's top,
## and the covered piece withholds `ROOF_EDGE_S` at that column (`_seamless_cover_cols`). Between
## two separate buildings the extension still caps, since that lip is the real, visible step
## between two roofs. Sized to `columns()`, or empty when nothing needs the distinction;
## `_extension_is_seamless()` reads an index past the end as false, the same convention
## `_roof_extension_rows` and `_covered_ground_cols` already use. Drawing only, so a redraw is all a
## change needs. Handed over with `_seamless_cover_cols` by `mark_courtyard_seams()`.
var _roof_extension_seamless: Array[bool] = []

## Per-column: true where this front's covered column is covered by another piece of the same
## courtyard lot (the covered side of `_roof_extension_seamless`), so the roof in front carries on
## into this one and this column's first roof row draws no `ROOF_EDGE_S` lip. Set by
## `City.assign_roof_extensions()`; empty for everything else, read as false past the end
## (`_is_seamlessly_covered()`). Drawing only, so a redraw is all a change needs.
var _seamless_cover_cols: Array[bool] = []

## Hands this front where its roof runs on into another piece of its own courtyard lot rather than
## stepping to a separate building, one entry per column (empty where none does), and redraws it:
## `extension` at the top of its own roof extension (see `_roof_extension_seamless`), `covered` at
## the first roof row over a covered column (see `_seamless_cover_cols`).
## `City.assign_roof_extensions()` finds both sides of every such seam.
func mark_courtyard_seams(extension: Array[bool], covered: Array[bool]) -> void:
	_roof_extension_seamless = extension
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

## Whether column `col`'s own extension is seamless (`_roof_extension_seamless`), defaulting to
## false for an index the array does not reach.
func _extension_is_seamless(col: int) -> bool:
	return _roof_extension_seamless[col] if col >= 0 and col < _roof_extension_seamless.size() \
			else false

## Whether column `col` is covered by another piece of its own courtyard lot
## (`_seamless_cover_cols`), defaulting to false for an index the array does not reach.
func _is_seamlessly_covered(col: int) -> bool:
	return _seamless_cover_cols[col] if col >= 0 and col < _seamless_cover_cols.size() else false

## The upper-floor column the neighbor's boarded window (`NEIGHBOR_WINDOW_SEALED`) draws over,
## from day 11 on, or -1 for every building but the one `CityFronts.board_neighbor_window()` picked: the
## one lot the door notch stands in front of, on its third floor — row index 3, since the ground
## floor is row 0 and the first floor the one above it, as the escape counts them — the nearest
## column above the door itself. Her own floor, down the hall from her own door (PLAYTEST-131).
## That lot's height is fixed rather than rolled (`City.HOME_BUILDING_WALL_ROWS`), always at least
## four wall rows, so the third floor `neighbor_window_floor()` names is always there — off the top
## of the screen at the normal camera on her doorstep, facing away down the street, but in frame
## once she turns to face the building. Set once and never rolled itself, so a redraw is all a
## change needs.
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

## The torn pictures this front draws its sheets through, handed over by `PosterWalls.setup()` to
## every front it dresses; a front with no posters needs none.
var _poster_art: PosterArt = null

## Hands this front the torn pictures its sheets are drawn through (`PosterWalls.setup()`'s call
## for every front it dresses).
func use_poster_art(art: PosterArt) -> void:
	_poster_art = art

## The posters on this front's blank ground-floor cells: column -> a cell as `PosterState` holds
## it (`kind`, `tear`, `under`, `under_tear`, `side`). Handed over whole by `PosterWalls.refresh()`,
## which owns what is pasted where; this only draws it. A column that is not blank is never handed
## one, so nothing here re-checks the window or door rules.
var _posters: Dictionary = {}

## Whether the neighbor has been taken, which draws this front's wanted notices with her face
## crossed out (`PosterArt.texture_for()`). Handed over with `_posters` by `PosterWalls.refresh()`,
## which asks the run; a front holds no run of its own.
var _neighbor_taken := false

## The resistance's tags on this front's blank ground-floor cells, column -> `GraffitiLook`: the
## ones whose paint lies over the cell's sheet, or on bare wall, and the ones beneath a sheet. Handed
## over by `PosterWalls`, which owns which tag stands where and the rule of paint and paper; this
## only draws them (`_draw_graffiti()`).
var _graffiti_over: Dictionary = {}
var _graffiti_under: Dictionary = {}

## The pictures each sign of the resistance is sprayed with on a wall, the outline (with its mist)
## and then the fill, each a white layer tinted by its color (`GraffitiLook`).
const GRAFFITI_LAYERS := {
	GraffitiLook.Sign.SPROUT: [&"graffiti/sprout_wall_outline", &"graffiti/sprout_wall_fill"],
	GraffitiLook.Sign.TWO_BIRDS: [&"graffiti/two_birds_wall_outline", &"graffiti/two_birds_wall_fill"],
	GraffitiLook.Sign.CLOSED_EYE: [&"graffiti/closed_eye_wall_outline",
			&"graffiti/closed_eye_wall_fill"],
}
## Where a sign's 32 by 30 picture stands from its cell's top-left corner, before its shift along
## the wall: four pixels up, so the sign's foot sits above the plinth on plain wall.
const GRAFFITI_ON_WALL := Vector2(0.0, -4.0)

## Equips the building before the city adds it: its atlas and the roof and front drawers it draws
## through. The city registers it with the scenery itself, so it is not resident on its own
## (`residence()`). See `_atlas`, `_roof_drawer` and `_front_drawer`.
func equip(library: AtlasLibrary, roofs: RoofDrawer, fronts: FrontDrawer) -> void:
	_atlas = library
	_roof_drawer = roofs
	_front_drawer = fronts
	_residence = _new_residence(false)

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
			_things_on_the_roof)

## What stands on this roof and casts a shadow: every unit of its layout and the station's stacks.
## Asked of a building in the tree, resident or not, since a roof beside this one wants to know.
func _things_on_the_roof() -> Array[RoofShadows.Thing]:
	var things: Array[RoofShadows.Thing] = []
	for entry in _roof_layout():
		var picture := _picture_of(entry)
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

## Today's day number, for the ambient-shutter roll in `_ground_floor_texture()` — read against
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

## Whether the city has power. With it off every window is dark whatever `_condition` and the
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
## One entry per wall cell, row-major from the ground up: true where the light is on.
var _windows: Array[bool] = []
## This building's own upper-floor window style — one of `_WindowStyle`, rolled once with
## `_windows` itself. A building keeps its own style once a `BOARDED` block that forced
## `SHUTTERED` un-boards.
var _window_style := _WindowStyle.PLAIN
## One entry per two-column storefront, index into `STOREFRONT_TEXTURES`/`STOREFRONT_AWNING_
## TEXTURES`/`STOREFRONT_SHUTTERED_TEXTURES` — populated only for a `COMMERCIAL` building.
var _storefront_variant: Array[int] = []
var _storefront_awning: Array[bool] = []
## One fixed roll per two-column storefront, compared against `Tuning.degradation_for(day) *
## AMBIENT_SHUTTER_SHARE` in `_ground_floor_texture()` — a shop with a low roll here closes early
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

func _exit_tree() -> void:
	_clear_roof_layers()
	_clear_roof_objects()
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
	_build_front()
	_build_entrance()
	if _residence.is_resident():
		_prepare_scenery()
	else:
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
		_windows.clear()
		_roof_furniture.clear()
		_roof_shade = ShadeArea.new()
		set_process(false)
		RenderingServer.canvas_item_clear(get_canvas_item())
		queue_redraw()

func _scenery_bounds() -> Rect2:
	var extension := 0
	for rows_above in _roof_extension_rows:
		extension = maxi(extension, rows_above)
	# Furniture may rise above the extended roof; the bound includes the full tile canvases.
	return Rect2(global_position - Vector2(_footprint.x * 0.5 + TILE,
			_footprint.y + extension * TILE + TILE * 2),
			_footprint + Vector2(TILE * 2, extension * TILE + TILE * 3))

func _prepare_scenery() -> void:
	if _scenery_clock:
		_vent_timer = fmod(_scenery_clock.elapsed(), VENT_FRAME_INTERVAL)
		_vent_frame_b = int(_scenery_clock.elapsed() / VENT_FRAME_INTERVAL) % 2 == 1
	_build_windows()
	_build_roof_furniture()
	_build_roof_layers()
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
func rows() -> int:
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
	return clampi(roundi(_height / TILE), 1, maxi(1, rows() - 1))

## Rows of visible roof once the wall has taken its share of the lot.
func roof_tiles() -> int:
	return rows() - wall_tiles()

## How many whole bays the front has: one window's width of it each (`FrontGrid`).
func bays() -> int:
	return _grid.bays_in(_whole_columns())

## How many whole floors the wall has (`FrontGrid`).
func _floors() -> int:
	return _grid.floors_in(wall_tiles())

## Whether a window is showing a light. Only a lived-in block ever does: a boarded street is
## the same street with nobody in it, and that reads at a glance where a colour shift alone
## would not.
func _lit(index: int) -> bool:
	if _condition != Condition.LIVED_IN or not _powered:
		return false
	return _windows[index] if index < _windows.size() else false

## Window lighting is fixed at build time, not rolled per frame, or the city would flicker.
func _build_windows() -> void:
	var rng := _window_rolls()
	_windows.clear()
	for i in bays() * _floors():
		_windows.append(rng.randf() < LIT_WINDOW_CHANCE)
	_window_style = _style_rolled(rng.randf())

## The windows' own stream, at its start: one roll for each window's light, then one for the style
## of them all.
func _window_rolls() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	return rng

static func _style_rolled(roll: float) -> _WindowStyle:
	if roll < SHUTTERED_WINDOW_CHANCE:
		return _WindowStyle.SHUTTERED
	if roll < SHUTTERED_WINDOW_CHANCE + TALL_WINDOW_CHANCE:
		return _WindowStyle.TALL
	return _WindowStyle.PLAIN

## The style its windows are drawn in, whether or not its scenery is resident, which is when they are
## rolled (`_build_windows()`): the same roll, read past the lights'. A boarded building is
## shuttered whatever it rolled.
func _shown_window_style() -> _WindowStyle:
	if _condition == Condition.BOARDED:
		return _WindowStyle.SHUTTERED
	var rng := _window_rolls()
	for i in bays() * _floors():
		rng.randf()
	return _style_rolled(rng.randf())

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
				for index in HouseKit.SHOPS.size():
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
		# Away from the corner columns where there is room to choose one, so the escape does not
		# sit on top of `WALL_EDGE_W`/`WALL_EDGE_E`'s own parapet turn.
		var first_bay := rng.randi_range(1, bay_count - 2) if bay_count >= 3 \
				else rng.randi_range(0, maxi(0, bay_count - 1))
		# Rolled on every front of two rows or more and only then dropped from the ones too short
		# to carry it, so the stream is consumed exactly as far on every front and the bound can
		# move without moving a roll. Her own building rolls this the same as any other
		# `RESIDENTIAL` front and then drops it the same way this front already drops one that is
		# too short to carry it — she has a stair inside instead (the player, PLAYTEST-128.md:
		# "the home building shouldn't have a fire escape (it has a double staircase inside)") — so
		# `_is_home_building` moves nothing else on this stream either. A covered column
		# (`_bay_is_open()`) drops it the same way: no platform or brackets ever reach a
		# column nobody can stand in front of, and no picture exists for a stair with nothing
		# under its lowest landing, so the whole escape goes rather than only its ground floor.
		if _floors() >= FIRE_ESCAPE_MIN_FLOORS and not _is_home_building and _bay_is_open(first_bay) \
				and _bay_is_open(first_bay + 1):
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
## A second escape's own bay can land on a covered one (`_bay_is_open()`) even where the
## first did not, since the two are independent columns; dropped afterward, the same "roll still
## runs, only the result is dropped" way `_build_front()` already drops a covered first column,
## rather than reaching into `_roll_fire_escape_extras()`'s own candidate list to keep that pure
## function's stream untouched by anything but its own arguments.
func _build_fire_escape_extras(bay_count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("escape:%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	var extras := _roll_fire_escape_extras(bay_count, _escape_gap_bays(), _fire_escape_bays[0],
			_fire_escape_landings(), rng)
	var kept_bays: Array[int] = []
	var kept_pots := {}
	for bay: int in extras["bays"]:
		if _bay_is_open(bay) and _bay_is_open(bay + 1):
			kept_bays.append(bay)
			kept_pots[bay] = extras["pots"][bay]
	_fire_escape_bays = kept_bays
	_fire_escape_pots = kept_pots

## How many bays apart two escapes on this front stand at least: the fewest that are
## `FIRE_ESCAPES_APART`, four at a bay of one tile.
func _escape_gap_bays() -> int:
	return _grid.bays_covering(FIRE_ESCAPES_APART)

## The fewest bays a front needs to even try for a second escape, where two stand `gap` bays apart at
## least. Both escapes keep off the corner bays, so each is drawn from the interior range
## `[1, bays - 2]`, which has to span the gap: `(bays - 2) - 1 >= gap`, seven bays at a bay of one tile.
static func _second_escape_min_bays(gap: int) -> int:
	return gap + 3

## The pure roll behind `_build_fire_escape_extras()`, split out as a function of its inputs the way
## `_door_bay_from()` already is. `gap` is `_escape_gap_bays()`, and `first_bay` is the bay `_build_front()`'s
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
		for bay in range(1, bay_count - 1):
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
## awning, shutter or fire-escape roll. Read after `_build_front()`, since the door keeps clear of
## every fire escape the front has — see `_door_bay_from()`. `_fire_escape_bays` already holds both
## columns by the time this runs, since `_rebuild()` calls `_build_front()` first, so a second
## escape is avoided the same way the first always was and the door's own roll — its tiering and
## how many values it draws from the `door:` stream — is unchanged on any front that still has zero
## or one. `_open_bays()` is read the same way: it only narrows which bays the tiers
## already offer, so a front with nothing in front of it rolls exactly as before.
func _build_entrance() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("door:%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	_door_bay = _door_bay_from(bays(), _open_bays(), _fire_escape_bays,
			_grid.bays_covering(DOOR_CLEAR_OF_ESCAPE), rng)

## The door's bay, of the `bay_count` the front has, rolled from the first non-empty tier: an interior
## bay `clear_from` bays or more from every fire escape (`DOOR_CLEAR_OF_ESCAPE`), then any bay that far
## from all of them, then any bay but an escape's own. `escapes` holds zero, one or two bays. An
## escape's landing is wider than the door's own margin leaves room for, eight pixels into both
## neighbors of a bay of one tile, so a door nearer than that would be half hidden; the corner bays
## come second only as the courtesy a fire escape pays `WALL_EDGE_W`/`WALL_EDGE_E`, since the door's
## own margin clears the edge line. Only the `open_bays` are in any tier (`_open_bays()`), so the door
## only ever *lands* on a reachable bay — re-placed onto whichever one the tiers still offer rather
## than simply dropped — without spending a second `randi_range()` call: exactly one tier yields
## exactly one call, whatever it excludes. Returns -1 where every bay is covered, escaped or otherwise
## excluded from all three tiers — a front with no reachable bay has no door.
static func _door_bay_from(bay_count: int, open_bays: Array[int], escapes: Array[int],
		clear_from: int, rng: RandomNumberGenerator) -> int:
	var tiers: Array[Array] = [[], [], []]
	for bay in open_bays:
		var clear := true
		for escape in escapes:
			if absi(bay - escape) < clear_from:
				clear = false
				break
		var interior := bay_count < 3 or (bay > 0 and bay < bay_count - 1)
		if clear and interior:
			tiers[0].append(bay)
		if clear:
			tiers[1].append(bay)
		if not escapes.has(bay):
			tiers[2].append(bay)
	for tier in tiers:
		if not tier.is_empty():
			var picked: int = tier[rng.randi_range(0, tier.size() - 1)]
			return picked
	return -1

## The ground-floor bay this front's entrance door stands in, or -1 for a front that has none:
## a multi-story front is a way in, and a front that already has one gets no second. A storefront
## is a commercial front's way in and the portico is a civic front's; her own building has her
## street door already cut into her block; a one-row facade keeps its
## windows and has no door; the power station draws its own. A commercial front too narrow for a
## single complete storefront — one column — is the one commercial front that gets a door. Reading
## whether the storefront or portico actually *draws* (`_has_visible_storefront()`,
## `_portico_is_drawn()`) rather than only whether one was rolled matters: a front whose only way
## in rolled entirely onto covered columns still needs its own door, on whatever reachable column
## `_door_bay` already is.
func _entrance_door_bay() -> int:
	if _power_station or _is_home_building or _floors() < 1:
		return -1
	if _district == GameEnums.BlockPurpose.CIVIC and _portico_is_drawn():
		return -1
	if _district == GameEnums.BlockPurpose.COMMERCIAL and _has_visible_storefront():
		# The bay the shops leave over at the east end is the house's own door.
		var last := bays() - 1
		return last if last % _grid.shop_bays() == 0 and _bay_is_open(last) else -1
	return _door_bay

## Where this front's way in stands, as a local x on its ground line: the entrance door's column
## (`_entrance_door_bay()`), else the civic portico (`_portico_x()`),
## else the drawn shop nearest `near` — and `near` itself on a front with none of them,
## a one-floor facade, which keeps its windows and has no door. Day 8's task ends at the burnt
## building's door (`CityFronts.way_in_behind()`): *"or better to the door"* (sandy-egret).
func _way_in_local_x(near: float) -> float:
	var door := _entrance_door_bay()
	if door >= 0:
		return _bay_middle_x(door)
	if _portico_is_drawn():
		return _portico_x()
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

## The name of the door part for this front: steel on an `INDUSTRIAL` block, the boarded doorway on a burnt
## building, and one of three house doors on every other.
func _entrance_door_part() -> String:
	if _condition == Condition.BURNT:
		return "door_burnt"
	if _district == GameEnums.BlockPurpose.INDUSTRIAL:
		return "door_steel"
	return "door_" + HouseKit.DOORS[posmod(_variant / 7, HouseKit.DOORS.size())]

# ------------------------------------------------------------------ drawing ---

## Whether floor `level` draws a window in bay `bay`: every bay that is whole and open does, but on the
## ground floor the ones a door, a shop or the portico stands in.
func _draws_window_at(level: int, bay: int) -> bool:
	if level < 0 or level >= _floors() or not _bay_is_open(bay):
		return false
	if level > 0:
		return true
	if _is_her_building:
		return not _bay_under_door(bay)
	return bay != _entrance_door_bay() \
			and not _shop_is_drawn(bay - bay % _grid.shop_bays()) \
			and not (_portico_is_drawn() and _civic_entrance_bays().has(bay))

## Whether this front draws a window at floor `level`, bay `bay`: `_draws_window_at()`'s answer, for
## the one caller that places something over a window (`CityFronts.board_neighbor_window()`).
func has_window_at(level: int, bay: int) -> bool:
	return _draws_window_at(level, bay)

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

## What shows on this front, as numbers (`BuildingFacade`), for what is drawn over it without being
## part of it: the fire that burns on it. Null for the power station, which draws a front of its own.
## Read off the same rolls the drawing is, resident or not, so the two agree; it stands in the world,
## so it is asked of a building in the tree.
func facade() -> BuildingFacade:
	if _power_station:
		return null
	var west := _bay_west_x(0)
	var open: Array[Vector2i] = []
	for col in columns():
		if _is_covered(col):
			continue
		if not open.is_empty() and open[-1].y == col:
			open[-1].y = col + 1
		else:
			open.append(Vector2i(col, col + 1))
	var windows: Dictionary[Vector2i, Vector2] = {}
	var shops := PackedFloat32Array()
	for bay in bays():
		for level in _floors():
			if _draws_window_at(level, bay):
				windows[Vector2i(bay, level)] = _window_corner(bay, level) - Vector2(west, 0.0)
		if bay % _grid.shop_bays() == 0 and _shop_is_drawn(bay):
			shops.append(_bay_west_x(bay) - west + TILE)
	var units: Array[Vector2i] = []
	for unit in _roof_layout():
		units.append_array(unit["cells"] as Array[Vector2i])
	var shown := BuildingFacade.new(global_position + Vector2(west, 0.0), wall_tiles(), roof_tiles(),
			open).with_windows(windows, false) \
			.with_shops(shops).with_standing_out(_standing_out_from(west)).with_roof_units(units)
	var door := _entrance_door_bay()
	return shown if door < 0 \
			else shown.with_an_entrance(_bay_middle_x(door) - _DOOR_PICTURE_WIDTH * 0.5 - west)

## What stands out from this wall in front of its windows, in the order it is drawn, each foot measured from
## `west` on the ground line: the fire escapes, and the portico.
func _standing_out_from(west: float) -> Array[BuildingFacade.Overlay]:
	var found: Array[BuildingFacade.Overlay] = []
	for piece in _pieces_standing_out():
		var picture := HouseKit.front(piece.part())
		var size := Vector2(AtlasTable.baked().native_size(picture))
		found.append(BuildingFacade.Overlay.new(picture,
				_corner_of(piece) + Vector2(size.x * 0.5 - west, size.y)))
	return found

## The floor `_neighbor_window_bay` draws the boarded overlay on: the top one of her building's three.
func neighbor_window_floor() -> int:
	return 2

## A part of the front in a bay of a floor (`HouseKit`).
class Piece extends RefCounted:
	var _part: String
	var _bay: int
	var _level: int

	func _init(which: String, in_bay: int, on_floor: int) -> void:
		_part = which
		_bay = in_bay
		_level = on_floor

	func part() -> String:
		return _part

	func bay() -> int:
		return _bay

	func level() -> int:
		return _level

func _draw() -> void:
	if not _residence.is_resident():
		return
	var tint := _variant if _tint_variant < 0 else _tint_variant
	var hall := hall_cols()
	if _power_station:
		_draw_station_facade(wall_tiles(), hall)
		_draw_station_roof(Palette.building_roof(tint), hall)
	else:
		var roof_colour := Palette.house_roof(tint)
		_draw_house_roof(Palette.burnt(roof_colour) if is_burnt() else roof_colour)
	# Over the roof and its lips, and under everything that stands on it, since that is this
	# building's children.
	if not _roof_shade.is_empty():
		_shadow_drawer.shade(self, _roof_shade)
	if not _power_station:
		_draw_house_front(Palette.HOUSE_WALL_BURNT if is_burnt() else Palette.house_wall(tint))
	if _station_layer != null:
		_station_layer.queue_redraw()

## How many rows of roof the column with the most has, its extension with them.
func _most_roof_rows(hall: Vector2i) -> int:
	var most := roof_tiles()
	for col in range(hall.x, hall.y):
		most = maxi(most, roof_tiles() + _extension_rows(col))
	return most

## The power station's roof, of the tiles it has always had.
func _draw_station_roof(colour: Color, hall: Vector2i) -> void:
	for row in _most_roof_rows(hall):
		for col in range(hall.x, hall.y):
			if row >= roof_tiles() + _extension_rows(col):
				continue
			var at := _cell(col, wall_tiles() + row)
			_front_drawer.paint(self, ROOF, at, colour)
			var edges := _roof_cell_edges(col, row)
			if edges & ROOF_EDGE_BIT_S:
				_front_drawer.paint(self, ROOF_EDGE_S, at)
			if edges & ROOF_EDGE_BIT_N:
				_front_drawer.paint(self, ROOF_EDGE_N, at)
			if edges & ROOF_EDGE_BIT_W:
				_front_drawer.paint(self, ROOF_EDGE_W, at)
			if edges & ROOF_EDGE_BIT_E:
				_front_drawer.paint(self, ROOF_EDGE_E, at)

## Where the low walls round a roof end on it, from its edges, and how far their own shade reaches.
const _FAR_WALL := 10.0
const _SIDE_WALL := 5.0
const _WALL_SHADE := 4.0

## A house's roof: its covering, a pattern of 16 by 8 tiles that begins elsewhere on every house, the low
## walls round it and the shade of the far one and the eastern one on it, and its reach over a sidewalk
## behind it.
func _draw_house_roof(colour: Color) -> void:
	var burnt := "_burnt" if is_burnt() else ""
	var surface := HouseKit.roof("surface" + burnt)
	var begins := Vector2i(_lot.position.x * 7 + 5, _lot.position.x * 3 + _lot.position.y)
	for row in _most_roof_rows(hall_cols()):
		for col in columns():
			if row >= roof_tiles() + _extension_rows(col):
				continue
			var at := _cell(col, wall_tiles() + row)
			var from := Vector2(posmod(col + begins.x, 16), 7 - posmod(row + begins.y, 8)) * TILE
			_front_drawer.paint_part(self, surface, Rect2(from, Vector2(TILE, TILE)), at, colour)
			var edges := _roof_cell_edges(col, row)
			var top := at
			if edges & ROOF_EDGE_BIT_N and _reach(col) > 0.0:
				# The covering goes on from the foot of the pattern's next row.
				top.y -= _reach(col)
				from.y = (7 - posmod(row + 1 + begins.y, 8)) * TILE + TILE - _reach(col)
				_front_drawer.paint_part(self, surface, Rect2(from, Vector2(TILE, _reach(col))), top, colour)
			var spots: Array[Vector2] = [at]
			if top != at:
				spots.append(top)
			if edges & ROOF_EDGE_BIT_S:
				_front_drawer.paint(self, HouseKit.roof("edge_south" + burnt), at)
			if edges & ROOF_EDGE_BIT_N:
				_front_drawer.paint(self, HouseKit.roof("edge_north" + burnt), top)
				draw_rect(Rect2(top + Vector2(0.0, _FAR_WALL), Vector2(TILE, _WALL_SHADE)), Palette.SHADOW)
			for spot in spots:
				if edges & ROOF_EDGE_BIT_W:
					_front_drawer.paint(self, HouseKit.roof("edge_west" + burnt), spot)
				if edges & ROOF_EDGE_BIT_E:
					_front_drawer.paint(self, HouseKit.roof("edge_east" + burnt), spot)
			if edges & ROOF_EDGE_BIT_E:
				var under := _FAR_WALL + _WALL_SHADE if edges & ROOF_EDGE_BIT_N else 0.0
				draw_rect(Rect2(top + Vector2(TILE - _SIDE_WALL - _WALL_SHADE, under),
						Vector2(_WALL_SHADE, at.y + TILE - top.y - under)), Palette.SHADOW)

## The stretches of the front that are drawn, each from its first tile column to the one after its last.
func _open_runs() -> Array[Vector2i]:
	var runs: Array[Vector2i] = []
	for col in columns():
		if _is_covered(col):
			continue
		if not runs.is_empty() and runs[-1].y == col:
			runs[-1].y = col + 1
		else:
			runs.append(Vector2i(col, col + 1))
	return runs

## **A house's front**, put together from the parts of `HouseKit`: the bricks, the foot and the band of stone at
## every floor, the rain pipes, the top floor's windows, the ledge at the roof whose shade lies on them, and
## then every other window, the door or the shops, the sheets and signs, and what stands out from the wall.
func _draw_house_front(wall_colour: Color) -> void:
	var high := wall_tiles() * TILE
	var stone: Array[String] = ["_burnt" if is_burnt() else ""]
	var stones: Array[String] = [""]
	if is_burnt():
		stones = ["_burnt_a", "_burnt_b"]
	var runs := _open_runs()
	for run in runs:
		var from := _west() + run.x * TILE
		var to := minf(_west() + run.y * TILE, -_west())
		_draw_bricks(from, to, high, wall_colour)
		_draw_band("plinth", stone, 0.0, from, to)
		for level in range(1, _floors()):
			_draw_band("course", stones, -(level - 1) * _grid.floor_height(), from, to)
		_draw_the_ends(run, from, to, high)
	var top := _floors() - 1
	for bay in bays():
		if _draws_window_at(top, bay) and not is_burnt():
			_draw_piece(Piece.new(_window_part(top, bay), bay, top))
	for run in runs:
		_draw_band("cornice", stones, -high, _west() + run.x * TILE, minf(_west() + run.y * TILE, -_west()))
	for level in (_floors() if is_burnt() else top):
		for bay in bays():
			if _draws_window_at(level, bay):
				_draw_piece(Piece.new(_window_part(level, bay), bay, level))
	for bay in range(0, bays(), _grid.shop_bays()):
		if _shop_is_drawn(bay):
			_draw_piece(Piece.new(_shop_part(bay / _grid.shop_bays()), bay, 0))
	if _entrance_door_bay() >= 0:
		_draw_piece(Piece.new(_entrance_door_part(), _entrance_door_bay(), 0))
	_draw_graffiti(_graffiti_under)
	_draw_posters()
	_draw_graffiti(_graffiti_over)
	for piece in _pieces_standing_out():
		_draw_piece(piece)

func _draw_piece(piece: Piece) -> void:
	_front_drawer.paint(self, HouseKit.front(piece.part()), _corner_of(piece))

## The top-left corner of a piece's picture, in local space.
func _corner_of(piece: Piece) -> Vector2:
	return Vector2(_bay_west_x(piece.bay()), -piece.level() * _grid.floor_height()) \
			- HouseKit.foot_of(piece.part())

## The bricks from `from` to `to` along the ground line, `high` px of them: a pattern of four bays by three
## floors that begins at the house's west end on the sidewalk.
func _draw_bricks(from: float, to: float, high: float, colour: Color) -> void:
	var bricks := HouseKit.front("bricks")
	var size := Vector2(AtlasTable.baked().native_size(bricks))
	var foot := 0.0
	while foot < high:
		var tall := minf(size.y, high - foot)
		var x := from
		while x < to:
			var into := fposmod(x - _west(), size.x)
			var wide := minf(size.x - into, to - x)
			_front_drawer.paint_part(self, bricks, Rect2(into, size.y - tall, wide, tall),
					Vector2(x, -foot - tall), colour)
			x += wide
		foot += tall

## A band of stone, the part `part` with one of `ends` to its name in turn, one to a bay, on the line `line`
## and cut to the stretch from `from` to `to`.
func _draw_band(part: String, ends: Array[String], line: float, from: float, to: float) -> void:
	var wide := _grid.bay_width()
	var bay := floori((from - _west()) / wide)
	while _bay_west_x(bay) < to:
		var begins := _bay_west_x(bay)
		var west := maxf(begins, from)
		var picture := HouseKit.front(part + ends[posmod(bay, ends.size())])
		var tall := AtlasTable.baked().native_size(picture).y
		_front_drawer.paint_part(self, picture,
				Rect2(west - begins, 0.0, minf(begins + wide, to) - west, tall),
				Vector2(west, line - HouseKit.foot_of(part).y))
		bay += 1

## The ends of a stretch of wall: the house's own edge, and a rain pipe where the stretch ends with the house,
## which over a shop ends on its roof.
func _draw_the_ends(run: Vector2i, from: float, to: float, high: float) -> void:
	var burnt := "_burnt" if is_burnt() else ""
	var last := (bays() - 1) - (bays() - 1) % _grid.shop_bays()
	for level in _floors():
		var part := HouseKit.front(("pipe_on" if level > 0 else "pipe") + burnt)
		var line := -level * _grid.floor_height() - HouseKit.foot_of("pipe").y
		if run.x == 0 and (level > 0 or not _shop_is_drawn(0)):
			_front_drawer.paint(self, part, Vector2(from + HouseKit.PIPE_WEST, line))
		if run.y == columns() and (level > 0 or not (bays() % 2 == 0 and _shop_is_drawn(last))):
			_front_drawer.paint(self, part, Vector2(to + HouseKit.PIPE_EAST, line))
	for x: float in [from, to - 1.0]:
		draw_rect(Rect2(x, -high, 1.0, high), Palette.HOUSE_EDGE)

## Which parapet overlays roof cell (`col`, `row`) draws, as `ROOF_EDGE_BIT_*` flags, or 0 for a
## cell that is not roof at all. Row 0 is the roof's front lip, directly above the wall, and a
## column's roof runs `roof_tiles()` rows plus its own extension. `_draw()` draws exactly this.
## - **S** on row 0, except where another piece of the same courtyard lot carries its roof on into
##   this one (`_is_seamlessly_covered()`).
## - **N** on a column's top row, except where that top is a seamless extension, which the covered
##   piece's own roof carries on above.
## - **W**/**E** on the building's own ends, and on a taller column's face wherever the
##   neighbouring column's roof has already stopped: the step between an extended column and a
##   shorter one, the same picture the building's true end uses, so a partly covered front reads
##   as one roof with a step in it rather than a taller patch dropped beside a shorter one.
func _roof_cell_edges(col: int, row: int) -> int:
	var hall := hall_cols()
	var roof_rows := roof_tiles()
	var col_rows := roof_rows + _extension_rows(col)
	if col < hall.x or col >= hall.y or row < 0 or row >= col_rows:
		return 0
	var edges := 0
	if row == 0 and not _is_seamlessly_covered(col):
		edges |= ROOF_EDGE_BIT_S
	if row == col_rows - 1 and not (_extension_rows(col) > 0 and _extension_is_seamless(col)):
		edges |= ROOF_EDGE_BIT_N
	if col == hall.x or row >= roof_rows + _extension_rows(col - 1):
		edges |= ROOF_EDGE_BIT_W
	if col == hall.y - 1 or row >= roof_rows + _extension_rows(col + 1):
		edges |= ROOF_EDGE_BIT_E
	return edges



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
	for row in rows():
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
	var past := row + 1 - rows()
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

## Top-left corner of the cell of bay `bay` on floor `level`, in local space (`FrontGrid.window_rect()`
## moved to the front's own foot).
func _bay_cell(bay: int, level: int) -> Vector2:
	return _grid.window_rect(bay, level).position + Vector2(_bay_west_x(0), 0.0)

## Top-left corner of the 32 px square round the pane of the window of `bay` on floor `level`, for what burns
## in it (`facade()`).
func _window_corner(bay: int, level: int) -> Vector2:
	return Vector2(_bay_middle_x(bay) - TILE * 0.5, -level * _grid.floor_height() - 52.0)

## The name of the part of the shop number `store`: gutted on a burnt building, boarded up on a boarded
## block, shut early where the city's services fail (`_is_shut_early()`), and else open, under an awning or a
## board.
func _shop_part(store: int) -> String:
	if _condition == Condition.BURNT:
		return "shop_burnt"
	var shop := "shop_" + HouseKit.SHOPS[_storefront_variant[store]]
	if _condition == Condition.BOARDED:
		return shop + "_boarded"
	if _is_shut_early(store):
		return shop + "_shut"
	return shop if _storefront_awning[store] else shop + "_board"

## Whether the shop number `store` has closed for good by today: `Tuning.degradation_for(day) *
## AMBIENT_SHUTTER_SHARE` has passed its own fixed roll.
func _is_shut_early(store: int) -> bool:
	return _storefront_shutter_severity[store] < Tuning.degradation_for(_day) * AMBIENT_SHUTTER_SHARE

## Whether the shop beginning at bay `first`, a multiple of `FrontGrid.shop_bays()`, actually draws as
## a storefront: a complete shop within `_storefront_variant`'s own range, with every one of its bays
## whole and open (`_bay_is_open()`) — a shop's own span
## only ever lands on reachable bays, the same as the entrance door. The roll behind
## `first` still ran in `_build_front()` regardless; this only says whether it gets painted.
func _shop_is_drawn(first: int) -> bool:
	if _storefront_variant.is_empty():
		return false
	var shop := _grid.shop_bays()
	var store := first / shop
	if store >= _storefront_variant.size():
		return false
	for bay in range(first, first + shop):
		if not _bay_is_open(bay):
			return false
	return true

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
## reachable, since one picture cannot show a door on one bay and no facade at all on its
## covered neighbour, and none on a front too narrow for a bay. `_entrance_door_bay()` reads this the
## same way it reads `_has_visible_storefront()`.
func _portico_is_drawn() -> bool:
	var entrance := _civic_entrance_bays()
	for bay in entrance:
		if not _bay_is_open(bay):
			return false
	return not entrance.is_empty()

## Where the portico's middle stands along the ground line, in local space: between its two bays.
func _portico_x() -> float:
	var entrance := _civic_entrance_bays()
	return 0.0 if entrance.is_empty() else _bay_west_x(entrance[-1])

## The places of this front a sheet may hang, tile column -> the middle of the sheet along the ground line,
## from the west: the wall between two ground floor windows, and one on every shop, on its shut or boarded
## window or its open one's glass. Never on a house window. The column is the one of the sidewalk tile she
## tears it from.
func _sheet_places() -> Dictionary[int, float]:
	var places: Dictionary[int, float] = {}
	if _power_station or _is_home_building:
		return places
	for bay in bays():
		if bay % _grid.shop_bays() == 0 and _shop_is_drawn(bay):
			places[_grid.tiles_of_bays(bay) + 3] = _bay_west_x(bay) + 110.0
		elif _draws_window_at(0, bay) and _draws_window_at(0, bay + 1):
			places[_grid.tiles_of_bays(bay + 1)] = _bay_west_x(bay + 1)
	return places

## The cells of the ground floor a poster may hang on, a tile each round the middle of its sheet
## (`_sheet_places()`), in local space from the west. Read by `PosterWalls`, and `column_of_cell()` names
## each by its column.
func blank_ground_floor_cells() -> Array[Rect2]:
	var result: Array[Rect2] = []
	var places := _sheet_places()
	var columns_from_the_west: Array[int] = places.keys()
	columns_from_the_west.sort()
	for col in columns_from_the_west:
		result.append(Rect2(places[col] - TILE * 0.5, -TILE, TILE, TILE))
	return result

## The tile column a cell `blank_ground_floor_cells()` handed out is torn from, which is what its sheet
## and its tag are handed over by (`hand_over_posters()`, `hand_over_graffiti()`).
func column_of_cell(cell: Rect2) -> int:
	return floori((cell.get_center().x - _west()) / TILE + _HAIR)

## Whether the sheet place in tile column `col` is on the wall between two windows, where a sign of the
## resistance may be sprayed, and not on a shop.
func is_between_windows(col: int) -> bool:
	return col % _grid.tiles_of_bays(1) == 0 and _sheet_places().has(col)

## The sheets on the blank ground-floor cells (`_posters`), after the plinth and before the door and
## fire escapes, so a fire escape's platform, whose brackets reach eight pixels into the columns
## beside it, still stands in front of a sheet pasted there. Drawn at their own colours, never the
## wall's tint. A burnt front has lost them with its paint. An older sheet showing under a newer
## one is drawn first, shifted the other way — see `PosterArt.UNDER_OFFSET`.
func _draw_posters() -> void:
	if _posters.is_empty() or _condition == Condition.BURNT:
		return
	var places := _sheet_places()
	for col: int in _posters:
		if not places.has(col):
			continue
		var cell: Dictionary = _posters[col]
		# The sheet's foot is 25 px over the sidewalk, between two windows' sills and heads, and 6 lower on glass.
		var on_glass := not is_between_windows(col) and _condition != Condition.BOARDED \
				and not _is_shut_early(_grid.bay_of_tile(col) / _grid.shop_bays())
		var at := Vector2(places[col] - TILE * 0.5, -44.0 if on_glass else -50.0)
		var side := float(cell["side"])
		var over := Vector2.ZERO
		if int(cell["under"]) != PosterState.NONE:
			_front_drawer.hang(self, _poster_art.texture_for(_atlas, int(cell["under"]),
					int(cell["under_tear"]), _neighbor_taken),
					at + PosterArt.UNDER_OFFSET * Vector2(side, 1.0))
			over = PosterArt.OVER_OFFSET * Vector2(side, 1.0)
		_front_drawer.hang(self, _poster_art.texture_for(_atlas, int(cell["kind"]), int(cell["tear"]),
				_neighbor_taken), at + over)

## The resistance's tags in `tags` (column -> `GraffitiLook`), each two paints of its sign, the
## outline and then the fill over it, in its pair's colors, at its cell's corner moved by
## `GRAFFITI_ON_WALL` and its shift. Drawn round the sheets (`_draw()`: the tags beneath, the sheets,
## the tags over) and before the door and the fire escapes, so those stand in front of the paint
## as they stand in front of a sheet. A burnt front draws none, as it draws no sheet: the paint went
## with the fire, and the tag is not moved to another wall.
func _draw_graffiti(tags: Dictionary) -> void:
	if tags.is_empty() or _condition == Condition.BURNT:
		return
	var places := _sheet_places()
	for col: int in tags:
		if not places.has(col):
			continue
		var tag: GraffitiLook = tags[col]
		var layers: Array = GRAFFITI_LAYERS[tag.which_sign()]
		var at := Vector2(places[col] - TILE * 0.5 + clampf(tag.shift(), -2.0, 2.0), -54.0)
		var outline: StringName = layers[0]
		var fill: StringName = layers[1]
		_front_drawer.paint(self, outline, at, tag.outline())
		_front_drawer.paint(self, fill, at, tag.fill())

## The two bays the portico stands in, in the middle of the front, or none on a front that is not `CIVIC` or
## has fewer.
func _civic_entrance_bays() -> Array[int]:
	var result: Array[int] = []
	if _district == GameEnums.BlockPurpose.CIVIC and bays() >= 2:
		var first := (bays() - 2) / 2
		result.assign([first, first + 1])
	return result

## The name of the window part of bay `bay` on floor `level`: burnt, shuttered on a boarded block or a
## building that rolled shutters, tall on the first floor of one that rolled those, and else a room of its
## own, dark or lit. Every one of a ground floor has bars.
func _window_part(level: int, bay: int) -> String:
	var bars := "_bars" if level == 0 else ""
	if _condition == Condition.BURNT:
		return "window_burnt_top" if level == _floors() - 1 and level > 0 else "window_burnt" + bars
	if bay == _neighbor_window_bay and level == neighbor_window_floor():
		return "window_sealed"
	var lit := _lit(level * bays() + bay)
	var light := "lit_" if lit else "dark_"
	if _condition == Condition.BOARDED or _window_style == _WindowStyle.SHUTTERED:
		return "window_" + light + "shutters" + bars
	var under_a_landing := level > 0 and _is_under_an_escape(bay)
	if _window_style == _WindowStyle.TALL and level == 1 and _floors() > 2 and not under_a_landing:
		return "window_tall_lit" if lit else "window_tall_dark"
	var rooms := HouseKit.LIT_ROOMS if lit else HouseKit.DARK_ROOMS
	if under_a_landing:
		rooms = HouseKit.FLAT_LIT_ROOMS if lit else HouseKit.FLAT_DARK_ROOMS
	var roll := hash("room:%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	return "window_" + light + rooms[posmod(roll + bay * 2 + level * 3, rooms.size())] + bars

## Whether a fire escape's landings stand before bay `bay`: each spans two.
func _is_under_an_escape(bay: int) -> bool:
	return _fire_escape_bays.has(bay) or _fire_escape_bays.has(bay - 1)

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

## What stands out from the wall, in the order it is drawn: each fire escape's landings from the lowest up,
## each with its flight down to the one below, and its ladder to the roof, and the portico.
func _pieces_standing_out() -> Array[Piece]:
	var found: Array[Piece] = []
	for bay in _fire_escape_bays:
		var pots: Dictionary = _fire_escape_pots.get(bay, {})
		for level in _fire_escape_landings():
			var pot := "b" if pots.get(level, false) else "a"
			found.append(Piece.new(("escape_landing_" if level == 1 else "escape_") + pot, bay, level))
		found.append(Piece.new("escape_roof", bay, _floors() - 1))
	if _portico_is_drawn():
		found.append(Piece.new("portico", _civic_entrance_bays()[0], 0))
	return found

# ------------------------------------------------------------- roof furniture ---

## Caches this building's roof layout (`_roof_layout()`) for the roof layers to draw, once per
## `_rebuild()` rather than once per frame, the same contract `_build_windows()` already keeps,
## and notes whether any unit is a vent, whose rotor turns on the building's own clock.
func _build_roof_furniture() -> void:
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
	if not _power_station:
		return _house_roof_layout()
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

## What may stand on a house's roof by its district, the likelier ones several times.
const _HOUSE_ROOF_THINGS: Array[StringName] = [&"water_tower", &"chimney", &"stair_house", &"skylight_long",
	&"chimney_small", &"skylight_small", &"chimney", &"condenser", &"mushroom"]
const _WORKS_ROOF_THINGS: Array[StringName] = [&"air_handler", &"blower_a", &"flues", &"condenser",
	&"pipe_run", &"skylight_long", &"air_handler", &"mushroom"]
const _CIVIC_ROOF_THINGS: Array[StringName] = [&"stair_house", &"skylight_long", &"skylight_small",
	&"skylight_long", &"air_handler"]
## The px of a roof one thing is given, and the most that stand on one.
const _ROOF_PX_A_THING := 15000.0
const _MOST_ROOF_THINGS := 5
## The fewest rows of roof a water tower stands on, and the fewest anything does: a lower roof is bare.
const _TOWER_ROWS := 5
const _FURNISHED_ROWS := 3

## A house's roof units in the form of `_roof_layout()`, each with the `thing` it is (`HouseKit.roof_thing()`) and
## where the middle of its foot is (`at`): rolled from the building's place alone, each laid on a spot where
## its picture keeps off the walls round the roof and off the others. Hers has a chimney and the skylight over
## her stairs.
func _house_roof_layout() -> Array[Dictionary]:
	var units: Array[Dictionary] = []
	var rows_free := roof_tiles()
	if not _roof_extension_rows.is_empty():
		var everywhere: int = _roof_extension_rows.min()
		rows_free += everywhere
	if rows_free < _FURNISHED_ROWS or columns() < 3:
		return units
	var head := -wall_tiles() * TILE
	var far := head - rows_free * TILE
	if _is_her_building:
		_add_a_thing(units, &"chimney", Vector2(_west() + 60.0, far + 60.0), head)
		_add_a_thing(units, &"skylight_long", Vector2(_west() + 220.0, (far + head) * 0.5 + 14.0), head)
		return units
	var things := _HOUSE_ROOF_THINGS
	if _district == GameEnums.BlockPurpose.INDUSTRIAL:
		things = _WORKS_ROOF_THINGS
	elif _district in [GameEnums.BlockPurpose.CIVIC, GameEnums.BlockPurpose.BIG_BUILDING]:
		things = _CIVIC_ROOF_THINGS
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("house-roof:%d:%d:%d" % [_variant, int(global_position.x), int(global_position.y)])
	var pool: Array[StringName] = []
	for thing in things:
		if thing != &"water_tower" or rows_free >= _TOWER_ROWS:
			pool.insert(rng.randi_range(0, pool.size()), thing)
	var ground := Rect2(_west() + 14.0, far + 14.0, _footprint.x - 28.0, head - far - 28.0)
	var wanted := clampi(roundi(ground.get_area() / _ROOF_PX_A_THING), 1, _MOST_ROOF_THINGS)
	var taken: Array[Rect2] = []
	for thing in pool:
		if units.size() >= wanted:
			break
		var foot := HouseKit.roof_thing(thing).foot()
		var covers := HouseKit.roof_thing(thing).covers()
		var size := Vector2(AtlasTable.baked().native_size(HouseKit.roof(thing)))
		var room := Rect2(ground.position + Vector2(-covers.position.x, foot.y),
				ground.size - Vector2(covers.size.x, foot.y + covers.end.y))
		if room.size.x < 0.0 or room.size.y < 0.0:
			continue
		for attempt in 12:
			var at := (room.position + Vector2(rng.randf(), rng.randf()) * room.size).round()
			var over := Rect2(at - foot, Vector2(size.x, foot.y + covers.end.y)).grow(8.0)
			var meets := func(other: Rect2) -> bool: return other.intersects(over)
			if taken.any(meets):
				continue
			taken.append(over)
			_add_a_thing(units, thing, at, head)
			break
	units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (a["at"] as Vector2).y < (b["at"] as Vector2).y)
	return units

## Adds `thing` with its foot at `at` to the units, with the roof cells it covers over the wall's head `head`.
func _add_a_thing(units: Array[Dictionary], thing: StringName, at: Vector2, head: float) -> void:
	var covers := HouseKit.roof_thing(thing).covers()
	var cells: Array[Vector2i] = []
	for row in range(floori((head - at.y - covers.end.y) / TILE),
			floori((head - at.y - covers.position.y) / TILE) + 1):
		for col in range(floori((at.x + covers.position.x - _west()) / TILE),
				floori((at.x + covers.end.x - _west()) / TILE) + 1):
			cells.append(Vector2i(col, row))
	units.append({"cell": cells[0], "cells": cells, "span": 1, "kind": _Furniture.SKYLIGHT_A,
		"texture": HouseKit.roof(thing), "thing": thing, "at": at})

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
## `_roof_cell_edges()` gives a lip. Empty for a roof under three columns wide or whose tallest
## column is under three rows deep, which has no interior cell at all. **The order is
## load-bearing:** the shuffle permutes positions, so a building with nothing to cover lands its
## units where an unextended roof always has only because its pool is the same cells in the same
## row-major order. The rows below `roof_tiles()` take no lip check, since no step or seam lip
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
		var object := _roof_drawer.draw(self, cell, _picture_of(entry), anchor,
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
	if entry.has("thing"):
		var thing: StringName = entry["thing"]
		var at: Vector2 = entry["at"]
		var size := Vector2(AtlasTable.baked().native_size(HouseKit.roof(thing)))
		return at - HouseKit.roof_thing(thing).foot() + Vector2(size.x * 0.5, size.y)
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

## The picture of the unit `entry` of the roof layout.
func _picture_of(entry: Dictionary) -> StringName:
	return HouseKit.roof(entry["thing"] as StringName) if entry.has("thing") \
			else _furniture_texture(entry["kind"])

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
