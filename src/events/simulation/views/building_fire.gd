class_name BuildingFire
extends RefCounted
## **Where every picture of a burning building stands**, worked out once from what shows on its front
## (`BuildingFacade`): a fire in each window, the entrance or the shops burning on the ground floor,
## one burning hole in the roof, and smoke along the head of the wall. `FireLook` paints it, and asks
## it which picture of its loop each piece shows.
##
## **Every piece is one loop of eight pictures** at ten a second, whose last goes on into its first:
## the light on the wall, the burnt frame, the fire in the room and the flame are one picture, put
## together beforehand, so a window is drawn once. Pieces beside each other start at different
## pictures, so nothing burns in step. The pictures are `art/illustrated/burning-building/`, made from
## a simulated fire by `docs/evidence/burning-building-fire-2026-12-14/`, whose `whole.py` is where
## these rules come from; the front in its `clip-2.webp` is the fire the player said yes to, and this
## stands the same one on the same front.
##
## Places are measured from the front's foot, as the facade's are, and every one is the facade's: where a
## window, a door or a shop is drawn, and where the wall begins and ends. What is drawn over them is as
## large as its own pictures, so nothing here counts a bay, a floor or a tile.

## How many pictures a loop has, and how many it shows in a second.
const FRAMES := 8
const PICTURES_A_SECOND := 10.0

const _FOLDER := "illustrated/burning-building/"

## Every loop, with the point of its pictures that is put in place: for a window the top-left corner
## of the window's own picture, for the smoke the head of the wall, for the roof the hole, and for what
## burns on the ground floor the top-left corner of the door or the shop.
const LOOPS: Dictionary[StringName, Vector2] = {
	&"window_a": Vector2(-1, 34), &"window_b": Vector2(-1, 34), &"window_c": Vector2(-1, 14),
	&"window_alight": Vector2(-1, 7),
	&"window_tall_a": Vector2(-1, 30), &"window_tall_b": Vector2(-1, 30),
	&"window_tall_c": Vector2(-1, 10), &"window_tall_alight": Vector2(-1, 4),
	&"smoke": Vector2(0, 120), &"roof": Vector2(23, 91),
	&"door": Vector2(0, 42), &"shop": Vector2(0, 42),
}

## How high the picture of a door or a shop is, from the ground line it stands on.
const _GROUND_FLOOR_HEIGHT := 36.0

# What burns on the roof: how far west of the middle of the front and how far over the wall's head the
# hole is, how far its picture's foot reaches to each side of it, and what room it needs.
const _HOLE := Vector2(-6.0, -34.0)
const _HOLE_WEST := 24.0
const _HOLE_EAST := 22.0
const _HOLE_STEP := 8.0
const _HOLE_LEAST_WIDTH := 96.0
const _HOLE_LEAST_ROWS := 2
const _HOLE_ROW := 1

# The smoke: the strip is two columns wide and goes on into itself; a stretch of it is never cut
# narrower than `_NARROWEST` beside the fire on the roof, for which `_ROOF_WEST` and `_ROOF_EAST` are
# left free; its foot stands `_SMOKE_SINKS` under the wall's head; and it leans east as it rises, for
# which `_LEANS_OVER` is left free at the wall's east end.
const _STRIP := 160.0
const _COLUMN := 80.0
const _NARROWEST := 48.0
const _ROOF_WEST := 34.0
const _ROOF_EAST := 26.0
const _LEANS_OVER := 14.0
const _SMOKE_SINKS := 4.0
## How far the smoke leans for each pixel it rises, and how far each end of it fades.
const _LEAN := 0.22
const _FADE := 14.0

## The fewest windows a front has before any of them burns only inside.
const _QUIET_FROM := 6

