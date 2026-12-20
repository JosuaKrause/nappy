class_name TrafficLightDrawer
extends RefCounted
## What a signal head draws itself through: `draw_head()` stands the head's picture, which carries
## its lit lamp. The city builds one over its atlas and hands it to every head it stands
## (`City._spawn_signal_heads()`); a head nobody handed one (a suite's) makes its own over its own
## atlas when it first enters the tree.
##
## The head decides which picture it shows, from its way and the junction's signals; this decides
## how a picture is laid on the ground. Kept apart so each is tested apart: a test hands a head a
## drawer that records what it is told to draw instead of drawing it, and checks which picture the
## head showed (the dark one with the power out), without reading what the head holds.

var _atlas: AtlasLibrary

func _init(atlas: AtlasLibrary) -> void:
	_atlas = atlas

## Lays `picture`, a region of the head's modelled pictures (`TrafficLight._picture()`), on `canvas` with
## its `foot`, the middle of the post's base in px from the picture's top left corner, at the canvas's
## origin. Its shadow is the head's own (`TrafficLight`'s `GroundShadow`).
func draw_head(canvas: CanvasItem, picture: StringName, foot: Vector2) -> void:
	canvas.draw_texture(_atlas.region(picture), -foot)
