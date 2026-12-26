class_name RoofShadows
extends RefCounted
## What lies in shadow on every roof of the city, and what falls from one onto the street
## (`docs/CITY.md`, "What stands on a roof casts its shadow there too"). Asked by each `Building` for
## its own roof and by `BuildingShadows` for the ground, each of which draws what it is answered.
##
## **Each thing on a roof casts its own shape** (`RoofSilhouettes`) to the south and west, and a
## building casts on a lower roof beside it the one tile it casts on the street.
##
## **A shadow that passes the roof's edge is moved down the screen by the height it falls**: by the
## wall's drawn height onto the street, by the difference of the two walls onto a lower roof. It
## falls straight down: it goes no further along the light for falling further, as a building's
## shadow is one tile whatever its height. A higher building standing in its way stops it. Where the
## next roof south covers this building's front up to its head, no wall is drawn between the two, so the
## shadow runs on across it where it is; where upper floors show above a lower roof, it falls by them.
##
## **A roof that reaches over the sidewalk behind it** (`Building.reach_over_the_sidewalk()`) is lit and
## shaded to the end of its reach, and a taller building's shadow on a lower roof starts as much
## farther up as the taller roof's own edge does. The ground knows nothing of the reach.
##
## Everything is worked out from where the buildings stand and what stands on their roofs, when it
## is first asked for, and kept: nothing on a roof moves. `forget()` drops it all when a roof is
## furnished anew. Nothing of the game's rules asks this.

const TILE := float(Tuning.TILE_SIZE)
## How far from a lot, in tiles, another's is looked for. The longest shadow, a stack of the power
## station's, reaches under five tiles past its roof's edge and lands as far past its lot's; the rest
## is for a roof drawn north of its own lot, over the front of the building there.
const REACH := 10

## One thing standing on a roof: what it shows, at which scale, and where its foot stands in the
## world.
class Thing extends RefCounted:
	var _picture: StringName
	var _scale: float
	var _links: int
	var _foot: Vector2

	## `links` is a duct section's neighbors (`RoofSilhouettes.shadow_of()`), or -1.
	func _init(picture: StringName, scale: float, links: int, foot: Vector2) -> void:
		_picture = picture
		_scale = scale
		_links = links
		_foot = foot

	## Its shadow on flat ground at its foot's height, in the world.
	func shadow(silhouettes: RoofSilhouettes) -> ShadeArea:
		return silhouettes.shadow_of(_picture, _scale, _links).moved(_foot)