## One loop standing at one place, whose picture fills `rect`.
class Piece extends RefCounted:
	var _loop: StringName
	var _rect: Rect2
	var _starts_at: int

	func _init(loop: StringName, at: Vector2, starts_at: int) -> void:
		_loop = loop
		_rect = Rect2(at - LOOPS[loop], EventPictures.native_size(BuildingFire._picture_of(loop, 0)))
		_starts_at = starts_at

	## Which loop it is, one of `LOOPS`.
	func loop() -> StringName:
		return _loop

	## Where its picture is laid.
	func rect() -> Rect2:
		return _rect

	## The picture it shows `step` pictures into the fire.
	func picture_at(step: int) -> String:
		return BuildingFire._picture_of(_loop, step + _starts_at)

## One part of a stretch of smoke that is drawn at once: the part of the strip laid into `rect()`
## that is inside `outline()`, at `shares()` of its own strength at each corner, so that the ends of
## a stretch fade along the smoke's lean. The smoke rolls at half the pace of the flames.
class Smoke extends RefCounted:
	var _rect: Rect2
	var _outline: PackedVector2Array
	var _shares: PackedFloat32Array
	var _starts_at: int

	func _init(rect: Rect2, outline: PackedVector2Array, shares: PackedFloat32Array,
			starts_at: int) -> void:
		_rect = rect
		_outline = outline
		_shares = shares
		_starts_at = starts_at

	## Where the whole picture would be laid.
	func rect() -> Rect2:
		return _rect

	## The part of it that is drawn.
	func outline() -> PackedVector2Array:
		return _outline

	## How much of the smoke is left at each corner of `outline()`, 0 to 1.
	func shares() -> PackedFloat32Array:
		return _shares

	## The picture it shows `step` pictures into the fire.
	func picture_at(step: int) -> String:
		return BuildingFire._picture_of(&"smoke", floori(step / 2.0) + _starts_at)

var _smoke: Array[Smoke] = []
var _pieces: Array[Piece] = []
## How wide a window's loop and a door's are; a shop's is twice that.
const _WINDOW := 32.0

var _standing_out: Array[HouseFront.Laid] = []

func _init(facade: BuildingFacade) -> void:
	var hole := _hole_in(facade)
	_lay_the_smoke(facade, hole)
	if hole != Vector2.INF:
		_pieces.append(Piece.new(&"roof", hole, 0))
	_light_the_ground_floor(facade)
	_light_the_windows(facade)
	_standing_out = facade.standing_out()

# --------------------------------------------------------------------- asked for ---

## Every stretch of smoke, drawn before anything else of the fire.
func smoke() -> Array[Smoke]:
	return _smoke

## Everything else, in the order it is drawn: the roof's fire, the ground floor's, and the windows,
## the upper floors first and each floor from its east end, so that a flame, which leans up and
## east, lies over its neighbors.
func pieces() -> Array[Piece]:
	return _pieces

## What of the building stands in front of the fire and is drawn again over it: a fire escape,
## which hangs before the windows that burn, and a portico.
func standing_out() -> Array[HouseFront.Laid]:
	return _standing_out

## Everything the fire draws, whichever pictures it shows.
func box() -> Rect2:
	var found := Rect2()
	for piece in _pieces:
		found = piece.rect() if not found.has_area() else found.merge(piece.rect())
	for part in _smoke:
		for corner in part.outline():
			found = Rect2(corner, Vector2.ONE) if not found.has_area() else found.expand(corner)
	return found

## How many pictures into its loops a fire is that has burned for `age` seconds.
static func step_at(age: float) -> int:
	return floori(age * PICTURES_A_SECOND)

## The name picture `frame` of a loop is baked under, counted round the loop.
static func _picture_of(loop: StringName, frame: int) -> String:
	return "%s%s_%d" % [_FOLDER, loop, posmod(frame, FRAMES)]

# ------------------------------------------------------------------- the windows ---

func _light_the_windows(facade: BuildingFacade) -> void:
	var windows := facade.windows()
	var cells: Array[Vector2i] = windows.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y > b.y if a.y != b.y else a.x > b.x)
	for cell in cells:
		var style := "window_tall" if facade.has_a_tall_window(cell) else "window"
		var kind := _kind_of(cell, not windows.has(cell + Vector2i.RIGHT), cells.size() >= _QUIET_FROM)
		_pieces.append(Piece.new(StringName("%s_%s" % [style, kind]), _in_the_middle_of(windows[cell], Vector2(_WINDOW, _WINDOW)),
				3 * cell.x + 2 * cell.y))

