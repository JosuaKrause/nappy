extends RefCounted
## What a `Building`'s front shows, read off the pictures it was drawn with.
##
## A building paints its front through the `FrontDrawer` it is handed (`Building.equip()`), and
## `RecordingFrontDrawer` records every picture it is told to paint instead of painting it. This reads
## the record by where each picture was put, in the building's own space: a wall cell's top-left
## corner is `(left_edge() + col * TILE, -(row + 1) * TILE)`, rows counted north from the ground line,
## with the last column drawn back to the lot's east edge (`Building.columns()`), and a picture stood on its foot (a door, a balcony, the portico) is put at the middle
## of its bottom edge. That layout is the front's drawn geometry, so a suite asking where a window or
## a door shows asks the picture and not a member of the building that decided it.
##
## Build one with `FrontReads.new_building()`, add it to the tree, let two frames pass (`UI.frames()`),
## then `look()` at it.

const RecordingFrontDrawer := preload("res://tests/recording_front_drawer.gd")
## This script, to name the type `look()` answers.
const Reads := preload("res://tests/front_reads.gd")

const TILE := Building.TILE

## The building and the drawer it was handed.
var building: Building
var drawer: RecordingFrontDrawer

## What the front shows now, on its own canvas: the entries of `RecordingFrontDrawer.shown()`.
var _shown: Array[Dictionary] = []
## What of it is painted, by cell (`painted()`), empty until it is asked for.
var _painted: Array[Dictionary] = []
## The roof's reach over the sidewalk behind the building, the entries drawn on from a top roof cell
## (`Building.reach_over_the_sidewalk()`): in no cell of the front, so in none of the reads by row.
var _reaches: Array[Dictionary] = []

## Where the recording drawer a building was handed here is kept on it (`Object.set_meta()`), for
## `look()` to read.
const _DRAWER_META := &"front_reads_drawer"

## A building whose front `grid` divides, the game's grid unless a suite says another, handed a
## recording drawer, not yet in the tree, equipped as the city equips one (`Building.equip()`). An equipped building waits for the residency to stand its scenery up, so
## this one has its scenery made resident once it is ready, as the residency makes a building in
## view resident (a building draws nothing while it is not).
static func new_building(grid := FrontGrid.new()) -> Building:
	var made := Building.new(grid)
	_equip(made, AtlasLibrary.new())
	made.ready.connect(func() -> void: made.residence().set_resident(true), CONNECT_ONE_SHOT)
	return made

## Hands a building a recording drawer in place of the real one a city gave it, the way the city
## hands one (`Building.equip()`, over `library`, the one the building draws from, with a roof
## drawer of its own), has its scenery resident, and asks for a redraw. `equip()` gives the building a standing of its
## own, made resident here, which the city's residency does not hold: a suite that watches a
## building does not move the view off it.
static func watch(building: Building, library: AtlasLibrary) -> void:
	_equip(building, library)
	building.residence().set_resident(true)
	building.queue_redraw()

## Equips `building` over `library` with a recording front drawer, kept on it for `look()`.
static func _equip(building: Building, library: AtlasLibrary) -> void:
	var drawer := RecordingFrontDrawer.new()
	building.equip(library, RoofDrawer.new(library), drawer)
	building.set_meta(_DRAWER_META, drawer)

## The reads of `building`'s front as it was last drawn.
static func look(building: Building) -> Reads:
	var reads := Reads.new()
	reads.building = building
	reads.drawer = building.get_meta(_DRAWER_META) as RecordingFrontDrawer
	reads.refresh()
	return reads

## Reads the drawer's record again, after the building has been drawn once more.
func refresh() -> void:
	_shown.clear()
	_painted.clear()
	_reaches.clear()
	var far := {}
	for entry in drawer.shown():
		if entry.canvas == building and entry.picture == Building.ROOF and entry.height < INF:
			far[entry.at] = true
	for entry in drawer.shown():
		if entry.canvas == building:
			(_reaches if far.has(entry.at) else _shown).append(entry)

