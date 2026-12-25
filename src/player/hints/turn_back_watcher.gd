class_name TurnBackWatcher
extends HintWatcher
## **Turn back**: she has pressed into a barrier that closes its street, so the way on is shut and
## the only answer is to go back (day 2's dead end; curly-moose #819, "a hint to turn around").
## It waits for her to be pressed against the barrier rather than near it: a barrier this bubble
## answers to never stands on the day's walk (a seal stands only on a street the walk does not run
## along, a closure never closes a street the walk touches, and a day-1 mouth's seal stands clear of
## the route's junction box), so being stopped by one is the same event at every mouth, and no tile
## of the walk asks *(speckled-elk #1811: "it basically tells the player they are going the wrong
## way even though they are still on the correct path")*.
##
## **The press** applies on every day, whether or not the walk has a tutorial route: a barrier
## this bubble answers to never stands on the day's route tree either, so on a later day the correct
## path is the route tree and being stopped by a barrier is the same event as on day 1. It asks once,
## for `PRESS_SECONDS` without a break, her own circle moved `SLACK` px along her heading's larger
## axis, or the pram's circle in front of her moved the same, is held by a barrier
## (`EventInstance.holds_off()`: the shape of a solid piece of its body, as it stops her), so a body
## standing to her side, or further along the street than that, does not ask. The barrier is a
## closed tile (`CityMap.is_closed()`) under the rectangle `DEPTH` deep in front of her body, or a live
## solid body that shuts its street (`ShutStreets.shuts_its_street()`). A body on a street held
## for the catalogue only (a café, a district door's hut), or one that does not hold her, is no
## barrier, and does not hide one behind it: every body on the stretch is asked. Armed again once
## nothing presses her.
##
## **The bubble goes up at every press, with a U-turn arrow pointing back only where one is true**
## (inbox #1830 in jolly-llama: a reversing arrow in the direction she should return to, other arrows
## only where they give a sensible direction; curly-moose #819: turn around at a dead end or where both
## sidewalks are blocked). The arrow is the way `WayBack` answers for the barrier she is pressed
## against, and goes only on a **head-on press**: she walks along the barrier's street toward it and
## stands `HEAD_ON_PIXELS` or more from its middle along that street (a head-on stop is 36 px or
## more). A press from the side (across the street into a body on its sidewalk, sliding along it, or
## grazing the end of a long body as she passes) has no side of the barrier she came by, since where
## she stands along the body says only which half of it she touched; and where `WayBack` answers none
## (a barrier on no street, the fenced park's ground, a box she came into out of a shut street, a box
## whose other streets are all shut) no direction is true. In each of those the bubble stands with the
## barrier's picture and no arrow. The arrow, or its absence, is decided on the tick a press completes: the
## tick the bubble goes up, and again for a press into a barrier while that bubble stands, whose way the bubble
## then takes (`stands_again()`; `way()` states the press asked last, `is_over()` judges the press that stands).
## The watcher hands `WayBack` her tile on every tick and keeps no memory of where she has been but the
## point the press asked at.
##
## The arrow is read from the world, never from the way she faces, so it stays when she turns round
## to face the way back. **The bubble is obsolete once she walks away** (`is_obsolete()`): she is no longer
## pressed into the barrier and has moved `WALKED_AWAY_PIXELS` from where she was pressed, in any direction,
## so a turn-back bubble never stands past its second while she walks anywhere but at the barrier, toward
## the route or the park included, from a junction box across the box or along its arm too, and stands
## while she is held against it, turned round or not (inbox #1860 in speckled-ibis). Its arrow comes off
## when it stops being true (`is_over()`): no way back, or not the way it was when the press began, which
## is every case of her leaving the place the answer was given for (a seal's bubble as she turns back
## into the box, a closure's as she walks out of the box by any street). A bubble with no arrow is
## obsolete when she walks away, and otherwise stands its time.
##
## *Proposed, not asked for*, each open to the player's overturn: the press (a poster's tear's own
## numbers, so pushing against a thing means one thing in the game), its holding on every day, the
## head-on rule, the direction's source and the bubble's early end, which `HintWatch` gives the show back
## for when the bubble has stood less than a second.

