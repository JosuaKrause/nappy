class_name CordonOfficer
extends Node2D
## One of day 12's cordon officers (`ParkCordon`), drawn as the policeman on foot
## (`art/events/policeman_*`, the sandy-ferret figure) in his standing posture, walking with a bob
## driven by the ground he covers, the way every moving thing is drawn
## (`docs/EVENTS.md`, "A moving thing has to look like it is moving"). Never his lunge: that is
## the chase, and these men chase nobody.
##
## **A figure, not an event.** He is not in the catalogue, carries no field, no caret and no
## badge, and is moved by `ParkCordon` rather than by anything of his own; `EventPictures.icon_for()`
## and the one-picture-per-row rule are about catalogue rows, which he is not.

const WAITING_BY_VIEW := {
	"front": "events/policeman_waiting_front",
	"back": "events/policeman_waiting_back",
	"side": "events/policeman_waiting_side",
	"front_diagonal": "events/policeman_waiting_front_diagonal",
	"back_diagonal": "events/policeman_waiting_back_diagonal",
}
## The bob: half a turn of a sine every this many pixels walked, this high — `EventInstance`'s own
## walking bob (`BOB_PER_PX`, `BOB_HEIGHT`).
const BOB_PER_PX := PI / 34.0
const BOB_HEIGHT := 2.5
## His contact shadow's radius.
const SHADOW := 7.0

var _heading := Vector2.DOWN
var _sector := EightDirection.nearest(Vector2.DOWN)
var _travelled := 0.0
var _moving := false

func _ready() -> void:
	# Moved on the physics tick by `ParkCordon` (the resistance's `tick()`), so he is drawn
	# interpolated between two ticks as she is, and walks as smoothly as she does. Placed before he
	# is added, so drawn from where he stands rather than gliding in from the origin.
	reset_physics_interpolation()
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		_shadow.cast(GroundShape.point(SHADOW).shadow_ovals(Vector2.ZERO))

## The baked atlas pages he is drawn from (`AtlasLibrary`): the city's, handed by the cordon that
## stands him up; an officer nobody handed one makes his own when he first enters the tree.
var _atlas: AtlasLibrary = null

## Hands this the atlas library its pictures are read from, once, before it enters the tree.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	_atlas.acquire(&"events")

## His contact shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the
## library draws shadows as polygons (`--polygon-shadows`) and he fills his own. On the ground
## under him, never lifted by his bob.
var _shadow: GroundShadow = null

func _exit_tree() -> void:
	_atlas.release(&"events")

## This frame's walk: the way he faces and how far he moved.
func walk(heading: Vector2, moved: float) -> void:
	var was_moving := _moving
	_moving = moved > 0.01
	if _moving:
		_heading = heading
		_travelled += moved
	var sector := EightDirection.update(_sector, _heading)
	if _moving or was_moving or sector != _sector:
		_sector = sector
		queue_redraw()

## The picture he is drawn with now. Kept for the tests.
func picture() -> String:
	return WAITING_BY_VIEW[EventPictures.EIGHT_VIEW_BY_SECTOR[_sector]]

func _draw() -> void:
	if _shadow == null:
		draw_colored_polygon(GroundShape.point(SHADOW).shadow_outline(Vector2.ZERO), Palette.SHADOW)
	var lift := absf(sin(_travelled * BOB_PER_PX)) * BOB_HEIGHT if _moving else 0.0
	Sprites.draw_standing(self, _atlas.region(StringName(picture())),
			Vector2(0.0, -lift), Vector2.ZERO, EightDirection.is_mirrored(_sector))