## The window pictures a front can show.
static func window_pictures() -> Array[StringName]:
	return [Building.WINDOW_DARK, Building.WINDOW_LIT, Building.WINDOW_TALL_DARK,
			Building.WINDOW_TALL_LIT, Building.WINDOW_SHUTTERED_DARK, Building.WINDOW_SHUTTERED_LIT,
			Building.WINDOW_BURNT, Building.WINDOW_TALL_BURNT]

## The pictures a ground floor shows in a column: the plinth or a shop.
static func ground_pictures() -> Array[StringName]:
	var found: Array[StringName] = [Building.WALL_BASE, Building.STOREFRONT_BURNT]
	found.append_array(Building.STOREFRONT_TEXTURES)
	found.append_array(Building.STOREFRONT_AWNING_TEXTURES)
	found.append_array(Building.STOREFRONT_SHUTTERED_TEXTURES)
	return found

## The pictures an escape's balconies are drawn with.
static func escape_pictures() -> Array[StringName]:
	return [Building.FIRE_ESCAPE_A, Building.FIRE_ESCAPE_B, Building.FIRE_ESCAPE_PLATFORM_A,
			Building.FIRE_ESCAPE_PLATFORM_B]

## The pictures an entrance door is drawn with.
static func door_pictures() -> Array[StringName]:
	return [Building.ENTRANCE_DOOR, Building.ENTRANCE_DOOR_INDUSTRIAL, Building.ENTRANCE_DOOR_BURNT]

## The local x of the left edge of column 0.
func left_edge() -> float:
	return building.column_span(0).x - building.global_position.x

## The column a picture painted with its top-left corner at x `at_x` starts in.
func column_of_corner(at_x: float) -> int:
	var last := building.columns() - 1
	if is_equal_approx(at_x + building.global_position.x, building.column_span(last).x):
		return last
	return roundi((at_x - left_edge()) / TILE)

## The column of `entry`, a painted picture. A roof carried on over the building behind is drawn back to that
## building's end where it ends inside a column (`Building.extend_roof_over()`), so its last cell there lies over
## part of the cell beside it: it is read as the column it was moved from, by the side that cell is on. A
## lip painted along part of a cell (`FrontDrawer.paint_across()`) is no whole column's: -1 (`lips_along()`).
func _column_of(entry: Dictionary) -> int:
	if entry.has("width"):
		return -1
	var at: Vector2 = entry.at
	var off := fposmod(at.x - left_edge(), TILE)
	if off < 0.01 or off > TILE - 0.01 or is_equal_approx(
			at.x + building.global_position.x, building.column_span(building.columns() - 1).x):
		return column_of_corner(at.x)
	for other in _shown:
		if other.picture == Building.ROOF and other.at.y == at.y and other.at.x > at.x and other.at.x < at.x + TILE:
			return floori((at.x - left_edge()) / TILE)
	return ceili((at.x - left_edge()) / TILE)

## The column a picture stood with the middle of its bottom edge at x `foot_x` stands in.
func column_of_foot(foot_x: float) -> int:
	return floori((foot_x - left_edge()) / TILE)

## The row a cell painted with its top-left corner at y `at_y` is in, counted north from the ground
## line. The upper windows are lifted two pixels over a door or a shop, which this absorbs.
static func row_of_corner(at_y: float) -> int:
	return roundi(-at_y / TILE) - 1

## Every picture painted (not stood) on the front, as `{"picture", "col", "row", "at", "colour"}`.
## Worked out once for each `refresh()`.
func painted() -> Array[Dictionary]:
	if not _painted.is_empty():
		return _painted
	for entry in _shown:
		if not entry.standing:
			_painted.append({"picture": entry.picture, "col": _column_of(entry),
					"row": row_of_corner(entry.at.y), "at": entry.at, "colour": entry.colour})
	return _painted

## Every picture stood on its foot on the front, as `{"picture", "col", "foot"}`.
func stood() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry in _shown:
		if entry.standing:
			found.append({"picture": entry.picture, "col": column_of_foot(entry.at.x),
					"foot": entry.at})
	return found

## The window picture drawn in wall cell (`col`, `row`), or `&""` where none is.
func window_at(col: int, row: int) -> StringName:
	for entry in painted():
		if entry.col == col and entry.row == row and window_pictures().has(entry.picture):
			return entry.picture
	return &""