## How long, in seconds, a barrier must be pressed against, without a break, before the bubble asks.
const PRESS_SECONDS := PosterWalls.PRESS_TO_TEAR
## How far in front of her position, in pixels, the barrier is looked for: where the pram's body
## stops her from a thing's face, and a few pixels past it.
const DEPTH := PosterWalls.PRESS_REACH
## How far, in pixels, past where she stands her circles are tried against a body.
const SLACK := PosterWalls.PRESS_REACH - (Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS)
## How far, in pixels, along its street she must stand from the barrier's middle for the press to be
## head-on: a body stops her 36 px or more from its middle head-on (a closed tile, 38), while a press
## that grazes the end of a long body, or slides along it, is nearer, and which half of the body she
## touched would flip with every pixel. Less than any head-on stop.
const HEAD_ON_PIXELS := 28.0
## How far, in pixels, she must have moved from where the press began, in any direction, once she is no
## longer pressed into the barrier, for the bubble to be over: a quarter of a tile, a step she cannot make
## without walking away.
const WALKED_AWAY_PIXELS := 8.0
## A tile no barrier is ever on: none pressed against yet.
const NO_TILE := Vector2i(-1000000, -1000000)

var _map: CityMap
var _events: EventManager
var _way: WayBack
var _streets: ShutStreets
var _armed := true
var _pressed := 0.0
## The pictures of the body or the park's fence she is against, empty for a closed street or for none.
var _subject := ThoughtPicture.new()
## The barrier she was last pressed against: its tile and where it stands, and where she stands now.
var _barrier_tile := NO_TILE
var _barrier_at := Vector2.ZERO
var _her := Vector2.ZERO
## The way back as of the press asked last (the candidate `way()` states), and as of the press the cloud
## standing now carries (`shown()`, `stands_again()`), which `is_over()` judges.
var _way_at_press := Vector2i.ZERO
var _way_standing := Vector2i.ZERO
## Where she stood the tick the bubble went up, whether a press has asked yet, and whether she is
## pressed into a barrier this tick.
var _press_at := Vector2.ZERO
var _has_press := false
var _held := false

func _init(map: CityMap, events: EventManager, way: WayBack, streets: ShutStreets) -> void:
	_map = map
	_events = events
	_way = way
	_streets = streets

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.TURN_BACK

## Overrides HintWatcher.pre_empts.
func pre_empts() -> bool:
	return true

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_armed = true
	_pressed = 0.0
	_subject = ThoughtPicture.new()
	_barrier_tile = NO_TILE
	_way_at_press = Vector2i.ZERO
	_way_standing = Vector2i.ZERO
	_has_press = false
	_held = false
	_way.begin_walk()

## The body she is against, as its row's silhouette, or the shut park's fence (`HintPictures.the_parks_fence()`): empty at a closed
## street, whose barriers are the fixed picture (`HintPictures`), and never a body that closes nothing.
##
## Overrides HintWatcher.subject.
func subject() -> ThoughtPicture:
	return _subject

## The way back, on the screen, for the barrier she was last pressed against (`WayBack.from()`); none
## for a press that had no true arrow when it began. The candidate: the press asked last, which is the
## cloud's own once it stands (`shown()`, `stands_again()`).
##
## Overrides HintWatcher.way.
func way() -> ThoughtWay:
	return ThoughtWay.back(_way_back_now(_way_at_press))

## Whether the arrow of the press that stands has stopped being true: no way back, or not the way it was when
## that press began. A press that began with no arrow has none to lose.
##
## Overrides HintWatcher.is_over.
func is_over(_frame: HintFrame) -> bool:
	return _way_back_now(_way_standing) != _way_standing

## Whether she has walked away, `WALKED_AWAY_PIXELS` from where she was pressed with nothing pressing her
## into the barrier now (read by `asks()`, which `HintWatch` runs every tick before this): she already
## does what the bubble asks.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	return _has_press and not _held and frame.position().distance_to(_press_at) >= WALKED_AWAY_PIXELS

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	_her = frame.position()
	_way.walked(_map.world_to_tile(_her))
	_held = _pressed_into_a_barrier(frame)
	if not _held:
		_pressed = 0.0
		_armed = true
		return false
	_pressed += frame.delta()
	if not _armed or _pressed < PRESS_SECONDS:
		return false
	var step := _step_along(frame.heading())
	_way_at_press = _way_back_head_on(step)
	_press_at = _her
	_has_press = true
	return true

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false
	_way_standing = _way_at_press

