class_name CordonOfficer
extends Node2D
## One of day 12's cordon officers (`ParkCordon`), drawn as the policeman on foot
## (`ModelledFigure.policeman()`): walking by the ground he covers while he walks and standing while he
## stands, over the long shadow of the same pose. Never his run or his lunge: those are the chase, and
## these men chase nobody.
##
## **A figure, not an event.** He is not in the catalogue, carries no field, no caret and no
## badge, and is moved by `ParkCordon` rather than by anything of his own; `EventPictures.icon_for()`
## and the one-picture-per-row rule are about catalogue rows, which he is not.

## The radius of the oval under him while the library draws shadows as polygons.
const SHADOW := 7.0

var _figure := ModelledFigure.policeman()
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
	_cast_shadow()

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

## His long shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the
## library draws shadows as polygons (`--polygon-shadows`) and he fills an oval of his own.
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
		_cast_shadow()
		queue_redraw()

## The picture he is drawn with now. Kept for the tests.
func picture() -> String:
	return _figure.picture(_pose(), _sector, _travelled)

func _pose() -> ModelledFigure.Pose:
	return ModelledFigure.Pose.WALKING if _moving else ModelledFigure.Pose.STANDING

func _cast_shadow() -> void:
	if _shadow == null:
		return
	_shadow.begin_cast()
	_figure.cast_on(_shadow, _pose(), _sector, _travelled)
	_shadow.end_cast()

func _draw() -> void:
	if _shadow == null:
		draw_colored_polygon(GroundShape.point(SHADOW).shadow_outline(Vector2.ZERO), Palette.SHADOW)
	Sprites.draw_standing(self, _atlas.region(StringName(picture())), _figure.foot(), Vector2.ZERO)