## One building as the light meets it: the lot it stands on, how tall its wall is, and which tiles
## its roof is drawn over.
class Roof extends RefCounted:
	var _lot: Rect2i
	var _wall_rows: int
	## Roof rows drawn north of the lot, one entry per column (`Building.extend_roof_over()`).
	var _extension: Array[int]
	## The first column under the roof and the one after the last: the power station's yard is none.
	var _hall: Vector2i
	## Roofs of one building cut into pieces carry the same number, or -1: no step stands between.
	var _piece_of: int
	## What stands on it, `func() -> Array[Thing]`, asked once.
	var _things: Callable
	## How many px the roof is drawn past the lot's north edge, one entry per column
	## (`Building.reach_over_the_sidewalk()`).
	var _reach: Array[float]
	## Where the lot's tiles lie in px, handed by the `RoofShadows` it is added to (`lie_on()`).
	var _grid: TileGrid

	func _init(lot: Rect2i, wall_rows: int, extension: Array[int], hall: Vector2i, piece_of: int,
			things: Callable, reach: Array[float] = []) -> void:
		_lot = lot
		_wall_rows = wall_rows
		_extension = extension
		_hall = hall
		_piece_of = piece_of
		_things = things
		_reach = reach

	func lot() -> Rect2i:
		return _lot

	func wall_rows() -> int:
		return _wall_rows

	func things() -> Array[Thing]:
		var standing: Array[Thing] = []
		standing.assign(_things.call() as Array)
		return standing

	## Whether this roof and `other` are one roof, as the pieces of a courtyard are.
	func is_one_with(other: Roof) -> bool:
		return _piece_of >= 0 and _piece_of == other._piece_of

	## The tiles the roof is drawn over, columns of one depth taken together.
	func tiles() -> Array[Rect2i]:
		var runs: Array[Rect2i] = []
		var hall := _hall_on_the_lot()
		for col in range(hall.x, hall.y):
			var cell := _cell_over(col)
			var above := _extension[cell] if cell < _extension.size() else 0
			var run := Rect2i(_lot.position + Vector2i(col, -above),
					Vector2i(1, _lot.size.y - _wall_rows + above))
			if not runs.is_empty() and runs[-1].position.y == run.position.y:
				runs[-1].size.x += 1
			else:
				runs.append(run)
		return runs

	## How many px the roof is drawn past `tile`'s north edge: none but on the lot's first row of tiles,
	## where a sidewalk lies behind.
	func reach_past(tile: Vector2i) -> float:
		if not _lot.has_point(tile) or tile.y != _lot.position.y:
			return 0.0
		var cell := _cell_over(tile.x - _lot.position.x)
		return _reach[cell] if cell >= _hall.x and cell < _hall.y and cell < _reach.size() else 0.0

	## The ground the roof is drawn over, in px: its tiles, and what it reaches over past them.
	func surface() -> Array[Rect2]:
		var all: Array[Rect2] = []
		for run in tiles():
			all.append(_grid.rect_of(run))
		for x in range(_lot.position.x, _lot.end.x):
			var tile := Vector2i(x, _lot.position.y)
			var reach := reach_past(tile)
			if reach > 0.0:
				var top := _grid.start_of(tile)
				all.append(Rect2(top.x, top.y - reach, _grid.size_of(tile).x, reach))
		return all

	## The tiles that stand higher than a roof `rows` high, when this building does: its mass from its
	## roof's far edge down to where its wall comes through that roof.
	func tiles_above(rows: int) -> Array[Rect2i]:
		var higher: Array[Rect2i] = []
		for run in tiles():
			higher.append(Rect2i(run.position, run.size + Vector2i(0, _wall_rows - rows)))
		return higher

	## The foot of this building's front, the `rows` of wall south of `tiles_above(rows)`.
	func foot_of_the_front(rows: int) -> Rect2i:
		var hall := _hall_on_the_lot()
		return Rect2i(_lot.position.x + hall.x, _lot.end.y - rows, hall.y - hall.x, rows)

	## Takes the grid the lot lies on: a building counts its columns in cells of 32 px, and a lot laid
	## over a street has fewer tiles than that, wider ones (`StreetLattice.grid()`).
	func lie_on(grid: TileGrid) -> void:
		_grid = grid

	## The building's cell over the middle of the lot's column `col`.
	func _cell_over(col: int) -> int:
		var middle := _grid.middle_of(_lot.position + Vector2i(col, 0)).x
		return floori((middle - _grid.start_of(_lot.position).x) / TILE)

	## The hall's columns as tiles of the lot, those whose middle a cell of the hall is over.
	func _hall_on_the_lot() -> Vector2i:
		var tiles := Vector2i(_lot.size.x, _lot.size.x)
		for col in range(_lot.size.x - 1, -1, -1):
			var cell := _cell_over(col)
			if cell >= _hall.y:
				tiles.y = col
			if cell >= _hall.x:
				tiles.x = col
		return tiles

	## Whether this roof starts at the foot of `other`'s front, in some column, with the front in view
	## above it: a roof not drawn up over the front it stands against (`Building.extend_roof_over()`).
	func stands_at_the_foot_of(other: Roof) -> bool:
		var foot := other.foot_of_the_front(1)
		for run in tiles():
			if run.position.y == foot.end.y and run.position.x < foot.end.x \
					and foot.position.x < run.end.x:
				return true
		return false

## Where one roof's things throw their shadows.
class Fall extends RefCounted:
	## On its own roof.
	var own := ShadeArea.new()
	## On other roofs, by their lot.
	var onto: Dictionary = {}
	## On the street.
	var street := ShadeArea.new()

var _silhouettes: RoofSilhouettes
## Where each tile lies in px: the map's grid (`WorldMap.grid()`).
var _grid: TileGrid
## Every roof of the city, by its lot.
var _roofs: Dictionary = {}
var _falls: Dictionary = {}

## `grid` is the map's (`WorldMap.grid()`), where every lot and tile lies in px.
func _init(silhouettes: RoofSilhouettes, grid: TileGrid) -> void:
	_silhouettes = silhouettes
	_grid = grid

