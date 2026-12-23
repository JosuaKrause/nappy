class_name TrafficLightDrawer
extends RefCounted
## What a light at a main-road crossing draws itself through (`CrossingLight`: a signal head,
## `TrafficLight`, or a light for people on foot, `WalkLight`): `draw_head()` stands the light's
## picture, which carries its lit lamp. The city builds one over its atlas and hands it to every light
## it stands (`City._spawn_signal_heads()`); a light nobody handed one (a suite's) makes its own over
## its own atlas when it first enters the tree.
##
## The light decides which picture it shows, from its junction's signals and the way it is turned;
## this decides how a picture is laid on the ground. Kept apart so each is tested apart: a test hands
## a light a drawer that records what it is told to draw instead of drawing it, and checks which
## picture the light showed (the dark one with the power out), without reading what the light holds.

var _atlas: AtlasLibrary

func _init(atlas: AtlasLibrary) -> void:
	_atlas = atlas

## Lays `picture`, a region of the light's modelled pictures (`CrossingLight._picture()`), on `canvas`
## with its `foot`, the middle of the post's base in px from the picture's top left corner, at the
## canvas's origin. Its shadow is the light's own (`CrossingLight`'s `GroundShadow`).
func draw_head(canvas: CanvasItem, picture: StringName, foot: Vector2) -> void:
	canvas.draw_texture(_atlas.region(picture), -foot)
