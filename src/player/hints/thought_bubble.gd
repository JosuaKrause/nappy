class_name ThoughtBubble
extends Node2D
## **The bubble over her head holding one hint's picture, no words and no arrow** (`HintWatch`
## decides what it shows, and owns it). A child of her while the watch has her, in the column the
## exclamation mark stands in; the mark wins the column and the bubble waits (`HintWatch`). The
## frame and the icon are baked pictures of the `ui` atlas page (`docs/GRAPHICS.md`): the frame
## is a paper-white cloud, unlike the danger vocabulary in shape and colour, so it never reads as
## danger (**cues**). The icon stands at the middle of the cloud's paper and the bubble points at
## nothing: the thing it names is in the street, not drawn over her head. Every picture is laid
## through the drawer it is handed (`SceneryDrawer`), so a test hands one that records what it is
## told to lay.

const FRAME := &"ui/thought_bubble"
const ATLAS := &"ui"
## From her origin to the frame's bottom-centre anchor, the trailing dot's foot.
const FOOT_HEIGHT := 50.0
## The frame is 56x46 with its anchor at (28, 46); this is the icon box's centre in it, relative to
## the anchor.
const ICON_CENTRE := Vector2(0.0, -28.5)

var _atlas: AtlasLibrary = null
var _drawer: SceneryDrawer = null
var _kind := HintKind.Kind.WAY_TO_PARK
var _up := false

## Hands the bubble the baked pages it draws from, before it enters the tree.
func use_atlas(atlas: AtlasLibrary) -> void:
	_atlas = atlas

## Hands the bubble what its pictures are laid through, before it enters the tree.
func draw_through(drawer: SceneryDrawer) -> void:
	_drawer = drawer

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	if _drawer == null:
		_drawer = SceneryDrawer.new()
	_atlas.acquire(ATLAS)
	set_meta(FrameTiming.DRAW_KIND_META, FrameTiming.Draw.OTHER)

func _exit_tree() -> void:
	_atlas.release(ATLAS)

## Puts `kind` up.
func put_up(kind: HintKind.Kind) -> void:
	if _up and kind == _kind:
		return
	_up = true
	_kind = kind
	queue_redraw()

## Takes the bubble down.
func take_down() -> void:
	if _up:
		_up = false
		queue_redraw()

func _draw() -> void:
	if not _up:
		return
	var foot := Vector2(0.0, -FOOT_HEIGHT)
	var frame := _atlas.region(FRAME)
	var frame_size := frame.get_size()
	_drawer.draw(self, frame, Rect2(foot - Vector2(frame_size.x * 0.5, frame_size.y), frame_size),
			Rect2())
	var icon := _atlas.region(HintKind.region_of(_kind))
	var at := foot + ICON_CENTRE
	_drawer.draw(self, icon, Rect2(at - icon.get_size() * 0.5, icon.get_size()), Rect2())
