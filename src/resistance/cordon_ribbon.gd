class_name CordonRibbon
extends Node2D
## The barrier's tape while it is still loose (`CordonStringer`): from a pole to the hand of the officer who
## walks on with it, or to a pole whose stretch is not closed yet. **A picture that stops nobody**: a closed
## stretch is `CordonTape`, taut and solid.
##
## **So it never looks like a wall to somebody who can walk through it.** Where anyone is about to cross, it sinks
## to the ground between its two ends and they step over it, and it comes up again behind them.
##
## It is laid out anew in every drawn frame, since the hand it runs to is drawn between two ticks.

## How far it hangs through while he pulls it, in px, and how long it takes to sink to the ground, to come up
## and to run out from its pole or back to it, in seconds.
const _SAG := 1.5
const _SINKS_FOR := 0.15
const _RUNS_OUT_FOR := 0.12
## How long it takes to be handed across the open gap along the ground.
const _HANDED_ACROSS_FOR := 0.3
## How long a piece of it is drawn straight, in px: a whole share of the pictures' 32.
const _PIECE := 4.0
const _REPEATS := 32.0
## How steeply an end comes down to the ground, in px down for a px along.
const _STEEP := 2.2
## The part of each picture the tape itself is in: across the screen the rows above the line on the ground.
const _ACROSS_IS := Vector2(0.0, 9.0)
const _ACROSS_MIDDLE := 6.7
const _ALONG_IS := Vector2(0.0, 6.0)
const _ALONG_MIDDLE := 3.0
## How far before or behind what stands at the same height on the screen it is drawn, in px of the sort.
const _A_HAIR := 0.05
## How much farther back it is drawn on the ground: the pram's front wheels are over the line while she herself has
## still to come to it, and it lies under them too.
const _UNDER_THE_WHEELS := ParkCordon.HER_REACH

var _atlas: AtlasLibrary = null
var _from: CordonPole = null
var _to_pole: CordonPole = null
var _to_hand: CordonOfficer = null
## Whether somebody is about to cross it, how far it has sunk, 0 to 1, and how far it has run out.
var _is_crossed := false
var _is_across := true
var _sunk := 0.0
var _out := 0.0
var _runs := false
## Whether it lies across the open gap.
var _lies := false

## Hands this the atlas library its pictures are read from, once, before it enters the tree.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	_atlas.acquire(&"street_kit")
	# It goes where the drawn frame has its ends, with nothing of its own to be drawn between two ticks.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false

func _exit_tree() -> void:
	_atlas.release(&"street_kit")

## Runs from `pole` to the hand of `officer` along a stretch that goes across the screen (`is_across`) or up it, on the
## ground where it `is_crossed`.
func run_to_hand(pole: CordonPole, officer: CordonOfficer, is_across: bool, is_crossed: bool) -> void:
	_run(pole, is_crossed)
	_is_across = is_across
	_to_hand = officer
	_to_pole = null

## Runs from `pole` to `other`, whole at once, since he has pulled it there.
func run_to_pole(pole: CordonPole, other: CordonPole, is_crossed: bool) -> void:
	_run(pole, is_crossed)
	_to_pole = other
	_to_hand = null
	_out = 1.0

## Lies on the ground from `pole` to `other`, across the open gap, once it has been handed over.
func lie_across(pole: CordonPole, other: CordonPole) -> void:
	if not _lies:
		_out = 0.0
	_run(pole, true)
	_sunk = 1.0
	_to_pole = other
	_to_hand = null
	_lies = true

func _run(pole: CordonPole, is_crossed: bool) -> void:
	_lies = false
	_from = pole
	_is_crossed = is_crossed
	_runs = true

## Takes it in: back to its pole where it ran to a hand, and gone at once where `CordonTape` takes its place.
func take_in() -> void:
	_runs = false
	_lies = false
	if _to_pole:
		_out = 0.0

## Whether it runs from `pole` now.
func runs_from(pole: CordonPole) -> bool:
	return _runs and _from == pole

## Hands over how far it has sunk to the tape that takes its place on the way.
func be_like(other: CordonRibbon) -> void:
	_sunk = other._sunk