## Every wall cell a window is drawn in, as `Vector2i(col, row)`.
func window_cells() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for entry in painted():
		if window_pictures().has(entry.picture):
			found.append(Vector2i(entry.col, entry.row))
	return found

## The window picture of every wall cell the front draws one in, row by row and column by column
## within a row: the style and which cells are lit, in one list.
func window_pictures_in_order() -> Array[StringName]:
	var found: Array[StringName] = []
	for row in building.wall_tiles():
		for col in building.columns():
			var picture := window_at(col, row)
			if picture != &"":
				found.append(picture)
	return found

## The picture the ground floor shows in column `col` (the plinth, or the shop whose pair starts
## there), or `&""` where it shows none: the second column of a pair, or one nothing is drawn in.
func ground_floor_at(col: int) -> StringName:
	for entry in painted():
		if entry.col == col and ground_pictures().has(entry.picture):
			return entry.picture
	return &""

## The column the entrance door is drawn in, or -1 when the front draws none.
func door_col() -> int:
	for entry in stood():
		if door_pictures().has(entry.picture):
			return entry.col
	return -1

## The entrance door's picture, or `&""` when the front draws none.
func door_picture() -> StringName:
	for entry in stood():
		if door_pictures().has(entry.picture):
			return entry.picture
	return &""

## Every balcony drawn, as `{col: {row: picture}}`: `row` is the floor line the balcony stands on.
## A balcony stood on the foot `-(row - 1) * TILE` is the one on floor line `row`.
func balconies() -> Dictionary:
	var found := {}
	for entry in stood():
		if not escape_pictures().has(entry.picture):
			continue
		var row := roundi(1.0 - entry.foot.y / TILE)
		if not found.has(entry.col):
			found[entry.col] = {}
		found[entry.col][row] = entry.picture
	return found

## The columns a fire escape is drawn in, ascending.
func escape_cols() -> Array[int]:
	var cols: Array[int] = []
	for col: int in balconies():
		cols.append(col)
	cols.sort()
	return cols

## How many balconies the front draws.
func balcony_count() -> int:
	var count := 0
	for col: int in balconies():
		count += (balconies()[col] as Dictionary).size()
	return count

## Whether the civic portico is drawn.
func portico_drawn() -> bool:
	for entry in stood():
		if entry.picture == Building.CIVIC_PORTICO:
			return true
	return false

## The columns the portico covers: those its 32px picture, stood at its foot, overlaps.
func portico_cols() -> Array[int]:
	var cols: Array[int] = []
	for entry in stood():
		if entry.picture != Building.CIVIC_PORTICO:
			continue
		for col in building.columns():
			var x := left_edge() + col * TILE
			if x < entry.foot.x + TILE * 0.5 and x + TILE > entry.foot.x - TILE * 0.5:
				cols.append(col)
	return cols

## Whether anything of the facade is drawn in column `col`: a wall cell, a window, a shop, a door or
## a balcony, below the roof. A column covered up to its head draws none.
func facade_drawn_in(col: int) -> bool:
	for entry in painted():
		if entry.col == col and entry.row < building.wall_tiles() and entry.picture != Building.ROOF:
			return true
	for entry in stood():
		if entry.col == col:
			return true
	return false

## The lowest row wall is drawn in in column `col`: 0 on a wall that shows down to the ground, more where a
## lower house's roof covers its foot, -1 where no wall shows.
func lowest_wall_row_at(col: int) -> int:
	var lowest := -1
	for entry in painted():
		if entry.picture == Building.WALL and entry.col == col:
			lowest = entry.row if lowest < 0 else mini(lowest, entry.row)
	return lowest

## Whether anything of the ground floor is drawn in column `col`: its wall, the plinth or a shop, or
## something stood in it.
func ground_floor_drawn_in(col: int) -> bool:
	return lowest_wall_row_at(col) == 0 or ground_floor_at(col) != &"" \
			or stood().any(func(entry: Dictionary) -> bool: return entry.col == col)

