class_name ParkLeaver
extends Node2D
## **One of a park's people walking out of day 12's park ahead of the cordon's tape**
## (`ParkCordon`): the still figure (`ParkFigure`) got up and on its way. A grown-up is drawn as the
## crowd's own walker (`WalkerLook`'s five views, each in two gait frames) in their own coat, so
## whoever sat on the bench walks away as one of the city's ordinary people; a child, for whom the
## crowd has no picture, is their own still picture walking with a bob, the way the cordon's
## officers walk in their standing posture (`CordonOfficer`).
##
## **A figure, not an event and not a crowd agent**: no body, no field, no noise, moved by the
## cordon rather than by anything of its own.

## A child's bob: half a turn of a sine every this many pixels walked (the officers' own), this high.
const BOB_PER_PX := CordonOfficer.BOB_PER_PX
const BOB_HEIGHT := 1.5
## The radius of a grown-up's contact shadow and of a child's.
const SHADOW := 6.5
const CHILD_SHADOW := 4.5

var _atlas: AtlasLibrary = null
var _pose := ParkPeople.Pose.STANDING
var _coat := Color.WHITE
var _heading := Vector2.DOWN
var _sector := EightDirection.nearest(Vector2.DOWN)
var _travelled := 0.0
var _moving := false
## The contact shadow (`GroundShadow`), or null while the library draws shadows as polygons.
var _shadow: GroundShadow = null

## Dresses the walker before it is added: drawn from `library` as one of the park's people of
## `pose`, in `coat`.
func dress(library: AtlasLibrary, pose: ParkPeople.Pose, coat: Color) -> void:
	_atlas = library
	_pose = pose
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
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		_shadow.cast(_shape().shadow_ovals(Vector2.ZERO))

## This frame's walk: the way it faces and how far it moved.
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

## Whether a grown-up shows the second gait frame, feet passing: half of every stride while it
## walks, the crowd walker's own rate per pixel (`WalkerLook.GAIT_RATE`).
func _stepping() -> bool:
	return _moving and sin(_travelled * WalkerLook.GAIT_RATE * 2.0) > 0.0

func _shape() -> GroundShape:
	return GroundShape.point(CHILD_SHADOW if _pose == ParkPeople.Pose.CHILD else SHADOW)

func _draw() -> void:
	if _shadow == null:
		draw_colored_polygon(_shape().shadow_outline(Vector2.ZERO), Palette.SHADOW)
	if _pose == ParkPeople.Pose.CHILD:
		var lift := absf(sin(_travelled * BOB_PER_PX)) * BOB_HEIGHT if _moving else 0.0
		var flip := _heading.x < 0.0
		Sprites.draw_standing(self, _atlas.region(ParkPeople.body_of(_pose)), Vector2(0.0, -lift),
				Vector2.ZERO, flip, _coat)
		Sprites.draw_standing(self, _atlas.region(ParkPeople.trim_of(_pose)), Vector2(0.0, -lift),
				Vector2.ZERO, flip)
		return
	var view: String = WalkerLook.VIEW_BY_SECTOR[_sector]
	var stepping := _stepping()
	var bodies: Dictionary = WalkerLook.BODY_BY_VIEW_B if stepping else WalkerLook.BODY_BY_VIEW
	var trims: Dictionary = WalkerLook.TRIM_BY_VIEW_B if stepping else WalkerLook.TRIM_BY_VIEW
	var body: String = bodies[view]
	var trim: String = trims[view]
	var flip := EightDirection.is_mirrored(_sector)
	Sprites.draw_standing(self, _atlas.region(AgentLook.region_of(body)), Vector2.ZERO,
			Vector2.ZERO, flip, _coat)
	Sprites.draw_standing(self, _atlas.region(AgentLook.region_of(trim)), Vector2.ZERO,
			Vector2.ZERO, flip)
