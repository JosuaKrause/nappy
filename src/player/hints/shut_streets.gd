class_name ShutStreets
extends RefCounted
## **Which streets are shut to her today**: the one reading of it, which the wrong-way thought's words
## (`BackToRouteWatcher`), the turn-back thought (`TurnBackWatcher`, `WayBack`) and the walk home (`WayHome`) are
## all handed.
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
## **An answer is the ground's as it stands when it is asked.** The closures, the walls and the seals are written at
## dawn and stand all day, but a street with one sidewalk blocked is shut by whatever comes to stand on the other as
## she comes near, and open again when that goes. So an answer is kept only while nothing has come to its street or gone
## from it (`CityMap.obstructions_changed_since()`, `CityMap.day_record_version()`).

## The four screen steps.
const _STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _map: CityMap
## The answers kept, by the street's key, and what the map's two versions were when they were worked out.
var _answers := {}
var _rows := {}
var _versions := Vector2i(-1, -1)

func _init(map: CityMap) -> void:
	_map = map

## Which state of the day's ground the answers are for: they are what they were while this is.
func version() -> Vector2i:
	return Vector2i(_map.obstruction_version(), _map.day_record_version())

## Forgets the answers that may be others now: those of the streets something has come to or gone from since they were
## worked out, and all of them where the closures, the holds or the seals were written again.
func _forget_what_is_old() -> void:
	var now := version()
	if now == _versions:
		return
	if now.y != _versions.y or not _map.knows_obstructions_since(_versions.x):
		_answers.clear()
		_rows.clear()
	else:
		var ground := Rect2i()
		for tile in _map.obstructions_changed_since(_versions.x):
			if ground.has_point(tile):
				continue
			var street := _map.street_network().segment_containing(tile)
			if street != null:
				ground = street.tile_rect()
				_answers.erase(street.key())
				_rows.erase(street.key())
	_versions = now

## Whether the street `tile` is on is shut today. False off a street (a junction box, an alley, open
## ground).
func is_shut(tile: Vector2i) -> bool:
	var street := _map.street_network().segment_containing(tile)
	if street == null:
		return false
	_forget_what_is_old()
	var key := street.key()
	if not _answers.has(key):
		_answers[key] = _reads_shut(street)
	return _answers[key]

func _reads_shut(street: StreetNetwork.Segment) -> bool:
	if not _map.has_street(street.key()):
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

## **The rows across the street `tile` is on where a barrier stands that shuts it**, each the street's whole width and
## a tile deep, the road beside the barrier included: a closed tile's, and one with a body on it that
## `shuts_its_street()`. None while the street is open to her. What a way that turns back at a barrier does not cross.
func barred_rows(tile: Vector2i) -> Array[Rect2i]:
	var rows: Array[Rect2i] = []
	if not is_shut(tile):
		return rows
	var street := _map.street_network().segment_containing(tile)
	if _rows.has(street.key()):
		return _rows[street.key()]
	# The day's records as they are, read tile by tile here: a call a tile is most of what this would cost.
	var closed := _map.closed_tile_set()
	var sealed := _map.soft_sealed_tiles()
	var bodies := _map.obstructed_tiles() if _map.is_barred_at(tile) else {}
	var ground := street.tile_rect()
	var across := Vector2i.DOWN if street.horizontal else Vector2i.RIGHT
	var along := Vector2i.RIGHT if street.horizontal else Vector2i.DOWN
	var width := ground.size.y if street.horizontal else ground.size.x
	for i in ground.size.x if street.horizontal else ground.size.y:
		var on := ground.position + along * i
		for lane in width:
			if closed.has(on) or sealed.has(on) or bodies.has(on):
				rows.append(Rect2i(ground.position + along * i, along + across * width))
				break
			on += across
	_rows[street.key()] = rows
	return rows

## Whether `band`, one sidewalk of a street running across the screen where `horizontal`, can be walked
## from its first row to its last without leaving it.
func _walks_through(band: Rect2i, horizontal: bool) -> bool:
	var mover := Mover.on_foot()
	# Straight along one of its lanes, which most sidewalks can be walked by, before any search.
	var along := Vector2i.RIGHT if horizontal else Vector2i.DOWN
	for lane in band.size.y if horizontal else band.size.x:
		var at := band.position + (Vector2i.DOWN if horizontal else Vector2i.RIGHT) * lane
		var left := band.size.x if horizontal else band.size.y
		while left > 0 and _map.passable(at, mover):
			at += along
			left -= 1
		if left == 0:
			return true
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
