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
## this bubble answers to never stands on the day's route tree either (a seal stands only on a
## street the walk does not run along, a closure never closes a street the walk touches), so on a
## later day the correct path is the route tree and being stopped by a barrier is the same event as
## on day 1. It asks once, for `PRESS_SECONDS` without a break, her own circle moved
## `SLACK` px along her heading's larger axis, or the pram's circle in front of her moved the same,
## is held by a barrier (`EventInstance.holds_off()`: the shape of a solid piece of its body, as it
## stops her), so a body standing to her side, or further along the street than that, does not ask.
## The barrier is a closed tile (`CityMap.is_closed()`) under the rectangle `DEPTH` deep in front
## of her body, or a live solid body on a tile that closes its street: a hard seal or a region wall
## (`CityMap.is_barred_at()`), or a soft seal whose far sidewalk is soft-sealed too (a pair thinned
## to one body leaves the far sidewalk open, which is the cross-the-street bubble's case). A body
## on a street held for the catalogue only (a café, a district door's hut), or one that does not
## hold her, is no barrier, and does not hide one behind it: every body on the stretch is asked.
## A region wall across an alley is no street segment and answers nothing (`CityMap.is_barred_at()`).
## Armed again once nothing presses her.
##
## **It carries a hooked arrow pointing back**, away from the barrier (inbox #1830 in jolly-llama), and
## asks only for a **head-on press**: she walks along the barrier's street toward it and stands
## `HEAD_ON_PIXELS` or more from its middle along that street (a head-on stop is 36 px or more). The
## barrier's tile lies in one street's corridor (`CityMap.corridor_offsets()`), which runs along one
## screen axis. Two places she can press from:
##
## - **On the barred street** (a seal a tile or two into a street): she stands on one side of the
##   barrier along that axis, so the arrow points from the barrier toward her side, down the street she
##   came by, never past the barrier into the shut stretch.
## - **In the junction box the street opens from** (every road closure and region wall: their barriers
##   stand on the street's first tile row, against the box): the arrow points back along the arm she
##   came into the box by, remembered from where she has been (the last street tile she stood on
##   before the box). It is a way she can walk back out, which the street's other arm, across the
##   junction, is not.
##
## The arrow is read from where she stands and has been, never from the way she faces, so it stays when
## she turns round. A press from the side (across the street into a body on its sidewalk, sliding along
## it, or grazing the end of a long body as she passes) has no side to point away from, since where she
## stands along the body says only which half of it she touched: it asks nothing. A box she was never
## on a street before (no arm) asks nothing. A bubble that is up comes down when its arrow stops being
## true (`is_over()`): a seal that stands a tile or two past a junction's box ends its bubble as she
## turns back into the box, where the way she came by is now toward the barrier, and an arrow from the
## box ends as she walks off along an arm that is not the barred street.
##
## *Proposed, not asked for*, each open to the player's overturn: the press (a poster's tear's own
## numbers, so pushing against a thing means one thing in the game), its holding on every day, the
## head-on rule, the arm remembered for a press from the box (the alternatives: no arrow at a closure,
## or no bubble there), and the direction's source and the bubble's early end.

## How long, in seconds, a barrier must be pressed against, without a break, before the bubble asks.
const PRESS_SECONDS := PosterWalls.PRESS_TO_TEAR
## How far in front of her position, in pixels, the barrier is looked for: where the pram's body
## stops her from a thing's face, and a few pixels past it.
const DEPTH := PosterWalls.PRESS_REACH
## How far, in pixels, past where she stands her circles are tried against a body.
const SLACK := PosterWalls.PRESS_REACH - (Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS)
## How far, in pixels, along its street she must stand from the barrier's middle for the press to be
## head-on and for that to be her side of it: a body stops her 36 px or more from its middle head-on
## (a closed tile, 38), while a press that grazes the end of a long body, or slides along it, is
## nearer, and the way back would be the half of the body she touched and flip with every pixel. Less
## than any head-on stop.
const HEAD_ON_PIXELS := 28.0
## A tile no barrier is ever on: none pressed against yet.
const NO_TILE := Vector2i(-1000000, -1000000)

var _map: CityMap
var _events: EventManager
var _armed := true
var _pressed := 0.0
## The pictures of the body she is against, empty for a closure or for none.
var _subject: Array[StringName] = []
## The barrier she was last pressed against: its tile and where it stands, and where she stands now.
var _barrier_tile := NO_TILE
var _barrier_at := Vector2.ZERO
var _her := Vector2.ZERO
## The way back as of the first tick of her press: the side of the barrier she came by.
var _side_at_press := Vector2i.ZERO
## Where she stood last tick, and the way out of the junction box she is in by the arm she came
## into it by: zero until she has gone from a street into a box.
var _tile_before := NO_TILE
var _arm := Vector2i.ZERO

func _init(map: CityMap, events: EventManager) -> void:
	_map = map
	_events = events

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.TURN_BACK

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_armed = true
	_pressed = 0.0
	_subject = []
	_barrier_tile = NO_TILE
	_side_at_press = Vector2i.ZERO
	_tile_before = NO_TILE
	_arm = Vector2i.ZERO

