class_name FountainWater
extends Node2D
## **The water of a fountain in a park**, over the still picture of its stone: `ParkThings.WATER_FRAMES` pictures that go round,
## each standing for `ParkThings.PICTURE_SECONDS`. It runs only while the fountain is near the view (`run_near()`), and it is drawn
## again only when its picture changes, so a fountain far away costs nothing and one in view a drawing every seventh frame.

var _atlas: AtlasLibrary
var _drawer: SceneryDrawer
var _fountain: StringName
var _ran := 0.0
var _frame := 0
var _near := true

## The water of `fountain`, by its name in `ParkThings`.
func _init(atlas: AtlasLibrary, drawer: SceneryDrawer, fountain: StringName) -> void:
	_atlas = atlas
	_drawer = drawer
	_fountain = fountain
	name = "Water"

func run_near(near: bool) -> void:
	_near = near
	set_process(near)
	if not near:
		RenderingServer.canvas_item_clear(get_canvas_item())
	queue_redraw()

func _process(delta: float) -> void:
	# A frame's delta can be below zero (the godot skill, "Physics and drawing"), and `fmod` and `%` keep the sign, which would
	# ask for a picture before the first: the clock only ever runs on.
	_ran = fmod(_ran + maxf(delta, 0.0), ParkThings.PICTURE_SECONDS * ParkThings.WATER_FRAMES)
	var frame := int(_ran / ParkThings.PICTURE_SECONDS) % ParkThings.WATER_FRAMES
	if frame != _frame:
		_frame = frame
		queue_redraw()

func _draw() -> void:
	if not _near:
		return
	var region := ParkThings.water(_fountain, _frame)
	var picture := _atlas.region(region)
	_drawer.draw(self, picture, Rect2(-ParkThings.ground(region), picture.get_size()), Rect2())
