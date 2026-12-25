class_name SitedGround
extends RefCounted
## **The tiles a row her walk lays may stand on**: the walk's ground for the row (`RowGround`),
## narrowed for the two rows a location's draw places otherwise. A crew her walk lays stands in
## front of a blank wall it can paste, in the lane of a south-facing front, where a unit lays one by
## its own side; a mast stands only where a mast site may be (`MastSites.is_eligible()`). Handed the
## map, the walk's ground and the fronts a crew may paste (`PosterWalls.fronts()`; empty for a walk
## with no city), so a test hands it stand-ins.
##
## **The precinct weighting is dropped here and that is correct rather than a shortcut.** The
## weighting offers a retail tile several times so the day's own draw lands there more often; her
## walk asks only which tiles are the row's, and which street she is walking has decided everything
## the weight was for.

var _map: CityMap
var _rows: EventCatalogue
var _ground: RowGround
var _fronts: Dictionary
## Where a house may burn today (`FireStreets`), empty where the day keeps no street open for an engine.
var _fires: FireStreets
## A row -> the set of tiles it may stand on, asked of the ground once a row.
var _tiles := {}
## A row -> the set of its second choice (`short_of_road()`), and tile -> whether an engine comes near it.
var _short_of_road := {}
var _engine_near := {}
## Tile -> whether a mast may stand there, each tile asked of `MastSites` once.
var _mast_may_stand := {}
## Where a region door could ever stand, for `_a_mast_may_stand()`; empty until first asked.
var _door_points := PackedVector2Array()

## `rows` is the run's catalogue, which the mast's reach is read off, and `fires` the streets the day lets a house burn
## on, none where it is left out.
func _init(rows: EventCatalogue, map: CityMap, ground: RowGround, fronts: Dictionary, fires: FireStreets = null) -> void:
	_rows = rows
	_map = map
	_ground = ground
	_fronts = fronts
	_fires = fires if fires else FireStreets.new()

## **The row's ground as a set** (`tile -> a count`, read for its keys): for a row that stands at a
## front, the tiles of its `AT_THE_FRONT` lane, with every rule the day's ground asks of any other
## row, that are fronts, and nothing at all where no city handed any over; for any other row what
## the ground offers (`RowGround.offers_for()`). Worked out once a row.
func tiles_of(def: EventDef) -> Dictionary:
	if not _tiles.has(def):
		if def.stands_at_a_front():
			var found := {}
			for tile: Vector2i in _ground.offers_for(def, EventDef.Pavement.AT_THE_FRONT):
				if _fronts.has(tile):
					found[tile] = true
			_tiles[def] = found
		else:
			_tiles[def] = _ground.offers_for(def)
	var kept: Dictionary = _tiles[def]
	return kept

## **The row's second choice** (a set, as `tiles_of()`): the fronts refused a row that burns its front only because its
## engine has too little road to their kerb (`RowGround.fronts_short_of_road()`), a pedestrian street's among them. Her
## walk lays the fire on one where no other is as near on her way (`WalkSiting.lay_ahead()`), so a way along a
## pedestrian street still has its fire *(PLAYTEST-117, statement 1: "on your way *guaranteed*")*. Empty for any other
## row. The fire lit at dusk, which stands off her way, and day 8's burnt building ask `tiles_of()`'s ground alone.
func short_of_road(def: EventDef) -> Dictionary:
	if not _short_of_road.has(def):
		var found := {}
		if def.burns_its_front():
			for tile in _ground.fronts_short_of_road(def):
				found[tile] = true
		_short_of_road[def] = found
	var kept: Dictionary = _short_of_road[def]
	return kept

## **Whether `def` may stand on `tile`**: in `tiles_of(def)` and, for a mast, a tile a mast site
## may be (`MastSites.is_eligible()`: off the home street, its field off a calm interior and off
## every place a region door could stand), the refusal day 11's mast near the mark is under, so a
## mast is never on the home street whichever way it is put down. Asked only of a tile a caller
## brings, never of the whole ground: over every sidewalk and square in the city it is seconds of
## work on the frame she reads day 11's mark. Each tile's answer is kept, and the door points it
## measures against are worked out once (`MastSites.possible_door_points()`).
##
## **A front a solid body stands before is no crew's**, a garbage heap that is no plan of the day's included: she could not
## get to a sheet pasted behind it.
##
## **And a fire on a front its engine can only come near** (`short_of_road()`), where a road ends in reach of it
## (`RoadsToAFront.stops_for()`: near enough that the engine's field, the cost of standing by the fire, still covers
## the fire's front). A front further than that from every road's end is refused, so the fire stands nearer to one.
func takes(def: EventDef, tile: Vector2i) -> bool:
	if not tiles_of(def).has(tile):
		return short_of_road(def).has(tile) and _an_engine_comes_near(def, tile)
	if def.stands_at_a_front() and _map.is_obstructed(tile):
		return false
	return not def.is_a_mast() or _a_mast_may_stand(tile)

## Whether the day keeps streets open for the engine `def` calls (`FireStreets`), so that `def` stands on one of them.
func has_fire_streets_for(def: EventDef) -> bool:
	return def.burns_its_front() and not _fires.is_empty()

## Whether `tile` is on a street a house may burn on today (`FireStreets.may_burn_on()`).
func is_on_a_fire_street(tile: Vector2i) -> bool:
	var street := _map.street_network().segment_containing(tile)
	return street != null and _fires.may_burn_on(street.key())

## Does at a day's start the scan the first ask for `def` would do mid-walk: the scan for ground
## `def` may stand on and the set a tile asks about. It is a scan of the whole city, which at dawn
## is part of a load and mid-walk is a hitch on the one beat of the day she is meant to be watching.
## Nothing here rolls, so the day is the same day whether or not this ran.
func prepare(def: EventDef) -> void:
	tiles_of(def)
	short_of_road(def)

func _an_engine_comes_near(def: EventDef, tile: Vector2i) -> bool:
	if not _engine_near.has(tile):
		var engine := _rows.by_id(def.calls_in())
		_engine_near[tile] = engine != null and not _ground.roads().stops_for(_map.tile_to_world(tile),
				engine.heard_within()).is_empty()
	return _engine_near[tile]

func _a_mast_may_stand(tile: Vector2i) -> bool:
	if not _mast_may_stand.has(tile):
		if _door_points.is_empty():
			_door_points = MastSites.possible_door_points(_map)
		_mast_may_stand[tile] = MastSites.is_eligible(_rows, _map.tile_to_world(tile), _map,
				_door_points)
	return _mast_may_stand[tile]
