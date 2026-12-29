class_name EventScenery
extends Node2D
## A partly animated picture's static vector spans and cropped moving details, in their source
## painter order (`EventSceneryParts`). The event keeps its simulation clock and cues; only these
## small moving layers change phase, so a swap redraws them and nothing else.
## A figure whose idle frame moves part of it (the busker's strumming arm, a poster crew's brush)
## stands one on its feet, over the shadow its owner draws, mirrored about its feet for a view that
## faces west.
## `EventManager` owns the events atlas page for its whole tree lifetime, including every scenery
## child and every streamed instance; a standalone fixture acquires that page around this node.

## The baked atlas pages the event's own look draws from (`AtlasLibrary`), handed in
## `draw_through()`.
var _atlas: AtlasLibrary
## What every layer of this scenery lays its pictures through (`SceneryDrawer`), handed in
## `draw_through()` and handed on to each layer it makes (`SceneryLayer.draw_through()`).
var _drawer: SceneryDrawer
var _moving_layers: Array[SceneryLayer] = []
var _static_layers: Array[SceneryLayer] = []
var _picture: String
## Whether the picture is drawn mirrored left to right about the feet, as `Sprites.draw_standing()`
## mirrors a figure about its feet.
var _mirrored := false
var _frame_b := false

func _ready() -> void:
	_build()

func _exit_tree() -> void:
	for layer in _moving_layers:
		layer.free()
	for layer in _static_layers:
		layer.free()
	_moving_layers.clear()
	_static_layers.clear()
	request_ready()

## Handed, by the drawer that builds this scenery for the look (`EventDrawer.scenery()`) and before
## it is configured, the atlas pages its pictures are cut from and what its layers lay them through.
func draw_through(atlas: AtlasLibrary, drawer: SceneryDrawer) -> void:
	_atlas = atlas
	_drawer = drawer

func configure(picture: String, mirrored := false) -> void:
	_picture = picture
	_mirrored = mirrored

func _build() -> void:
	var size := _atlas.region(_picture).get_size()
	var top_left := -Vector2(size.x * 0.5, size.y)
	var stem := _picture.get_file()
	for part: Array in EventSceneryParts.LAYERS[stem]:
		var region := "events/" + str(part[0])
		var moving: bool = part[5]
		var rect := Rect2(top_left + Vector2(part[1], part[2]), Vector2(part[3], part[4]))
		var layer := SceneryLayer.new()
		layer.draw_through(_drawer)
		layer.append(_atlas.region(region), rect, _atlas.region(region + "_b") if moving else null)
		# A texture cannot be flipped by its rectangle (the **godot** skill, "Physics and drawing").
		layer.scale.x = -1.0 if _mirrored else 1.0
		if moving:
			_moving_layers.append(layer)
		else:
			_static_layers.append(layer)
		add_child(layer)
	set_frame(_frame_b)

func set_frame(frame_b: bool) -> void:
	_frame_b = frame_b
	for layer in _moving_layers:
		layer.show_frame_b(frame_b)
