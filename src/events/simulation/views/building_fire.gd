class_name BuildingFire
extends RefCounted
## **Where every picture of a burning building stands**, worked out once from what shows on its front
## (`BuildingFacade`): a fire in each window, the entrance or the shops burning on the ground floor,
## one burning hole in the roof, and smoke from the head of everything that burns on the top floor. `FireLook`
## paints it, and asks it which picture of its loop each piece shows.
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

## The smoke's strip, and the height on it that lies on the head of the opening the smoke comes from.
const _SMOKE := "illustrated/burning-building/smoke_%d"
const _SMOKE_FOOT := 120.0

# What burns on the roof: how far west of the middle of the front the hole is, how far its picture's
# foot reaches to each side of it, and what room it needs.
const _HOLE_ASIDE := -6.0
const _HOLE_WEST := 33.0
const _HOLE_EAST := 31.0
const _HOLE_STEP := 8.0
const _HOLE_LEAST_WIDTH := 96.0
const _HOLE_LEAST_ROWS := 2
const _HOLE_ROW := 1

# The smoke: the strip is `_STRIP` wide and goes on into itself, two columns of smoke with the middle of each foot
# at `_COLUMNS`. **A column stands with its foot on the head of what burns** and is no wider there than the opening
# with its stone (`_FOOT_HALF` to each side of its middle); `_OPENS_OVER` px higher, over the wall's ledge, it is as wide
# as a bay and the fade it shares with the next one (`_HALF`). It leans east as it rises, for which `_LEANS_OVER` is
# left free at the wall's east end.
const _STRIP := 160.0
const _COLUMNS: Array[float] = [38.0, 121.0]
const _FOOT_HALF := 26.0
const _HALF := 39.0
const _OPENS_OVER := 18.0
const _LEANS_OVER := 14.0
## How far the smoke leans for each pixel it rises, and how far each side of it fades.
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

## One part of a column of smoke that is drawn at once: the part of the strip laid into `rect()`
## that is inside `outline()`, at `shares()` of its own strength at each corner, so that the sides of
## a column fade along the smoke's lean. The smoke rolls at half the pace of the flames.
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

## A line up a column of smoke, along which the same share of the smoke is left: out from its place at the foot to its
## place over the ledge, and leaning all the way.
class UpALine extends RefCounted:
	var _head: Vector2
	var _bottom: float
	var _foot_x: float
	var _wide_x: float
	var _share: float

	## A line of the column over `head` whose picture ends at `bottom`: `aside` px from the head's middle at the foot, at
	## `wide_x` before its lean from `_OPENS_OVER` on, with `share` of the smoke left on it.
	func _init(head: Vector2, bottom: float, aside: float, wide_x: float, share_left: float) -> void:
		_head = head
		_bottom = bottom
		_foot_x = head.x + aside
		_wide_x = wide_x
		_share = share_left

	func x_at(y: float) -> float:
		var up := clampf((_bottom - y) / (_bottom - _head.y + _OPENS_OVER), 0.0, 1.0)
		return lerpf(_foot_x, _wide_x, up) + _LEAN * (_head.y - y)

	func share() -> float:
		return _share

var _smoke: Array[Smoke] = []
var _pieces: Array[Piece] = []
var _standing_out: Array[HouseFront.Laid] = []
## How far along the front its burning openings reach, without the flames, which lean out to the east of them.
var _burns_from := INF
var _burns_to := -INF

func _init(facade: BuildingFacade) -> void:
	var hole := _hole_in(facade)
	_lay_the_smoke(facade)
	if hole != Vector2.INF:
		_pieces.append(Piece.new(KitFire.roof(), hole, 0))
	_light_the_ground_floor(facade)
	_light_the_windows(facade, hole)
	_standing_out = facade.standing_out()

# --------------------------------------------------------------------- asked for ---

## Every column of smoke, drawn before anything else of the fire and so before the front, its ledge and whatever
## stands on it, and behind the flames. The fire on the roof has its own smoke in its loop.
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

## Where the middle of what burns is along the front, from the front's foot: half way between the west end of the first
## window, door or shop on fire and the east end of the last, and `INF` where none is. The hole in the roof counts for
## nothing, being beside the middle.
func middle() -> float:
	return (_burns_from + _burns_to) * 0.5 if _burns_from <= _burns_to else INF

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
		var in_stone := facade.has_a_window_in_stone(cell)
		var which := (KitFire.Opening.BARRED_IN_STONE if in_stone else KitFire.Opening.BARRED) if cell.y == 0 \
				else KitFire.Opening.IN_STONE if in_stone else KitFire.Opening.TALL if facade.has_a_tall_window(cell) else KitFire.Opening.PLAIN
		_burn(KitFire.window(which, flame), windows[cell], 3 * cell.x + 2 * cell.y, KitFire.window(which, KitFire.Flame.INSIDE))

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
	if facade.stone_entrance() != Vector2.INF:
		_light(KitFire.entrance(facade.which_entrance()), facade.stone_entrance())

## One way in burning with `loop`, out of step with those lit before it.
func _light(loop: KitFire.Loop, at: Vector2) -> void:
	_burn(loop, at, 3 * _pieces.size())

