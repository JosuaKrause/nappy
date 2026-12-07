class_name CrossStreetWatcher
extends HintWatcher
## **Cross the street**: a body closes her sidewalk ahead, the far one is open and a zebra
## crossing lies within reach of her (`NearestCrossing`, the gate the zebra bubble has); the bubble
## shows the crosswalk (curly-moose #819, "a hint to cross the street").
##
## **It carries a slim blue arrow drawn on the crosswalk, from her sidewalk to the far one** (inbox #1830
## in jolly-llama: "an arrow on top of the street spelling out the move exactly", the player's first
## option; the other is a symbol for switching sides). The direction is read from the world: the
## step from her sidewalk toward the carriageway (opposite `CityMap.pavement_inward()`), one of the
## four screen directions on each of the four sidewalks a street can give her, never her heading.
## It is read every tick on a sidewalk, and the arrow comes off (`is_over()`) when it is no longer
## the one it went up with: on the far sidewalk it points back, and on another street's sidewalk it
## points another way. **An arrow she is following is true**: a junction's corner square (where every
## crosswalk begins, a tile of both corridors, which has no one way off the carriageway), the stripes
## and the road read no direction, and the last one read is kept.
##
## **Not while she already crosses** (inbox #2042 and #2043 in dappled-hawk): on the corner square,
## the stripes or the road, or stepping toward the carriageway the arrow's way, the bubble does not ask,
## and one that is up is obsolete (`is_obsolete()`): it goes after its second, the arrow staying while it
## is true.
##
## *Proposed, not asked for*, open to the player's overturn: **the crossing gate**, which shows the
## crosswalk only where one is near enough to be the answer. Its cost: a sidewalk closed with no
## crossing within ten tiles shows no hint at all, though crossing the street is still the lesson
## there.
##
## She is on a street's sidewalk walking along it; the stretch looked at is the width of her
## sidewalk for `LOOK_AHEAD_TILES` ahead of her, and the far sidewalk's stretch beside it. Whether
## a body that closes it stands on a stretch is the events' answer (`EventManager.bodies_on()`); **a body
## that is a checkpoint's hut or post she may walk through (`EventInstance.inspects_her()`) or its boom
## (`EventInstance.is_a_boom()`), closes her own sidewalk for nothing**: the hut has a bubble of its own.
## A roadblock closes it, and with the far sidewalk open crossing is the true move. The far sidewalk is
## open only with no body at all on its stretch, a hut included;
## whether the far stretch can be walked is the map's. Armed again once the moment is over.

## How far ahead, in tiles, her sidewalk is looked along.
const LOOK_AHEAD_TILES := 4
## How closely her heading runs along the street, or across it where it is the test of stepping toward the
## carriageway: the cosine of the angle between the two.
const ALONG_COSINE := 0.7

var _map: CityMap
var _events: EventManager
var _crossings: NearestCrossing
var _armed := true
var _direction := Vector2i.ZERO
var _shown_direction := Vector2i.ZERO

func _init(map: CityMap, events: EventManager, crossings: NearestCrossing) -> void:
	_map = map
	_events = events
	_crossings = crossings

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.CROSS_STREET

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_armed = true
	_direction = Vector2i.ZERO
	_shown_direction = Vector2i.ZERO

## The way across the street as of the last tick this watcher was asked; zero for none.
##
## Overrides HintWatcher.direction.
func direction() -> Vector2i:
	return _direction

## Whether the way across is no longer the one the bubble went up with.
##
## Overrides HintWatcher.is_over.
func is_over(_frame: HintFrame) -> bool:
	return _direction != _shown_direction

## Whether she is off her sidewalk's own ground (the corner square, the stripes, the road) or steps
## toward the carriageway the arrow's way: she already crosses.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	return _crosses(frame)

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	var across := -_map.pavement_inward(_map.world_to_tile(frame.position()))
	if across != Vector2i.ZERO:
		_direction = across
	var applies := not _crosses(frame) and _closed_ahead_and_open_across(frame) \
			and _crossings.is_near(_map.world_to_tile(frame.position()))
	if not applies:
		_armed = true
	return applies and _armed

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false
	_shown_direction = _direction

func _crosses(frame: HintFrame) -> bool:
	var inward := _map.pavement_inward(_map.world_to_tile(frame.position()))
	if inward == Vector2i.ZERO:
		return true
	return frame.heading().normalized().dot(Vector2(-inward)) >= ALONG_COSINE

func _closed_ahead_and_open_across(frame: HintFrame) -> bool:
	var tile := _map.world_to_tile(frame.position())
	var inward := _map.pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return false
	var across := Vector2i(absi(inward.x), absi(inward.y))
	var along := Vector2i(across.y, across.x)
	var lined := frame.heading().dot(Vector2(along))
	if absf(lined) < ALONG_COSINE:
		return false
	var offsets := _map.corridor_offsets(tile)
	var offset := offsets.x if across.x != 0 else offsets.y
	var start := (tile.x if across.x != 0 else tile.y) - offset
	var far_side := Tuning.STREET_WIDTH - Tuning.SIDEWALK_WIDTH
	var hers := start if offset < Tuning.SIDEWALK_WIDTH else start + far_side
	var far := start + far_side if offset < Tuning.SIDEWALK_WIDTH else start
	var ahead := int(signf(lined))
	var her_stretch := _stretch(tile, along, across, ahead, hers)
	var far_stretch := _stretch(tile, along, across, ahead, far)
	if not _is_closed_by_a_body(_map.tile_rect_to_world(her_stretch)):
		return false
	if _events.has_a_body_on(_map.tile_rect_to_world(far_stretch)):
		return false
	for x in range(far_stretch.position.x, far_stretch.end.x):
		for y in range(far_stretch.position.y, far_stretch.end.y):
			if not _map.is_open(Vector2i(x, y)):
				return false
	return true

## Whether a solid body that closes the stretch stands on it: not a checkpoint's hut, post or boom,
## which are answered at the door and not by crossing.
func _is_closed_by_a_body(stretch: Rect2) -> bool:
	for body in _events.bodies_on(stretch):
		if not body.inspects_her() and not body.is_a_boom():
			return true
	return false

## The tiles of one sidewalk band, `band` being its first coordinate across the street, for
## `LOOK_AHEAD_TILES` from the tile past `tile` along `along` in the direction `ahead` (1 or -1).
static func _stretch(tile: Vector2i, along: Vector2i, across: Vector2i, ahead: int,
		band: int) -> Rect2i:
	var here := tile.x if along.x != 0 else tile.y
	var first := here + 1 if ahead > 0 else here - LOOK_AHEAD_TILES
	var along_span := Vector2i(first, LOOK_AHEAD_TILES)
	var across_span := Vector2i(band, Tuning.SIDEWALK_WIDTH)
	if along.x != 0:
		return Rect2i(along_span.x, across_span.x, along_span.y, across_span.y)
	return Rect2i(across_span.x, along_span.x, across_span.y, along_span.y)
