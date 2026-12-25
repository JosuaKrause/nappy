class_name GarbageSacks
extends RefCounted
## **Where garbage sacks stand on a day, and which**: alleys from `Tuning.DEGRADATION_FIRST_DAY`, building fronts a day
## later, a few at first (`FRONT_DAY`), each with its back to the wall it was thrown against. Which tiles have one is a pure
## function of the map and the day (`alley_pile_tiles()` asks no more); where on it a thing stands is asked of the
## day's ground (`TakenGround`), so that none stands inside what the day puts down, **nor does its picture lie over a chalk
## mark**.
##
## **The same place has the same garbage every day, and more of it**: a tile's own roll says whether it gathers a pile,
## and the day how much of one: two sacks, a heap from `HEAP_DAY`, for some of them a large one from `LARGE_DAY`.
##
## **Where its place is taken a thing stands further along the same wall**, at most `_SHIFTS` tiles off; a large heap that
## finds no room is a small one, and what finds none at all is not put out. So a day with more standing on its sidewalks
## has nearly as much garbage as one with less.
##
## **None has a body**: she walks through a sack and a heap as the crowd does.

## Building fronts start a day after alleys do, on the day of the first chalk mark, so that the city she is asked to resist
## for is seen to fall apart ("it doesn't really feel that we would need to resist against anything", PLAYTEST-117 6).
const FRONT_DAY := Tuning.DEGRADATION_FIRST_DAY + 1
## How much of the curve's share the fronts have on that first day: a few sacks, where the next day has them all.
const _FIRST_FRONTS := 0.5
## From when a pile is a heap and a sack may be torn: the third act's first day.
const HEAP_DAY := 8
## From when a pile may be a large heap: the fourth act's first day.
const LARGE_DAY := 12

## Share of an eligible tile that carries a sack at the curve's maximum (day 14). Higher than
## `Litter.DENSITY_SHARE`: a sack is a deliberate dumping point, not something dropped in passing.
const DENSITY_SHARE := 0.22
## Share of a placed sack that is a pile rather than a single sack, at the curve's
## maximum — worse decay reads as sacks accumulating into heaps, not just more single sacks.
const PILE_SHARE := 0.35
## Of the piles, how many of a hundred grow into a large heap, and how many of the other heaps have cardboard in them.
const _LARGE_OF_100 := 50
const _BOARDS_OF_100 := 35
## Of the single sacks, how many of a hundred are torn once they may be, and how many are half full.
const _TORN_OF_100 := 15
const _SUNK_OF_100 := 40

## How far along its wall a thing whose own place is taken looks for another, in tiles, the nearest first.
const _SHIFTS: Array[int] = [0, 1, -1, 2, -2, 3, -3]
## How much ground two of them leave between them, in px.
const _APART := 2.0
const _CELL := 128.0

## One tile's garbage as the day rolls it, before anything is asked about the ground.
class Site extends RefCounted:
	var _tile: Vector2i
	var _wall: Vector2i
	var _pile: bool
	## What the tile has of its own for good, out of a hundred.
	var _roll: int

	var _in_an_alley: bool

	func _init(tile: Vector2i, wall: Vector2i, pile: bool, roll: int, in_an_alley: bool) -> void:
		_tile = tile
		_wall = wall
		_pile = pile
		_roll = roll
		_in_an_alley = in_an_alley

	func tile() -> Vector2i:
		return _tile

	## The way to the wall behind it; zero in the open.
	func wall() -> Vector2i:
		return _wall

	func is_a_pile() -> bool:
		return _pile

	## The pictures it may be on `day`, the largest first.
	func pictures(day: int) -> Array[StringName]:
		if not _pile:
			if day >= HEAP_DAY and _roll < _TORN_OF_100:
				return [TrashKit.SACK_TORN]
			return [TrashKit.SACK_SUNK if _roll >= 100 - _SUNK_OF_100 else TrashKit.SACK_FULL]
		if day < HEAP_DAY:
			return [TrashKit.TWO_SACKS]
		var up := _wall.x != 0
		var heap := TrashKit.HEAP_WITH_BOARDS if _roll >= 100 - _BOARDS_OF_100 else TrashKit.SMALL_HEAP
		var found: Array[StringName] = []
		# A large one would leave no way along an alley to speak of, so an alley has none.
		if day >= LARGE_DAY and _roll < _LARGE_OF_100 and not _in_an_alley:
			found.append(TrashKit.heap(TrashKit.LARGE_HEAP, up))
		found.append(TrashKit.heap(heap, up))
		found.append(TrashKit.TWO_SACKS)
		return found

