class_name ThoughtBubble
extends Node2D
## **The bubble over her head holding one hint's picture, no words and no arrow** (`HintWatch`
## decides what it shows, and owns it). A child of her while the watch has her, in the column the
## exclamation mark stands in; the mark wins the column and the bubble waits (`HintWatch`). The
## frame is a baked picture of the `ui` atlas page (`docs/GRAPHICS.md`): a paper-white cloud, unlike
## the danger vocabulary in shape and colour, so it never reads as danger (**cues**). What it holds
## is the thing as the game draws it in the street (`HintPicture`, from `HintPictures`), scaled
## into the cloud's paper, and the bubble points at nothing: the thing it names is in the street,
## not drawn over her head. Every picture is laid through the drawer it is handed
## (`SceneryDrawer`), so a test hands one that records what it is told to lay.
##
## **One scale for every layer of a picture, never above 1, with the aspect kept**: the whole picture
## fits the paper (`PAPER`). A picture so wide that fitting its width would take it under
## `LEAST_SCALE` is cut to its middle instead (the paper's width at that scale), and the cut is the
## source rectangle the drawer is handed; a picture that is tall rather than wide is only made
## smaller. The bubble is
## filtered linearly: the pages are baked at their own scale and a picture shown small drops rows
## under the project's nearest filter.

const FRAME := &"ui/thought_bubble"
## The atlas pages the bubble's pictures are regions of, each held for as long as it stands: the
## frame's own page, the events' silhouettes, the closure's barrier and sign, the chalk mark and the
## crowd's bodies.
const GROUPS: Array[StringName] = [&"ui", &"events", &"street_kit", &"decoration", &"crowd"]
## From her origin to the frame's bottom-centre anchor, the trailing dot's foot.
const FOOT_HEIGHT := 50.0
## The cloud's paper, the box a picture is fitted in: 34x20, centred on (28, 18) of the frame, which
## is this far from the frame's anchor (28, 46). Every corner and edge middle of the box lies inside
## the cloud's fill.
const PAPER_CENTRE := Vector2(0.0, -28.0)
const PAPER := Vector2(34.0, 20.0)
## The smallest a picture is drawn at: a wider one is cut to its middle (see the class note).
const LEAST_SCALE := 0.4

var _atlas: AtlasLibrary = null
var _drawer: SceneryDrawer = null
var _picture: HintPicture = null
var _up := false

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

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
	for group in GROUPS:
		_atlas.acquire(group)
	set_meta(FrameTiming.DRAW_KIND_META, FrameTiming.Draw.OTHER)

func _exit_tree() -> void:
	for group in GROUPS:
		_atlas.release(group)

## Puts `picture` up. The same picture again changes nothing.
func put_up(picture: HintPicture) -> void:
	if _up and picture == _picture:
		return
	_up = true
	_picture = picture
	queue_redraw()

## Takes the bubble down.
func take_down() -> void:
	if _up:
		_up = false
		_picture = null
		queue_redraw()

func _draw() -> void:
	if not _up:
		return
	var foot := Vector2(0.0, -FOOT_HEIGHT)
	var frame := _atlas.region(FRAME)
	var frame_size := frame.get_size()
	_drawer.draw(self, frame, Rect2(foot - Vector2(frame_size.x * 0.5, frame_size.y), frame_size),
			Rect2())
	_draw_picture(foot + PAPER_CENTRE)

## Lays every layer of the picture at the paper's middle `centre`, by one scale for all of them.
func _draw_picture(centre: Vector2) -> void:
	var size := _picture.size()
	var fit := minf(1.0, minf(PAPER.y / size.y, maxf(PAPER.x / size.x, LEAST_SCALE)))
	var kept := minf(size.x, PAPER.x / fit)
	var shown := Rect2(Vector2((size.x - kept) * 0.5, 0.0), Vector2(kept, size.y))
	for i in _picture.layer_count():
		var layer := _picture.rect(i)
		var part := layer.intersection(shown)
		if not part.has_area():
			continue
		var texture := _picture.texture(i)
		var source := Rect2()
		if part != layer:
			var ratio := texture.get_size() / layer.size
			source = Rect2((part.position - layer.position) * ratio, part.size * ratio)
		_drawer.draw(self, texture, Rect2(centre + (part.position - shown.get_center()) * fit,
				part.size * fit), source, _picture.tint(i))