## A second press while the cloud stands is the press the cloud carries from then on, as the first was.
##
## Overrides HintWatcher.stands_again.
func stands_again() -> bool:
	_way_standing = _way_at_press
	return true

func _pressed_into_a_barrier(frame: HintFrame) -> bool:
	var step := _step_along(frame.heading())
	if step == Vector2i.ZERO:
		return false
	var at := frame.position()
	var ahead := _rect_ahead(at, step)
	var closed := _closed_tile_under(ahead)
	if closed != NO_TILE:
		_subject = HintPictures.the_parks_fence() if _map.is_in_the_fenced_park(closed) else ThoughtPicture.new()
		_stand_barrier(closed, _map.tile_to_world(closed))
		return true
	var along := Vector2(step)
	for body in _events.bodies_on(ahead):
		var tile := _map.world_to_tile(body.body_position())
		if not _streets.shuts_its_street(tile):
			continue
		if body.holds_off(at + along * SLACK, Tuning.PLAYER_BODY_RADIUS) \
				or body.holds_off(at + along * (Tuning.PLAYER_BODY_RADIUS + SLACK),
				Stroller.PRAM_BODY_RADIUS):
			_subject = EventPictures.overlaid(body.silhouette())
			_stand_barrier(tile, body.body_position())
			return true
	return false

## The way back, on the screen, for the barrier she was last pressed against as the map gives it now; zero
## where the press `pressed` was one that had no true arrow when it began.
func _way_back_now(pressed: Vector2i) -> Vector2i:
	if _barrier_tile == NO_TILE or pressed == Vector2i.ZERO:
		return Vector2i.ZERO
	return _way.from(_barrier_tile)

## The way back for the press into the barrier when the press is head-on: she walks toward the barrier
## along its street, from `HEAD_ON_PIXELS` or more of it. Zero for a press that is not, and where
## `WayBack` answers none.
func _way_back_head_on(step: Vector2i) -> Vector2i:
	var along := _way.runs_along(_barrier_tile)
	if along == Vector2i.ZERO:
		return Vector2i.ZERO
	var apart := (_her - _barrier_at).x if along.x != 0 else (_her - _barrier_at).y
	if absf(apart) < HEAD_ON_PIXELS or step != -along * int(signf(apart)):
		return Vector2i.ZERO
	return _way.from(_barrier_tile)

func _stand_barrier(tile: Vector2i, at: Vector2) -> void:
	_barrier_tile = tile
	_barrier_at = at

## The rectangle in front of her body along `step`: `DEPTH` deep, her radius to each side.
static func _rect_ahead(at: Vector2, step: Vector2i) -> Rect2:
	var half := Tuning.PLAYER_BODY_RADIUS
	if step.x != 0:
		var x := at.x if step.x > 0 else at.x - DEPTH
		return Rect2(x, at.y - half, DEPTH, half * 2.0)
	var y := at.y if step.y > 0 else at.y - DEPTH
	return Rect2(at.x - half, y, half * 2.0, DEPTH)

## The first closed tile under `rect`, or `NO_TILE`.
func _closed_tile_under(rect: Rect2) -> Vector2i:
	var first := _map.world_to_tile(rect.position)
	var last := _map.world_to_tile(rect.end - Vector2.ONE * 0.01)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			if _map.is_closed(Vector2i(x, y)):
				return Vector2i(x, y)
	return NO_TILE

## The tile step along `heading`'s larger axis, or zero for no heading.
static func _step_along(heading: Vector2) -> Vector2i:
	if heading.length() < 0.5:
		return Vector2i.ZERO
	if absf(heading.x) >= absf(heading.y):
		return Vector2i(int(signf(heading.x)), 0)
	return Vector2i(0, int(signf(heading.y)))