## One placed sack or heap: which picture, its ground point, and the site it is of.
class Placed extends RefCounted:
	var _site: Site
	var _picture: StringName
	var _at: Vector2

	func _init(site: Site, picture: StringName, at: Vector2) -> void:
		_site = site
		_picture = picture
		_at = at

	func site() -> Site:
		return _site

	## Its name in `TrashKit`.
	func picture() -> StringName:
		return _picture

	func at() -> Vector2:
		return _at

	func ground() -> Rect2:
		var covered := TrashKit.covers(_picture)
		return Rect2(_at + covered.position, covered.size)

	## What its picture covers on the screen, up from its ground.
	func seen() -> Rect2:
		var box := TrashKit.picture_box(_picture)
		return Rect2(_at + box.position, box.size)

var _map: CityMap
var _day: int
var _taken: TakenGround
## Cell of `_CELL` px -> what is put out whose ground point lies in it.
var _out := {}

## The garbage of `day` on `map`, whose ground `taken` answers for.
func _init(map: CityMap, day: int, taken: TakenGround) -> void:
	_map = map
	_day = day
	_taken = taken

## **Puts out what `sites` hold** and answers it: the piles before the single sacks, so that a heap has its place and a
## sack goes beside it.
func put_out(sites: Array[Site]) -> Array[Placed]:
	var found: Array[Placed] = []
	for piles: bool in [true, false]:
		for site in sites:
			if site.is_a_pile() == piles:
				var placed := _stand(site)
				if placed != null:
					found.append(placed)
	return found

## **Makes way for `plan`**, put down after the garbage was: whatever stands on its ground is put out again beside it.
## Answers what went, each with what stands instead or null.
func make_way_for(plan: EventPlan) -> Dictionary[Placed, Placed]:
	_taken.add(plan)
	var moved: Dictionary[Placed, Placed] = {}
	var ground := plan.standing_ground()
	if ground.is_empty():
		return moved
	for placed in _near(ground.box(TakenGround.CLEAR)):
		if ground.overlaps(ShutGround.rect(placed.ground().grow(TakenGround.CLEAR))):
			(_out[_cell_of(placed.at())] as Array).erase(placed)
			moved[placed] = null
	for placed: Placed in moved:
		moved[placed] = _stand(placed.site())
	return moved

func _stand(site: Site) -> Placed:
	for picture in site.pictures(_day):
		for shift in _SHIFTS:
			var tile := site.tile() + Vector2i(absi(site.wall().y), absi(site.wall().x)) * shift
			if shift != 0 and (site.wall() == Vector2i.ZERO or _wall_behind(_map, tile) != site.wall()
					or _map.tile_at(tile) != _map.tile_at(site.tile())):
				continue
			var placed := Placed.new(site, picture, _leant_on(site.wall(), tile, picture))
			if _has_room(placed):
				var cell := _cell_of(placed.at())
				if not _out.has(cell):
					_out[cell] = []
				(_out[cell] as Array).append(placed)
				return placed
	return null

func _has_room(placed: Placed) -> bool:
	var ground := placed.ground()
	# On a sidewalk a heap may be longer than its tile, and what it reaches over has the same wall behind it.
	var wall := placed.site().wall()
	if wall != Vector2i.ZERO:
		var along := Vector2(absi(wall.y), absi(wall.x))
		for end: Vector2 in [ground.position, ground.end]:
			var over := _map.world_to_tile(placed.at() + (end - placed.at()) * along)
			if _wall_behind(_map, over) != wall:
				return false
	var apart := ground.grow(_APART)
	for other in _near(apart):
		if other.ground().intersects(apart):
			return false
	return _taken.is_free(ground) and not _taken.hides_a_mark(placed.seen())

