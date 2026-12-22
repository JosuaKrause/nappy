class_name ParkLeaver
extends Node2D
## **One of a park's people walking out of day 12's park ahead of the cordon's tape**
## (`ParkCordon`): somebody at rest there (`ParkFigure`) got up and on its way. A grown-up is drawn as the
## crowd's walkers are (`WalkerFigure`, stepping between two ticks as they do) in their own coat, so
## whoever sat on the bench walks away as one of the city's ordinary people; a child is the child who
## played (`ParkPersonLook`), up on their feet and walking by the ground they cover.
##
## **A figure, not an event and not a crowd agent**: no body, no field, no noise, moved by the
## cordon rather than by anything of its own.

## The radius of the shadow under a grown-up and under a child while shadows are drawn as polygons
## (`--polygon-shadows`).
const SHADOW := 6.5
const CHILD_SHADOW := 4.5

var _atlas: AtlasLibrary = null
## Who got up.
var _look: ParkPersonLook = null
var _coat := Color.WHITE
## What lays a child's pictures on the canvas.
var _drawer := SceneryDrawer.new()
var _heading := Vector2.DOWN
var _sector := EightDirection.nearest(Vector2.DOWN)
var _travelled := 0.0
## A grown-up as drawn, and how far into their walk they are.
var _figure := WalkerFigure.new()
var _moving := false
## The shadow (`GroundShadow`), or null while the library draws shadows as polygons.
var _shadow: GroundShadow = null

## Dresses the walker before it is added: drawn from `library` as `look`, one of the park's people, in
## `coat`.
func dress(library: AtlasLibrary, look: ParkPersonLook, coat: Color) -> void:
	_atlas = library
	_look = look
	_coat = coat

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	_atlas.acquire(ParkFigure.CROWD_ATLAS)

func _exit_tree() -> void:
	_atlas.release(ParkFigure.CROWD_ATLAS)

func _ready() -> void:
	# Moved on the physics tick by the cordon, so drawn interpolated between two ticks as she is.
	# Placed before it is added, so drawn from where it stands rather than gliding in.
	reset_physics_interpolation()
	_figure.take_walk(hash(position))
	_shadow = GroundShadow.under(self, _atlas)
	_cast_shadow()

## This frame's walk: the way it faces and how far it moved.
func walk(heading: Vector2, moved: float) -> void:
	var was_moving := _moving
	_moving = moved > 0.01
	if _moving:
		_heading = heading
		_travelled += moved
		_figure.cover(heading.normalized() * moved)
	var sector := EightDirection.update(_sector, _heading)
	if _moving or was_moving or sector != _sector:
		_sector = sector
		# A grown-up on the way is left to `_process()`, or each tick would be drawn twice.
		if not _steps_between_ticks():
			queue_redraw()
			_cast_shadow()

## **A grown-up who walks is drawn anew in every drawn frame**, in the picture of the step that belongs
## where the engine draws them now, as the crowd's walkers are (`CrowdAgent._process()`).
func _process(_delta: float) -> void:
	if not _steps_between_ticks():
		return
	_figure.show_between_ticks(Engine.get_physics_interpolation_fraction()
			if is_physics_interpolated_and_enabled() else 1.0)
	queue_redraw()
	_cast_shadow()

func _steps_between_ticks() -> bool:
	return _moving and not _is_a_child()

## The long shadow of whoever is drawn, in the same step.
func _cast_shadow() -> void:
	if _shadow == null:
		return
	if _is_a_child():
		_look.cast_on_foot(_shadow, _sector, _frame())
	else:
		_figure.cast_on(_shadow, _sector, _frame())

## The frame they are drawn at: their walk's own while they move.
func _frame() -> int:
	if _is_a_child():
		return ParkPersonLook.walking_frame(_travelled) if _moving else ParkPersonLook.STANDING_FRAME
	return _figure.walking_frame() if _moving else WalkerFigure.STANDING

func _is_a_child() -> bool:
	return _look.kind() == ParkPeople.Pose.CHILD

func _shape() -> GroundShape:
	return GroundShape.point(CHILD_SHADOW if _is_a_child() else SHADOW)

func _draw() -> void:
	if _shadow == null:
		draw_colored_polygon(_shape().shadow_outline(Vector2.ZERO), Palette.SHADOW)
	if _is_a_child():
		_look.draw_on_foot(self, _drawer, _atlas.region, _sector, _frame(), _coat)
		return
	_figure.draw_on(self, _atlas.region, _sector, _frame(), _coat)
