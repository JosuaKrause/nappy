class_name LocationFit
extends RefCounted
## **Whether a row has ground to stand on in a location, and the candidate built there**: the tiles
## of the location it takes (`Location.takes()`) that are the row's own ground for its role on the
## day (`RowGround.offers_for_role_at()`: off every tile a route runs along for a wall, off a held or
## closed street, the home block, a tree, the side of the sidewalk the row wants), and the
## candidate built on one of them as any placement is (`PlanBuilder.build()`: its
## facing and its path). A body and a lethal field are never offered the ground she is put down on
## (`EventScheduler.clearance_around_her()`): every dawn phase that can place a lethal row
## (`DawnDraw`, `DawnScripted`, `DawnRoadblocks`) hands it where she is put down, on a day from where she
## steps out as on the escape; the tutorial, ambient, spoiler, mast and scar phases place none and
## are not handed it.
## Whether the candidate may stand
## is the rules' (`StreetInvalidation`). The day's ground is asked of the tiles of the locations
## asked about, once a tile and row, never of the whole city. Model: no node.

var _day := 0
var _map: CityMap
var _builder: PlanBuilder
var _ground: RowGround
var _start := Vector2.INF
## Row -> (tile -> whether the tile is the row's own ground for its role, as the day's ground
## answered it), the tiles asked about so far.
var _own := {}
## Row -> the role the day places it for.
var _roles := {}

## The fit on `map` for `day`: `builder` builds a candidate on a tile, `ground` is the walk's
## ground for a row (`RowGround`, which knows the walk's routes and whether the home's streets are
## the walk's), and `start` where she is put down, `Vector2.INF` where the fit is made for a row
## no walk's start decides (a row sited while she walks).
func _init(day: int, map: CityMap, builder: PlanBuilder, ground: RowGround,
		start := Vector2.INF) -> void:
	_day = day
	_map = map
	_builder = builder
	_ground = ground
	_start = start

## The tiles of `location` `def` may stand on, in the location's own order, row by row.
func tiles(def: EventDef, location: Location) -> Array[Vector2i]:
	var rect := location.tiles()
	var clear_of_her := EventScheduler.clearance_around_her(def) if _start != Vector2.INF else 0.0
	var fits: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var tile := Vector2i(x, y)
			if not location.takes(_map.tile_at(tile)) or not _is_own_ground(def, tile):
				continue
			if _start != Vector2.INF and _map.tile_to_world(tile).distance_to(_start) <= clear_of_her:
				continue
			fits.append(tile)
	return fits

## `def`'s candidate built at `tile`, its facing and path drawn on `rng`, or null where none fits;
## a route along the street stops inside `within` where it has area (`PlanBuilder.build()`).
func build(def: EventDef, tile: Vector2i, rng: RandomNumberGenerator,
		within := Rect2i()) -> EventPlan:
	return _builder.build(def, tile, rng, within)

## Whether `tile` is `def`'s own ground for its role on the day, asked of the day's ground once.
func _is_own_ground(def: EventDef, tile: Vector2i) -> bool:
	if not _own.has(def):
		_own[def] = {}
		_roles[def] = EventScheduler.role_for(def, _day)
	var kept: Dictionary = _own[def]
	if not kept.has(tile):
		var role: GameEnums.BlockerRole = _roles[def]
		kept[tile] = _ground.offers_for_role_at(def, role, tile)
	var own: bool = kept[tile]
	return own