func _process(delta: float) -> void:
	_out = move_toward(_out, 1.0 if _runs else 0.0, delta / (_HANDED_ACROSS_FOR if _lies else _RUNS_OUT_FOR))
	_sunk = move_toward(_sunk, 1.0 if _is_crossed else 0.0, delta / _SINKS_FOR)
	visible = _out > 0.0 and is_instance_valid(_from) and (is_instance_valid(_to_pole) or is_instance_valid(_to_hand))
	if visible:
		_sort()
		queue_redraw()

func _end() -> Vector2:
	var end := _to_pole.fastening() if _to_pole else _to_hand.tape_in_hand()
	return _from.fastening().lerp(end, _out)

static func _runs_across(way: Vector2) -> bool:
	return absf(way.x) >= absf(way.y)

## Where it sorts. Up in the air it is drawn over what stands on the far side of its line and under what stands
## on the near side, as a closed stretch is; what is carried behind an officer's back is drawn under him. On the
## ground it is under everybody's feet and under the pram's wheels.
func _sort() -> void:
	var from := _from.fastening()
	var end := _end()
	var ground := _from.position.y
	var ends_on := maxf(ground, _to_pole.position.y if _to_pole else ground)
	if _to_hand:
		if not _is_across:
			ends_on = maxf(ground, _to_hand.drawn_at().y)
		if _to_hand.hides_his_hand():
			ends_on = _to_hand.drawn_at().y - 2.0 * _A_HAIR
	if _sunk >= 0.5:
		ends_on = minf(ground, end.y + CordonPole.HOUSING) - _UNDER_THE_WHEELS
	position = Vector2(from.x, ends_on - _A_HAIR)

func _draw() -> void:
	var from := _from.fastening() - position
	var way := _end() - position - from
	var across := _runs_across(way)
	var length := absf(way.x if across else way.y)
	if length < 0.5:
		return
	var forward := signf(way.x if across else way.y)
	var texture := _atlas.region(CordonTape.TAPE_ACROSS if across else CordonTape.TAPE_ALONG)
	var is_at := _ACROSS_IS if across else _ALONG_IS
	var middle := _ACROSS_MIDDLE if across else _ALONG_MIDDLE
	var walked := 0.0
	while walked < length:
		var next := minf(walked + _PIECE, length)
		var a := from + way * (walked / length) + Vector2(0.0, _hangs(walked, length))
		var b := from + way * (next / length) + Vector2(0.0, _hangs(next, length))
		# The picture's own bands lie where they lie in a closed stretch from the same pole.
		var starts := fposmod(walked if forward > 0.0 else -next, _REPEATS)
		# Sinking to the ground, a piece near a pole may come down faster than the tape goes up the screen.
		var is_turned := forward < 0.0 if across else a.y > b.y
		var low := b if is_turned else a
		var high := a if is_turned else b
		var step := high - low
		if across:
			draw_set_transform_matrix(Transform2D(Vector2(1.0, step.y / step.x), Vector2.DOWN, low))
			draw_texture_rect_region(texture, Rect2(0.0, -middle, step.x, is_at.y),
					Rect2(starts, is_at.x, step.x, is_at.y))
		elif step.y > 0.01:
			draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(step.x / step.y, 1.0), low))
			draw_texture_rect_region(texture, Rect2(-middle, 0.0, is_at.y, step.y),
					Rect2(is_at.x, starts, is_at.y, step.y))
		walked = next
	draw_set_transform_matrix(Transform2D.IDENTITY)

## How far below the straight line between its ends it hangs, `along` px from its pole of `length`: a little
## while he pulls it, and as far as the ground between the two ends once it has sunk.
func _hangs(along: float, length: float) -> float:
	var share := along / length
	var pulled := 4.0 * share * (1.0 - share) * _SAG * (1.0 - _sunk)
	# An end still on its way across lies on the ground.
	var from_an_end := along if _lies and _out < 1.0 else minf(along, length - along)
	var down := minf(CordonPole.HOUSING, _STEEP * from_an_end)
	return pulled + down * _sunk