## Which of the four window fires burns in the window `cell`, its bay and its floor: two big flames,
## a small one, and a window that only burns inside. What looks like chance and is always the same.
## **No big flame in the `last` window of a floor**, where the wall ends or another building's roof covers
## it, since the wind would carry it past the wall. A window that only burns inside never has another
## beside it or over it, and a front with few windows has none (`may_be_quiet`).
static func _kind_of(cell: Vector2i, last: bool, may_be_quiet: bool) -> String:
	if may_be_quiet and (2 * cell.x + 2 * cell.y + 3 * cell.x * cell.y) % 6 == 2:
		return "alight"
	if last:
		return "c"
	var mixed := (cell.x * 7 + cell.y * 5 + cell.x * cell.x * 3 + cell.x * cell.y * 2) % 11
	var kinds: Array[String] = ["a", "c", "b", "c"]
	return kinds[(cell.x + 2 * cell.y + (1 if mixed > 7 else 0)) % 4]

# -------------------------------------------------------------- the ground floor ---

func _light_the_ground_floor(facade: BuildingFacade) -> void:
	var lit := 0
	for shop in facade.shops():
		_pieces.append(Piece.new(&"shop", _on_the_floor_of(shop, 2.0 * _WINDOW), 3 * lit))
		lit += 1
	if facade.entrance().has_area():
		_pieces.append(Piece.new(&"door", _on_the_floor_of(facade.entrance(), _WINDOW), 3 * lit))

## Where a loop `width` px wide burns in a door or a shop that is open at `opening`: in its middle, on the
## ground.
static func _on_the_floor_of(opening: Rect2, width: float) -> Vector2:
	return Vector2(opening.get_center().x - width * 0.5, -_GROUND_FLOOR_HEIGHT)

## Where a loop of `size` px burns in a window that is open at `opening`: its flames over the sill.
static func _in_the_middle_of(opening: Rect2, size: Vector2) -> Vector2:
	return Vector2(opening.get_center().x - size.x * 0.5, opening.end.y - size.y)

# ---------------------------------------------------------------------- the roof ---

## Where the roof burns: as near as can be to a spot just west of the middle of the widest stretch
## of the front, on the first row of the roof behind its parapet, where no equipment stands. `INF` on a front
## too narrow, whose smoke would lie on the neighbor's roof, or a roof too shallow, or full there.
static func _hole_in(facade: BuildingFacade) -> Vector2:
	var widest := Vector2.ZERO
	for stretch in facade.open_wall():
		if stretch.y - stretch.x > widest.y - widest.x:
			widest = stretch
	if widest.y - widest.x < _HOLE_LEAST_WIDTH or facade.roof_rows() < _HOLE_LEAST_ROWS:
		return Vector2.INF
	var west := widest.x + _HOLE_WEST
	var east := widest.y - _HOLE_EAST
	var middle := (widest.x + widest.y) * 0.5 + _HOLE.x
	for away in ceili((east - west) / _HOLE_STEP) + 1:
		for side: float in [-1.0, 1.0]:
			var x := middle + side * away * _HOLE_STEP
			if x >= west and x <= east \
					and facade.roof_is_free(_HOLE_ROW, x - _HOLE_WEST, x + _HOLE_EAST):
				return Vector2(x, facade.head() + _HOLE.y)
	return Vector2.INF

# --------------------------------------------------------------------- the smoke ---

