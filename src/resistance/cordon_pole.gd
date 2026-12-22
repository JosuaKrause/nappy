class_name CordonPole
extends Node2D
## One pole of day 12's barrier (`ParkCordon`), which the tape is strung on. **He drops it as he walks** (inbox
## #2592: "he can just drop the poles as he walks"): it leaves his hand a little before its place, keeps his way
## and his pace, and lands on its foot as he comes by. A picture and nothing else: the tape beside it is what is
## solid, from the tick its stretch is closed.
##
## Its own node in the city's y-sorted entity layer at the place it stands on, in the air as well, so it sorts
## against her as it will when it stands.

const POLE := &"closures/cordon_post"
## How far above its foot the tape is fastened (`cordon_post.svg`, where `cordon_tape_across.svg` runs), and
## where his hand holds it.
const HOUSING := 15.3
const GRIP := 9.4
## How far above the ground its foot is in his hand, and how high it bounces once where it lands.
const _LIFTED := 7.0
const _BOUNCE := 0.8
const _BOUNCES_FOR := 0.1

var _atlas: AtlasLibrary = null
## Where its foot left his hand, from its place, how long it falls and how long it has.
var _from := Vector2.ZERO
var _falls_for := 0.0
var _fallen := INF

## Hands this the atlas library its picture is read from, once, before it enters the tree.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	_atlas.acquire(&"street_kit")
	set_process(_is_falling())

func _exit_tree() -> void:
	_atlas.release(&"street_kit")

## Lets it go from a hand at `hand`, in the world, to land in `seconds`. Without this it stands from the start.
func fall_from(hand: Vector2, seconds: float) -> void:
	_from = hand + Vector2(0.0, GRIP + _LIFTED) - position
	_falls_for = maxf(seconds, 0.001)
	_fallen = 0.0
	set_process(true)

## Whether it is still on its way to its place, the bounce at the end of it included.
func _is_falling() -> bool:
	return _fallen < _falls_for + _BOUNCES_FOR

## Where the tape is fastened to it in this frame, in the world.
func fastening() -> Vector2:
	return position + _foot() - Vector2(0.0, HOUSING)

## Takes its fall `seconds` on: each frame's own step while it is on its way.
func fall_on(seconds: float) -> void:
	_fallen += seconds
	queue_redraw()
	set_process(_is_falling())

func _process(delta: float) -> void:
	fall_on(delta)

## Where its foot is, from its place: along his way at an even pace, and down as anything falls.
func _foot() -> Vector2:
	if not _is_falling():
		return Vector2.ZERO
	if _fallen >= _falls_for:
		return Vector2(0.0, -_BOUNCE * sin(PI * (_fallen - _falls_for) / _BOUNCES_FOR))
	var share := _fallen / _falls_for
	return _from * (1.0 - share) - Vector2(0.0, _LIFTED * (1.0 - share * share))

func _draw() -> void:
	Sprites.draw_standing(self, _atlas.region(POLE), _foot())