## The roof rows drawn over column `col`, counted north from the front lip: how many `ROOF` cells
## stand in it.
func roof_rows_at(col: int) -> int:
	var rows := 0
	for entry in painted():
		if entry.picture == Building.ROOF and entry.col == col:
			rows += 1
	return rows

## The rows the roof is drawn taller than the building's own at each column, which is the extension
## the city handed it (`Building.extend_roof_over()`), read off the roof pictures (0 where the
## front draws no roof, as over a power station's yard).
func roof_extension() -> Array[int]:
	var rows: Array[int] = []
	for col in building.columns():
		rows.append(maxi(0, roof_rows_at(col) - building.roof_tiles()))
	return rows

## The colour the front's first cell of `picture` is painted in (the wall and the roof are tinted
## from the palette entry the front's variant picks), or a transparent colour for a front that
## paints none.
func colour_of(picture: StringName) -> Color:
	for entry in painted():
		if entry.picture == picture:
			return entry.colour
	return Color.TRANSPARENT

## The lips drawn on roof cell (`col`, `row`), as `Building.ROOF_EDGE_BIT_*` flags, or 0 for a cell
## that is no roof or has none. Row 0 is the front lip, directly above the wall.
func roof_edges_at(col: int, row: int) -> int:
	var wall_row := building.wall_tiles() + row
	var roof_here := false
	var edges := 0
	for entry in painted():
		if entry.col != col or entry.row != wall_row:
			continue
		match entry.picture:
			Building.ROOF:
				roof_here = true
			Building.ROOF_EDGE_N:
				edges |= Building.ROOF_EDGE_BIT_N
			Building.ROOF_EDGE_W:
				edges |= Building.ROOF_EDGE_BIT_W
			Building.ROOF_EDGE_E:
				edges |= Building.ROOF_EDGE_BIT_E
			_:
				if entry.picture == Building.ROOF_EDGE_S \
						or Building.ROOF_EDGE_S_BURNT.has(entry.picture):
					edges |= Building.ROOF_EDGE_BIT_S
	return edges if roof_here else 0

## How far the roof over column `col` is drawn past its top cell, over the sidewalk behind the building,
## in px, or 0 where it ends with the cell.
func roof_reach_at(col: int) -> float:
	for entry in _reaches:
		if entry.picture == Building.ROOF and column_of_corner(entry.at.x) == col:
			return entry.height
	return 0.0

## The lips drawn at the end of that reach, as `Building.ROOF_EDGE_BIT_*` flags.
func reach_edges_at(col: int) -> int:
	var edges := 0
	for entry in _reaches:
		if column_of_corner(entry.at.x) == col:
			match entry.picture:
				Building.ROOF_EDGE_N: edges |= Building.ROOF_EDGE_BIT_N
				Building.ROOF_EDGE_W: edges |= Building.ROOF_EDGE_BIT_W
				Building.ROOF_EDGE_E: edges |= Building.ROOF_EDGE_BIT_E
	return edges

## How much of the lip `picture` roof cell (`col`, `row`) is drawn with, in px from the cell's top, or 0
## where it has none.
func lip_height_at(col: int, row: int, picture: StringName) -> float:
	for entry in _shown:
		if entry.picture == picture and column_of_corner(entry.at.x) == col \
				and row_of_corner(entry.at.y) == building.wall_tiles() + row:
			return minf(entry.height, TILE)
	return 0.0

## Where the lip `picture` is drawn along roof row `row`, a whole cell's or a part's alike: the px from the
## front's west edge each begins and ends at, west to east.
func lips_along(row: int, picture: StringName) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for entry in _shown:
		if entry.picture == picture and row_of_corner(entry.at.y) == building.wall_tiles() + row:
			var west: float = entry.at.x - left_edge()
			found.append(Vector2(west, west + (entry.get("width", TILE) as float)))
	found.sort()
	return found

## Whether roof cell (`col`, `row`) is drawn at all.
func roof_cell_drawn(col: int, row: int) -> bool:
	var wall_row := building.wall_tiles() + row
	for entry in painted():
		if entry.picture == Building.ROOF and entry.col == col and entry.row == wall_row:
			return true
	return false