## Lays the smoke over every stretch of the front. Beside what burns on the roof, which has its own
## smoke, stand as many columns of it as come nearest to the room there is, the outer ones cut where
## they do not fit. Two columns to a part, each part at another picture of the loop, so that no two
## columns roll in step; where two parts meet, each runs on until the other is there in full.
func _lay_the_smoke(facade: BuildingFacade, hole: Vector2) -> void:
	var foot := facade.head() + _SMOKE_SINKS
	var laid := 0
	for stretch in facade.open_wall():
		var first := stretch.x
		var last := stretch.y - _LEANS_OVER
		for side in _sides_of(first, last, hole.x):
			var columns := maxi(1, roundi((side.y - side.x) / _COLUMN))
			var long := minf(side.y - side.x, columns * _COLUMN)
			var west := (side.x + side.y - long) * 0.5
			var cut := (columns * _COLUMN - long) * 0.5
			for k in range(0, columns, 2):
				var goes_on := k + 2 < columns
				var start := west + (k * _COLUMN - cut if k > 0 else 0.0)
				var end := west + (minf(long, (k + 2) * _COLUMN - cut) if goes_on else long)
				var turn := _COLUMN * (laid % 2) + (0.0 if k > 0 else cut)
				var before := _FADE if k > 0 else 0.0
				var after := _FADE if goes_on else 0.0
				_lay_a_part(roundf(start - before), roundf(end + after), roundf(turn - before), foot,
						3 * laid)
				laid += 1

## The stretches between `first` and `last` with room for smoke, each as its two ends: all of it, or
## what is left beside a hole in the roof at `hole_x`. Where neither side has room for a narrow
## column, one stands at the wall's end that is farther from the hole and runs on behind its smoke,
## so that no wall burns without smoke over it.
static func _sides_of(first: float, last: float, hole_x: float) -> Array[Vector2]:
	if hole_x < first or hole_x > last:
		return [Vector2(first, last)]
	var sides: Array[Vector2] = []
	for side: Vector2 in [Vector2(first, hole_x - _ROOF_WEST), Vector2(hole_x + _ROOF_EAST, last)]:
		if side.y - side.x >= _NARROWEST:
			sides.append(side)
	if sides.is_empty():
		var wide := minf(_COLUMN, last - first)
		sides.append(Vector2(first, first + wide) if 2.0 * hole_x >= first + last
				else Vector2(last - wide, last))
	return sides

## One part of the smoke from `west` to `east` at its foot, at height `foot`, beginning `turn` pixels
## into the strip: cut where the strip begins again, and where an end begins to fade. The cuts of an
## end lean with the smoke; the part's own west edge is upright.
func _lay_a_part(west: float, east: float, turn: float, foot: float, starts_at: int) -> void:
	var size := EventPictures.native_size(_picture_of(&"smoke", 0))
	var top := foot - LOOPS[&"smoke"].y
	var bottom := top + size.y
	var fade := minf(_FADE, (east - west) * 0.5)
	var bands: Array[Vector2] = [Vector2(west, west + fade), Vector2(west + fade, east - fade),
			Vector2(east - fade, east)]
	for band in bands:
		if band.y - band.x <= 0.0:
			continue
		var leaning := PackedVector2Array([
				Vector2(band.x + _LEAN * (foot - top), top), Vector2(band.y + _LEAN * (foot - top), top),
				Vector2(band.y + _LEAN * (foot - bottom), bottom),
				Vector2(band.x + _LEAN * (foot - bottom), bottom)])
		# The strip that holds the part's west edge, also where `turn` is before the strip's own beginning.
		var strip := west - fposmod(turn, _STRIP)
		while strip < leaning[1].x:
			var from := maxf(strip, west)
			var shown := PackedVector2Array([Vector2(from, top), Vector2(strip + _STRIP, top),
					Vector2(strip + _STRIP, bottom), Vector2(from, bottom)])
			if from < strip + _STRIP:
				for outline in Geometry2D.intersect_polygons(leaning, shown):
					_smoke.append(Smoke.new(Rect2(strip, top, size.x, size.y), outline,
							_shares_at(outline, west, east, foot), starts_at))
			strip += _STRIP

## How much of the smoke is left at each corner of `outline`, in a part from `west` to `east`.
static func _shares_at(outline: PackedVector2Array, west: float, east: float,
		foot: float) -> PackedFloat32Array:
	var shares := PackedFloat32Array()
	for corner in outline:
		var along := corner.x - _LEAN * (foot - corner.y)
		shares.append(clampf(minf(along - west, east - along) / _FADE, 0.0, 1.0))
	return shares