## Adds a roof of the city, before anything is asked.
func add(roof: Roof) -> void:
	roof.lie_on(_grid)
	_roofs[roof.lot()] = roof

## Drops what was worked out, since a roof was furnished anew.
func forget() -> void:
	_falls.clear()

## The shade on the roof of the building on `lot`: what its own things cast, what falls on it from
## the roofs round it, and the one tile a taller building beside it casts.
func on_roof(lot: Rect2i) -> ShadeArea:
	var area := ShadeArea.new()
	var roof: Roof = _roofs.get(lot)
	if roof == null:
		return area
	_lay_the_step_down(area, roof)
	area.lay_area(_fall_of(roof).own)
	for other in _roofs_near(lot):
		var onto: Dictionary = _fall_of(other).onto
		if onto.has(lot):
			area.lay_area(onto[lot] as ShadeArea)
	return area

## What falls from the roofs onto the street inside `tiles`, the part under a building included,
## which the building is drawn over.
func on_street(tiles: Rect2i) -> ShadeArea:
	var area := ShadeArea.new()
	var here: Array[Rect2] = [_in_px(tiles)]
	for roof in _roofs_near(tiles):
		area.lay_area(_fall_of(roof).street.within(here))
	return area

func _roofs_near(tiles: Rect2i) -> Array[Roof]:
	var near: Array[Roof] = []
	var reach := tiles.grow(REACH)
	for lot: Rect2i in _roofs:
		if lot != tiles and lot.intersects(reach):
			near.append(_roofs[lot])
	return near

func _in_px(tiles: Rect2i) -> Rect2:
	return _grid.rect_of(tiles)

func _all_in_px(tiles: Array[Rect2i]) -> Array[Rect2]:
	var all: Array[Rect2] = []
	for rect in tiles:
		all.append(_in_px(rect))
	return all

# ------------------------------------------------------------ a taller building ---

## **The one tile a taller building casts on this roof**, by the rule of `BuildingShadows`: a tile is
## in full shade when a taller building stands north-east of it, and in half, cut on the diagonal,
## when one stands to its north and none to its north-east. The taller building reaches down to where
## its wall comes through this roof, and where this roof starts at the foot of its front, down to that
## foot, which is the wall seen above the roof. Where the taller roof reaches over a sidewalk, the
## shadow starts that much farther up. No taller building casts on a roof's own reach: only one across the
## sidewalk could, and this roof is drawn on over that one's front, past the end of the reach.
func _lay_the_step_down(area: ShadeArea, roof: Roof) -> void:
	var higher: Array[Rect2i] = []
	var taller: Array[Roof] = []
	for other in _roofs_near(roof.lot()):
		if other.wall_rows() > roof.wall_rows() and not other.is_one_with(roof):
			taller.append(other)
			higher.append_array(other.tiles_above(roof.wall_rows()))
			if roof.stands_at_the_foot_of(other):
				higher.append(other.foot_of_the_front(roof.wall_rows()))
	if higher.is_empty():
		return
	var own := roof.tiles()
	var stands_higher := func(tile: Vector2i) -> bool:
		var has_tile := func(rect: Rect2i) -> bool: return rect.has_point(tile)
		return higher.any(has_tile) and not own.any(has_tile)
	for run in own:
		for y in range(run.position.y, run.end.y):
			for x in range(run.position.x, run.end.x):
				var tile := Vector2i(x, y)
				if stands_higher.call(tile + Vector2i(1, -1)):
					area.lay(ShadeArea.full_tile(tile, _grid))
				elif stands_higher.call(tile + Vector2i.UP):
					area.lay(ShadeArea.corner_of_tile(tile, _grid))
				else:
					_lay_the_shade_of_a_reach(area, tile, taller)

## The south end of `tile`, of a lower roof, as deep as the roof of one of the `taller` buildings right
## east of it reaches over the sidewalk: the shadow of that much of its edge.
func _lay_the_shade_of_a_reach(area: ShadeArea, tile: Vector2i, taller: Array[Roof]) -> void:
	var deep := 0.0
	for other in taller:
		deep = maxf(deep, other.reach_past(tile + Vector2i.RIGHT))
	if deep > 0.0:
		var here := _grid.rect_of(Rect2i(tile, Vector2i.ONE))
		area.lay(ShadeArea.corners(Rect2(here.position.x, here.end.y - deep, here.size.x, deep)))

