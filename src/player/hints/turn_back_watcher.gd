class_name TurnBackWatcher
extends HintWatcher
## **Turn back**: she has pressed into a barrier that closes its street, so the way on is shut and
## the only answer is to go back (day 2's dead end; curly-moose #819, "a hint to turn around").
## It waits for her to be *against* the barrier rather than near it: a barrier this bubble answers
## to never stands on the day's walk (a seal stands only on a street the walk does not run along, a
## closure never closes a street the walk touches, and a day-1 mouth's seal stands clear of the
## route's junction box), so being stopped by one is the same event at every mouth, and no tile of
## the walk asks *(speckled-elk #1811: "it basically tells the player they are going the wrong way
## even though they are still on the correct path")*.
##
## The test: for `PRESS_SECONDS` without a break, a barrier lies in the rectangle just ahead of her
## body, along her heading's larger axis. The barrier is a closed tile (`CityMap.is_closed()`) or a
## live solid body (`EventManager.body_on()`) on a tile that closes its street: a hard seal or a
## region wall (`CityMap.is_barred_at()`), or a soft seal whose far sidewalk is soft-sealed too (a
## pair thinned to one body leaves the far sidewalk open, which is the cross-the-street bubble's
## case). A body on a street held for the catalogue only (a café, a district door's hut) is no
## barrier. Armed again once nothing bars her way ahead.
##
## *Proposed, not asked for*, each open to the player's overturn: the rectangle and the press
## (the numbers a poster's tear asks of a push, `PosterWalls.PRESS_REACH` and `PRESS_TO_TEAR`, so
## pushing against a thing means one thing in the game), and the rule on every day, not on day 1
## alone (`ON_EVERY_DAY`).

## How far, in pixels, past where the pram stops her the barrier is looked for.
const REACH_PIXELS := 4.0
## How long, in seconds, a barrier must be pressed against, without a break, before the bubble asks.
const PRESS_SECONDS := 0.4
## The rectangle ahead of her reaches this far from her position: where the pram's body stops her
## from a thing's face, and `REACH_PIXELS` past it.
const DEPTH := Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS + REACH_PIXELS
## Whether the bubble applies on every day (the day's route tree is then the correct path) or only
## on a walk that has the tutorial route (day 1). The one place the day's scope is written.
const ON_EVERY_DAY := true

var _map: CityMap
var _events: EventManager
var _route: TutorialRoute = null
var _armed := true
var _pressed := 0.0

func _init(map: CityMap, events: EventManager) -> void:
	_map = map
	_events = events

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.TURN_BACK

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_route = route
	_armed = true
	_pressed = 0.0

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	if not ON_EVERY_DAY and _route == null:
		return false
	if not _barred_ahead(frame):
		_pressed = 0.0
		_armed = true
		return false
	_pressed += frame.delta()
	return _armed and _pressed >= PRESS_SECONDS

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false

func _barred_ahead(frame: HintFrame) -> bool:
	var step := _step_along(frame.heading())
	if step == Vector2i.ZERO:
		return false
	var ahead := _rect_ahead(frame.position(), step)
	if _closed_under(ahead):
		return true
	var body := _events.body_on(ahead)
	return body != null and _closes_its_street(_map.world_to_tile(body.body_position()))

## The rectangle in front of her body along `step`: `DEPTH` deep, her radius to each side.
static func _rect_ahead(at: Vector2, step: Vector2i) -> Rect2:
	var half := Tuning.PLAYER_BODY_RADIUS
	if step.x != 0:
		var x := at.x if step.x > 0 else at.x - DEPTH
		return Rect2(x, at.y - half, DEPTH, half * 2.0)
	var y := at.y if step.y > 0 else at.y - DEPTH
	return Rect2(at.x - half, y, half * 2.0, DEPTH)

func _closed_under(rect: Rect2) -> bool:
	var first := _map.world_to_tile(rect.position)
	var last := _map.world_to_tile(rect.end - Vector2.ONE * 0.01)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			if _map.is_closed(Vector2i(x, y)):
				return true
	return false

## Whether a body standing on `tile` closes its street to her.
func _closes_its_street(tile: Vector2i) -> bool:
	if _map.is_barred_at(tile):
		return true
	var soft := _map.soft_sealed_tiles()
	if not soft.has(tile):
		return false
	var inward := _map.pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return false
	var far := tile - inward * (Tuning.STREET_WIDTH - Tuning.SIDEWALK_WIDTH)
	return soft.has(far)

## The tile step along `heading`'s larger axis, or zero for no heading.
static func _step_along(heading: Vector2) -> Vector2i:
	if heading.length() < 0.5:
		return Vector2i.ZERO
	if absf(heading.x) >= absf(heading.y):
		return Vector2i(int(signf(heading.x)), 0)
	return Vector2i(0, int(signf(heading.y)))
