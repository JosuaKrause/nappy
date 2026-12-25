class_name ShutStreets
extends RefCounted
## **Which streets are shut to her today**: the one reading of it, which the wrong-way thought's words
## (`BackToRouteWatcher`) and the turn-back thought (`TurnBackWatcher`, `WayBack`) are both handed.
##
## A **street** is the stretch between two junction boxes. It is **shut** when **both its sidewalks are
## blocked** *(curly-moose #819: "a deadend / both sidewalks are blocked"; gentle-owl: "street can be open --
## just both sidewalks need to be blocked")*: neither can be walked from one end of the street to the other by
## a figure on foot (`Mover.on_foot()`: today's closures, soft seals and standing bodies). So a road closure
## and a region wall shut a street, and so does a seal with a body on each sidewalk, level with each other or
## not. The road between them decides nothing: a soft seal leaves it open and the street is shut. A pair
## thinned to one body leaves its street open, and a district door's huts let her through, so a door's street
## is open.
##
## **And a hard seal that shuts its street by its noise shuts it, free sidewalks notwithstanding**
## (`HeldStreets.is_shut_by_noise()`), as the car accident does *(PLAYTEST-01 12: "it should be clear that that
## road cannot be taken"; PLAYTEST-63: "an excitement field that prevents the player from walking past it")*.
##
## Read when it is asked, from the ground as it stands then. The closures, the walls and the seals are written
## at dawn and stand all day.

## The four screen steps.
const _STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _map: CityMap

func _init(map: CityMap) -> void:
	_map = map

## Whether the street `tile` is on is shut today. False off a street (a junction box, an alley, open
## ground).
func is_shut(tile: Vector2i) -> bool:
	var street := _map.street_network().segment_containing(tile)
	if street == null or not _map.has_street(street.key()):
		return false
	if _map.held_streets().is_shut_by_noise(street.key()):
		return true
	for band in _map.lattice().sidewalk_bands(street.tile_rect(), street.horizontal):
		if _walks_through(band, street.horizontal):
			return false
	return true

## **Whether a body standing on `tile` is a barrier that shuts its street**: the street is shut, and the body
## is a soft seal's, or stands on a street held with a body across it (a region wall, a hard seal). A café, a
## district door's hut and one of a pair thinned to one body are none.
func shuts_its_street(tile: Vector2i) -> bool:
	return (_map.is_barred_at(tile) or _map.soft_sealed_tiles().has(tile)) and is_shut(tile)

## Whether `band`, one sidewalk of a street running across the screen where `horizontal`, can be walked
## from its first row to its last without leaving it.
func _walks_through(band: Rect2i, horizontal: bool) -> bool:
	var mover := Mover.on_foot()
	var reached := {}
	var queue: Array[Vector2i] = []
	for tile in _map.rect_tiles(band):
		var at_the_start := tile.x == band.position.x if horizontal else tile.y == band.position.y
		if at_the_start and _map.passable(tile, mover):
			reached[tile] = true
			queue.append(tile)
	var head := 0
	while head < queue.size():
		var here := queue[head]
		head += 1
		if (here.x == band.end.x - 1) if horizontal else (here.y == band.end.y - 1):
			return true
		for step in _STEPS:
			var next := here + step
			if band.has_point(next) and not reached.has(next) and _map.passable(next, mover):
				reached[next] = true
				queue.append(next)
	return false