## The body she is against, as its row's silhouette: empty at a road closure, whose barrier is the fixed picture
## (`HintPictures`), and never a body that closes nothing.
##
## Overrides HintWatcher.subject.
func subject() -> Array[StringName]:
	return _subject

## The way back, on the screen: along the barred street away from the barrier, on the side of it she
## stands on, when she is on that street; the arm she came into the box by, when she is in a junction
## box; zero for a barrier in no street's corridor alone (a junction box, an alley), for her nearer the
## barrier's middle than a head-on stop, and for anywhere else.
##
## Overrides HintWatcher.direction.
func direction() -> Vector2i:
	var along := _street_axis(_barrier_tile)
	if along == Vector2i.ZERO:
		return Vector2i.ZERO
	var apart := _apart(along)
	if absf(apart) < HEAD_ON_PIXELS:
		return Vector2i.ZERO
	var tile := _map.world_to_tile(_her)
	if _on_the_barred_street(tile):
		return along * int(signf(apart))
	if _in_a_box(tile):
		return _arm
	return Vector2i.ZERO

## Whether its arrow has stopped being true: no way back, or not the side she was pressed against it
## on (a soft seal she walks round, or the box she turned back into from a seal, where the way she
## came by is now toward the barrier).
##
## Overrides HintWatcher.is_over.
func is_over(_frame: HintFrame) -> bool:
	return direction() == Vector2i.ZERO or direction() != _side_at_press

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	_her = frame.position()
	_remember_the_arm()
	if not (_pressed_into_a_barrier(frame) and _head_on(_step_along(frame.heading()))):
		_pressed = 0.0
		_armed = true
		return false
	if _pressed == 0.0:
		_side_at_press = direction()
	_pressed += frame.delta()
	return _armed and _pressed >= PRESS_SECONDS

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false

func _pressed_into_a_barrier(frame: HintFrame) -> bool:
	var step := _step_along(frame.heading())
	if step == Vector2i.ZERO:
		return false
	var at := frame.position()
	var ahead := _rect_ahead(at, step)
	var closed := _closed_tile_under(ahead)
	if closed != NO_TILE:
		_subject = []
		_stand_barrier(closed, _map.tile_to_world(closed))
		return true
	var along := Vector2(step)
	for body in _events.bodies_on(ahead):
		var tile := _map.world_to_tile(body.body_position())
		if not _closes_its_street(tile):
			continue
		if body.holds_off(at + along * SLACK, Tuning.PLAYER_BODY_RADIUS) \
				or body.holds_off(at + along * (Tuning.PLAYER_BODY_RADIUS + SLACK),
				Stroller.PRAM_BODY_RADIUS):
			_subject = body.silhouette()
			_stand_barrier(tile, body.body_position())
			return true
	return false

## Whether the press into the barrier is head-on: she has a way back, and walks toward the barrier
## along its street.
func _head_on(step: Vector2i) -> bool:
	var along := _street_axis(_barrier_tile)
	return direction() != Vector2i.ZERO and along != Vector2i.ZERO \
			and step == -along * int(signf(_apart(along)))

## How far, in pixels along `along`, she stands from the barrier's middle (negative on its low side).
func _apart(along: Vector2i) -> float:
	return (_her - _barrier_at).x if along.x != 0 else (_her - _barrier_at).y

## Keeps the arm she came into a junction box by: the tile she stood on before the box, when she has
## just gone from a street tile into the box, is on that arm.
func _remember_the_arm() -> void:
	var tile := _map.world_to_tile(_her)
	var before := _tile_before
	_tile_before = tile
	if before == NO_TILE or not _in_a_box(tile) or tile == before:
		return
	var along := _street_axis(before)
	if along == Vector2i.ZERO:
		return
	var gap := (before - tile).x if along.x != 0 else (before - tile).y
	if gap != 0:
		_arm = along * int(signf(float(gap)))

## Whether `tile` is in both corridors: a junction box.
func _in_a_box(tile: Vector2i) -> bool:
	var offsets := _map.corridor_offsets(tile)
	return offsets.x >= 0 and offsets.y >= 0

func _stand_barrier(tile: Vector2i, at: Vector2) -> void:
	_barrier_tile = tile
	_barrier_at = at

## The way the street whose corridor holds `tile` alone runs on the screen, as a unit step: right
## for a street running across the screen, down for one running up it; zero for a tile in both
## corridors (a junction box), in neither, or no tile.
func _street_axis(tile: Vector2i) -> Vector2i:
	if tile == NO_TILE:
		return Vector2i.ZERO
	var offsets := _map.corridor_offsets(tile)
	if offsets.x >= 0 and offsets.y < 0:
		return Vector2i.DOWN
	if offsets.y >= 0 and offsets.x < 0:
		return Vector2i.RIGHT
	return Vector2i.ZERO

## Whether `tile` is in the one street's corridor the barrier shuts, and no other.
func _on_the_barred_street(tile: Vector2i) -> bool:
	var along := _street_axis(_barrier_tile)
	if along == Vector2i.ZERO or _street_axis(tile) != along:
		return false
	var barred := _map.corridor_offsets(_barrier_tile)
	var here := _map.corridor_offsets(tile)
	if along.x != 0:
		return tile.y - here.y == _barrier_tile.y - barred.y
	return tile.x - here.x == _barrier_tile.x - barred.x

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