## One opening of the front burning with `loop`, which `inside` shows with no flame out of it, where that is another.
func _burn(loop: KitFire.Loop, at: Vector2, starts_at: int, inside := loop) -> void:
	_pieces.append(Piece.new(loop, at, starts_at))
	var opening := Piece.new(inside, at, 0).rect()
	_burns_from = minf(_burns_from, opening.position.x)
	_burns_to = maxf(_burns_to, opening.end.x)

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

## A column of smoke over every opening that burns on the top floor, from its head up; what does not burn has
## none. Each shows another picture of the loop than the one beside it, so that no two roll in step.
func _lay_the_smoke(facade: BuildingFacade) -> void:
	var heads := _burning_heads(facade)
	heads.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for i in heads.size():
		for stretch in facade.open_wall():
			if heads[i].x > stretch.x and heads[i].x < stretch.y:
				_lay_a_column(heads[i], stretch, i)

## The middle of the head of every opening that burns right under the wall's head: the windows of the top floor, and
## on a house of one floor the door, the shops' doors and windows, and a portico's porch.
static func _burning_heads(facade: BuildingFacade) -> Array[Vector2]:
	var heads: Array[Vector2] = []
	var windows := facade.windows()
	for cell in windows:
		if not facade.leaves_out_of_a_fire(cell):
			var look := CityKit.WindowLook.TALL_BURNT if facade.has_a_tall_window(cell) else CityKit.WindowLook.BURNT
			_add_heads(facade, CityKit.window(look, false), windows[cell], heads)
	for shop in facade.shops():
		_add_heads(facade, CityKit.burnt_shop(), shop, heads)
	if facade.entrance() != Vector2.INF:
		_add_heads(facade, CityKit.door(CityKit.Door.BURNT), facade.entrance(), heads)
	if facade.portico() != Vector2.INF:
		_add_heads(facade, CityKit.portico(true), facade.portico(), heads)
	return heads

static func _add_heads(facade: BuildingFacade, part: CityKit.Part, at: Vector2, heads: Array[Vector2]) -> void:
	if at.y - CityKit.FLOOR > facade.head():
		return
	for opening in part.openings():
		heads.append(at + Vector2(opening.get_center().x, opening.position.y))

## The column number `which` of a front's smoke, its foot on the `head` of an opening in the `stretch` of wall that
## shows: narrow at the foot, and from `_OPENS_OVER` on as wide as it goes, within the stretch there, so that no
## smoke begins over another building. It is cut into its two faded sides and its middle, each under that height and
## over it.
func _lay_a_column(head: Vector2, stretch: Vector2, which: int) -> void:
	var opens := head.y - _OPENS_OVER
	var top := head.y - _SMOKE_FOOT
	var bottom := top + EventPictures.native_size(_smoke_picture(0)).y
	var west := maxf(head.x - _HALF, stretch.x - _LEAN * _OPENS_OVER)
	var east := minf(head.x + _HALF, stretch.y - _LEANS_OVER)
	var lines: Array[UpALine] = [UpALine.new(head, bottom, -_FOOT_HALF, west, 0.0),
			UpALine.new(head, bottom, -_FOOT_HALF + _FADE, west + _FADE, 1.0),
			UpALine.new(head, bottom, _FOOT_HALF - _FADE, east - _FADE, 1.0),
			UpALine.new(head, bottom, _FOOT_HALF, east, 0.0)]
	for i in lines.size() - 1:
		for level: Vector2 in [Vector2(opens, bottom), Vector2(top, opens)]:
			_lay_between(lines[i], lines[i + 1], level, Vector2(head.x - _COLUMNS[which % _COLUMNS.size()], top), 3 * which)

## The smoke between two lines from height `level.x` down to `level.y`, off a strip whose west end is at `strip`: cut
## where the strip begins again.
func _lay_between(west: UpALine, east: UpALine, level: Vector2, strip: Vector2, starts_at: int) -> void:
	var size := EventPictures.native_size(_smoke_picture(0))
	var part := PackedVector2Array([Vector2(west.x_at(level.x), level.x), Vector2(east.x_at(level.x), level.x),
			Vector2(east.x_at(level.y), level.y), Vector2(west.x_at(level.y), level.y)])
	var x := strip.x + floorf((minf(part[0].x, part[3].x) - strip.x) / _STRIP) * _STRIP
	while x < maxf(part[1].x, part[2].x):
		var shown := PackedVector2Array([Vector2(x, level.x), Vector2(x + _STRIP, level.x),
				Vector2(x + _STRIP, level.y), Vector2(x, level.y)])
		for outline in Geometry2D.intersect_polygons(part, shown):
			var shares := PackedFloat32Array()
			for corner in outline:
				var across := inverse_lerp(west.x_at(corner.y), east.x_at(corner.y), corner.x)
				shares.append(clampf(lerpf(west.share(), east.share(), across), 0.0, 1.0))
			_smoke.append(Smoke.new(Rect2(Vector2(x, strip.y), size), outline, shares, starts_at))
		x += _STRIP