# ------------------------------------------------------- what stands on a roof ---

func _fall_of(roof: Roof) -> Fall:
	if not _falls.has(roof.lot()):
		_falls[roof.lot()] = _work_out(roof)
	var fall: Fall = _falls[roof.lot()]
	return fall

func _work_out(roof: Roof) -> Fall:
	var fall := Fall.new()
	var surface := roof.surface()
	var lower: Array[Roof] = []
	var higher: Array[Rect2] = []
	for other in _roofs_near(roof.lot()):
		if other.wall_rows() > roof.wall_rows() and not other.is_one_with(roof):
			higher.append_array(_all_in_px(other.tiles_above(roof.wall_rows())))
		else:
			lower.append(other)
	var past := ShadeArea.new()
	for thing in roof.things():
		var shadow := thing.shadow(_silhouettes)
		fall.own.lay_area(shadow.within(surface))
		past.lay_area(_unstopped(shadow.without(_polygons(surface)), higher))
	if past.is_empty():
		return fall
	past = _over_the_front(past, roof, lower, fall)
	var height := roof.wall_rows() * TILE
	for other in lower:
		var down := Vector2.ZERO if other.is_one_with(roof) \
				else Vector2(0.0, height - other.wall_rows() * TILE)
		var there := other.surface()
		_lay_onto(fall, other, past.moved(down).within(there))
		past = past.without(_polygons(there, -down))
	fall.street = past.moved(Vector2(0.0, height))
	return fall

## `past`, the part of one thing's shadow beyond its own roof, less what the `higher` masses stop: where
## the shadow meets one, that spot and everything past it along the light. A mass the shadow does not
## meet is not in its way, however near it stands: to the east or the north of the thing it stands
## behind it.
static func _unstopped(past: ShadeArea, higher: Array[Rect2]) -> ShadeArea:
	if past.is_empty() or higher.is_empty():
		return past
	var stopped: Array[PackedVector2Array] = []
	for mass in higher:
		var one: Array[Rect2] = [mass]
		var met := past.within(one).triangles()
		for i in range(0, met.size(), 3):
			stopped.append(_along_the_light(met.slice(i, i + 3)))
	return past if stopped.is_empty() else past.without(stopped)

## Lays the part of `past` that runs over `roof`'s front where one of the `lower` roofs, the next one
## south, covers it up to its head (no wall is drawn there, so nothing shows a height to fall), and answers
## the rest.
func _over_the_front(past: ShadeArea, roof: Roof, lower: Array[Roof], fall: Fall) -> ShadeArea:
	var front := Rect2i(roof.lot().position.x, roof.lot().end.y - roof.wall_rows(),
			roof.lot().size.x, roof.wall_rows())
	for other in lower:
		for run in other.tiles():
			var covered := run.intersection(front)
			if not covered.has_area() or run.position.y > front.position.y:
				continue
			var strip: Array[Rect2] = [_in_px(Rect2i(covered.position.x, run.position.y,
					covered.size.x, run.size.y))]
			_lay_onto(fall, other, past.within(strip))
			past = past.without(_polygons(strip))
	return past

func _lay_onto(fall: Fall, other: Roof, shade: ShadeArea) -> void:
	if shade.is_empty():
		return
	if not fall.onto.has(other.lot()):
		fall.onto[other.lot()] = ShadeArea.new()
	(fall.onto[other.lot()] as ShadeArea).lay_area(shade)

static func _polygons(rects: Array[Rect2], by := Vector2.ZERO) -> Array[PackedVector2Array]:
	var all: Array[PackedVector2Array] = []
	for rect in rects:
		all.append(ShadeArea.corners(Rect2(rect.position + by, rect.size)))
	return all

## `patch`, three corners, and everything past it along the light.
static func _along_the_light(patch: PackedVector2Array) -> PackedVector2Array:
	var points := patch.duplicate()
	for at in patch:
		points.append(at + Vector2(-1.0, 1.0) * REACH * TILE)
	var hull := Geometry2D.convex_hull(points)
	hull.remove_at(hull.size() - 1)
	return hull
