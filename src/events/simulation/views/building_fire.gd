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
## pictures, so nothing burns in step. **Which loop each part of a front burns with, and where it lies on
## the part, is `KitFire`'s**; which windows burn with which flame, the hole in the roof and the smoke are
## this class's, by the rules of the fire the player said yes to (`docs/GRAPHICS.md`, "The fire in the new
## fronts"). The smoke's strip is `art/illustrated/burning-building/`.
##
## Places are measured from the front's foot, as the facade's are, and every one is the facade's: the ground
## point of each window, door and shop, and where the wall begins and ends. What is drawn over them is as
## large as its own pictures, so nothing here counts a bay, a floor or a tile.

## How many pictures of a loop a fire shows in a second.
const PICTURES_A_SECOND := 10.0

## The smoke's strip, and the point of it that lies on the head of the wall.
const _SMOKE := "illustrated/burning-building/smoke_%d"
const _SMOKE_POINT := Vector2(0.0, 120.0)

# What burns on the roof: how far west of the middle of the front the hole is, how far its picture's
# foot reaches to each side of it, and what room it needs.
const _HOLE_ASIDE := -6.0
const _HOLE_WEST := 33.0
const _HOLE_EAST := 31.0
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
const _ROOF_EAST := 35.0
const _LEANS_OVER := 14.0
const _SMOKE_SINKS := 4.0
## How far the smoke leans for each pixel it rises, and how far each end of it fades.
const _LEAN := 0.22
const _FADE := 14.0

## The fewest windows a front has before any of them burns only inside.
const _QUIET_FROM := 6

## One loop standing at one place, whose picture fills `rect`.
class Piece extends RefCounted:
	var _loop: KitFire.Loop
	var _rect: Rect2
	var _starts_at: int

	## `loop` with its point at `at`.
	func _init(loop: KitFire.Loop, at: Vector2, starts_at: int) -> void:
		_loop = loop
		_rect = Rect2(at - loop.ground_point(), EventPictures.native_size(String(loop.picture(0))))
		_starts_at = starts_at

	## Where its picture is laid.
	func rect() -> Rect2:
		return _rect

	## The picture it shows `step` pictures into the fire.
	func picture_at(step: int) -> String:
		return String(_loop.picture(step + _starts_at))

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
		return BuildingFire._smoke_picture(floori(step / 2.0) + _starts_at)

var _smoke: Array[Smoke] = []
var _pieces: Array[Piece] = []
var _standing_out: Array[HouseFront.Laid] = []

func _init(facade: BuildingFacade) -> void:
	var hole := _hole_in(facade)
	_lay_the_smoke(facade, hole)
	if hole != Vector2.INF:
		_pieces.append(Piece.new(KitFire.roof(), hole, 0))
	_light_the_ground_floor(facade)
	_light_the_windows(facade, hole)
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
## which hangs before the windows that burn. A portico is not: the loop in it is only what is open between
## its columns.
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

## The name picture `frame` of the smoke's strip is baked under, counted round the loop.
static func _smoke_picture(frame: int) -> String:
	return _SMOKE % posmod(frame, KitFire.FRAMES)

# ------------------------------------------------------------------- the windows ---

## A fire in every window but those a fire leaves out (`BuildingFacade.leaves_out_of_a_fire()`). Under the roof
## no tall flame runs into the fire in the `hole`.
func _light_the_windows(facade: BuildingFacade, hole: Vector2) -> void:
	var windows := facade.windows()
	var cells: Array[Vector2i] = windows.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y > b.y if a.y != b.y else a.x > b.x)
	for cell in cells:
		if facade.leaves_out_of_a_fire(cell):
			continue
		var flame := _flame_in(cell, not windows.has(cell + Vector2i.RIGHT), cells.size() >= _QUIET_FROM)
		if hole != Vector2.INF and cell.y == cells[0].y:
			flame = KitFire.beside_the_hole(flame, hole.x - windows[cell].x)
		var which := KitFire.Opening.BARRED if cell.y == 0 \
				else KitFire.Opening.TALL if facade.has_a_tall_window(cell) else KitFire.Opening.PLAIN
		_pieces.append(Piece.new(KitFire.window(which, flame), windows[cell], 3 * cell.x + 2 * cell.y))

## Which of the four window fires burns in the window `cell`, its bay and its floor: two big flames,
## a small one, and a window that only burns inside. What looks like chance and is always the same.
## **No big flame in the `last` window of a floor**, where the wall ends or another building's roof covers
## it, since the wind would carry it past the wall. A window that only burns inside never has another
## beside it or over it, and a front with few windows has none (`may_be_quiet`).
static func _flame_in(cell: Vector2i, last: bool, may_be_quiet: bool) -> KitFire.Flame:
	if may_be_quiet and (2 * cell.x + 2 * cell.y + 3 * cell.x * cell.y) % 6 == 2:
		return KitFire.Flame.INSIDE
	if last:
		return KitFire.Flame.SMALL
	var mixed := (cell.x * 7 + cell.y * 5 + cell.x * cell.x * 3 + cell.x * cell.y * 2) % 11
	var flames: Array[KitFire.Flame] = [KitFire.Flame.TALL, KitFire.Flame.SMALL, KitFire.Flame.TALL_TOO,
			KitFire.Flame.SMALL]
	return flames[(cell.x + 2 * cell.y + (1 if mixed > 7 else 0)) % 4]

# -------------------------------------------------------------- the ground floor ---

func _light_the_ground_floor(facade: BuildingFacade) -> void:
	if facade.entrance() != Vector2.INF:
		_light(KitFire.door(), facade.entrance())
	for shop in facade.shops():
		_light(KitFire.shop(), shop)
	if facade.portico() != Vector2.INF:
		_light(KitFire.porch(), facade.portico())

## One way in burning with `loop`, out of step with those lit before it.
func _light(loop: KitFire.Loop, at: Vector2) -> void:
	_pieces.append(Piece.new(loop, at, 3 * _pieces.size()))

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
	var middle := (widest.x + widest.y) * 0.5 + _HOLE_ASIDE
	for away in ceili((east - west) / _HOLE_STEP) + 1:
		for side: float in [-1.0, 1.0]:
			var x := middle + side * away * _HOLE_STEP
			if x >= west and x <= east \
					and facade.roof_is_free(_HOLE_ROW, x - _HOLE_WEST, x + _HOLE_EAST):
				return Vector2(x, facade.head() - KitFire.HOLE_OVER_THE_HEAD)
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
	var size := EventPictures.native_size(_smoke_picture(0))
	var top := foot - _SMOKE_POINT.y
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