## Its ground point with its back to the wall, `tile`'s middle where there is none.
func _leant_on(wall: Vector2i, tile: Vector2i, picture: StringName) -> Vector2:
	var middle := _map.tile_to_world(tile)
	if wall == Vector2i.ZERO:
		return middle
	var to_the_wall := _map.grid().size_of(tile) * 0.5 - Vector2.ONE * TrashKit.from_the_wall(picture)
	return (middle + Vector2(wall) * to_the_wall).round()

func _near(box: Rect2) -> Array[Placed]:
	var found: Array[Placed] = []
	var from := _cell_of(box.position) - Vector2i.ONE
	var to := _cell_of(box.end) + Vector2i.ONE
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			for placed: Placed in _out.get(Vector2i(x, y), []):
				found.append(placed)
	return found

static func _cell_of(at: Vector2) -> Vector2i:
	return Vector2i((at / _CELL).floor())

## Every site of `day`, in the map's own order.
static func sites_on(map: CityMap, day: int) -> Array[Site]:
	var found: Array[Site] = []
	var density := Tuning.degradation_for(day)
	if density <= 0.0:
		return found
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var site := _site_on(map, Vector2i(x, y), day, density)
			if site:
				found.append(site)
	return found

## The site a recipe's stretch has at `at`: its own word whether it is a pile, and the rest as the tile rolls it.
static func site_at(map: CityMap, at: Vector2, pile: bool) -> Site:
	var tile := map.world_to_tile(at)
	return _site_of(map, tile, pile)

## Alley tiles carrying a pile today, for `EventScheduler`'s own preference: the mouse in the
## alley (`EventCatalogue._alley_mouse()`) would rather stand beside one once both exist.
static func alley_pile_tiles(map: CityMap, day: int) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var density := Tuning.degradation_for(day)
	if density <= 0.0:
		return tiles
	var types := map.tile_types()
	var width := map.size_in_tiles().x
	var at := types.find(GameEnums.TileType.ALLEY)
	while at != -1:
		var tile := Vector2i(at % width, at / width)
		var site := _site_on(map, tile, day, density)
		if site and site.is_a_pile():
			tiles.append(tile)
		at = types.find(GameEnums.TileType.ALLEY, at + 1)
	return tiles

## **The way from `tile` to the wall garbage leans on there**: the house beside a sidewalk's inner tile, and beside an
## alley's; zero where there is none.
static func _wall_behind(map: CityMap, tile: Vector2i) -> Vector2i:
	if map.tile_at(tile) == GameEnums.TileType.ALLEY:
		for way: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			if map.tile_at(tile + way) == GameEnums.TileType.BUILDING:
				return way
		return Vector2i.ZERO
	var inward := map.pavement_inward(tile)
	return inward if inward != Vector2i.ZERO and map.tile_at(tile + inward) == GameEnums.TileType.BUILDING \
			else Vector2i.ZERO

static func _site_on(map: CityMap, tile: Vector2i, day: int, density: float) -> Site:
	var type := map.tile_at(tile)
	if type != GameEnums.TileType.ALLEY \
			and (type != GameEnums.TileType.SIDEWALK or day < FRONT_DAY or _wall_behind(map, tile) == Vector2i.ZERO):
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sack:%d:%d:%d" % [map.city_seed(), tile.x, tile.y])
	var severity := rng.randf()
	var share := density * DENSITY_SHARE
	if type == GameEnums.TileType.SIDEWALK and day == FRONT_DAY:
		share *= _FIRST_FRONTS
	if severity >= share:
		return null
	return _site_of(map, tile, rng.randf() < density * PILE_SHARE)

static func _site_of(map: CityMap, tile: Vector2i, pile: bool) -> Site:
	return Site.new(tile, _wall_behind(map, tile), pile,
			posmod(hash("sack-look:%d:%d:%d" % [map.city_seed(), tile.x, tile.y]), 100),
			map.tile_at(tile) == GameEnums.TileType.ALLEY)
