class_name ThoughtBubble
extends Node2D
## **The bubble over her head holding one hint's picture and at most one sign beside it, no words**
## (`HintWatch` decides what it shows, and owns it; the same thought in words stands on the HUD
## while the cloud does, `HintWords`). A child of her while the watch has her, in the
## column the exclamation mark stands in; the mark wins the column and the bubble waits
## (`HintWatch`). The
## frame is a baked picture of the `ui` atlas page (`docs/GRAPHICS.md`): a paper-white cloud, unlike
## the danger vocabulary in shape and colour, so it never reads as danger (**cues**). What it holds
## is the thing as the game draws it in the street, or for the crosswalk a glyph of its own
## (`HintPicture`, from `HintPictures`), scaled into the cloud's paper, and the bubble points at
## nothing: the thing it names is in the street, not drawn over her head. Every picture is laid
## through the drawer it is handed (`SceneryDrawer`), so a test hands one that records what it is
## told to lay.
##
## **One scale for every layer of a picture, never above 1, with the aspect kept**: the whole picture
## fits the box it is given, `PICTURE_ALONE` (34x20, the middle of the paper) when it stands alone
## and what the sign's seat leaves of the paper (`_box_beside()`, 28x20 for a seat of 14) when a sign stands beside it. A picture so wide that fitting its
## width would take it under `LEAST_SCALE` is cut to its middle instead (the box's width at that
## scale), and the cut is the source rectangle the drawer is handed; a picture that is tall rather
## than wide is only made smaller. **So is one whose height alone takes it under `LEAST_SCALE`**, a
## vehicle at real size: a cut would take both its ends and hardly make it larger, and a vehicle that
## small is read by its outline.
##
## **A sign is laid at its own size, never scaled**, in a seat a `SIGN_GAP` to the right of the picture
## (to the left for an arrow that points left, `HintSign.sits_left()`), the pair centred on the paper. **The seat is as
## wide as the sign laid in it, never under `SIGN_SEAT`**, and the picture's box is what the paper leaves
## (`_box_beside()`): 28 wide beside a sign of 14 or less (28 + 2 + 14 = 44, the paper), 24 beside the slim arrow
## pointing sideways (24 + 2 + 18). A picture wider than six to five of its box shrinks by up to a seventh (the dog, 26
## by 20, to 24 by 18.5), and every other is bound by its height. A sign is the same in every bubble. A sign the thought lays on its picture, the crosswalk's move, stands at the
## picture's middle instead (`HintSign.is_on_picture()`), the picture fitted as it is alone. An arrow is turned in quarter turns
## to point the way it says, through the drawer (`HintSign.quarter_turns()`), and fills its seat turned
## as it fills it at rest. The bubble is filtered linearly: the
## pages are baked at their own scale and a picture shown small drops rows under the project's
## nearest filter.

const FRAME := &"ui/thought_bubble"
## The atlas pages the bubble takes a count on for as long as it stands: the frame's own page (the signs and the
## crosswalk glyphs are regions of it too, and the sleeping mark of the walk home's picture), the events' silhouettes, the men's (the chase's robber) and the dogs', the
## park's fence and sign and a closed street's barriers, the chalk mark, the pram that stands on the crosswalk's band and in the walk home's picture (the `stroller`
## page), what fills a sidewalk (the restaurant and the stall) and the car crash, the last three held for the whole run anyway. **The picture of a
## vehicle rendered from a model is on a page of its own that is not listed here**: the game holds it for the whole run
## or for its day (`main.RESIDENT_GROUPS`, `ResistanceHappenings.pages_of()`), and a library that holds neither has no
## picture of it for the cloud.
const GROUPS: Array[StringName] = [&"ui", &"events", &"men", &"dogs", &"street_kit", &"decoration", &"stroller",
		SidewalkFilling.PAGE, BarrierKit.PAGE, CarCrash.PAGE]
## From her origin to the frame's bottom-centre anchor, the trailing dot's foot.
const FOOT_HEIGHT := 50.0
## The cloud's rectangle in world px from her origin: the frame (66x46) standing on its anchor, the
## foot `FOOT_HEIGHT` above her. What a screen that keeps clear of the bubble keeps clear of.
const CLOUD := Rect2(-33.0, -FOOT_HEIGHT - 46.0, 66.0, 46.0)
## The cloud's paper: 44x20, centred on (33, 18) of the frame, which is this far from the frame's
## anchor (33, 46). Every corner and edge middle of the box lies inside the cloud's fill.
const PAPER_CENTRE := Vector2(0.0, -28.0)
const PAPER := Vector2(44.0, 20.0)
## A sign's seat at least this wide, and the gap between the picture and the seat.
const SIGN_SEAT := 14.0
const SIGN_GAP := 2.0
## The box a picture is fitted in when it stands alone, centred on the paper; beside a sign it is what the paper
## leaves of the gap and the sign's seat (`_box_beside()`), so the pair is as wide as the paper at its widest.
const PICTURE_ALONE := Vector2(34.0, 20.0)
## The smallest a picture is drawn at for its width: a wider one is cut to its middle (see the class note).
const LEAST_SCALE := 0.4

var _atlas: AtlasLibrary = null
var _drawer: SceneryDrawer = null
var _picture: HintPicture = null
var _sign: HintSign = null
var _up := false

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Over the buildings she may stand beside or behind, as her own marks are (`Stroller`): the cloud is
	# read wherever she stands.
	DrawLayer.draw_on(self, DrawLayer.Layer.WARNING)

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

## Puts `picture` up with `beside` beside it (a sign of none leaves the picture alone), at its full
## strength: a bubble that was fading is not. The same picture and sign again redraw nothing.
func put_up(picture: HintPicture, beside: HintSign) -> void:
	fade_to(1.0)
	if _up and picture == _picture and beside == _sign:
		return
	_up = true
	_picture = picture
	_sign = beside
	queue_redraw()

## Shows the whole bubble, the cloud and what it holds, at `share` of its strength (1 for all of it, 0
## for none): a bubble leaves by fading, never by a cut (inbox #2043 in dappled-hawk). A modulate
## alone, so nothing is redrawn.
func fade_to(share: float) -> void:
	modulate.a = clampf(share, 0.0, 1.0)

## Takes the bubble down.
func take_down() -> void:
	if _up:
		_up = false
		_picture = null
		_sign = null
		queue_redraw()

func _draw() -> void:
	if not _up:
		return
	var foot := Vector2(0.0, -FOOT_HEIGHT)
	var frame := _atlas.region(FRAME)
	var frame_size := frame.get_size()
	_drawer.draw(self, frame, Rect2(foot - Vector2(frame_size.x * 0.5, frame_size.y), frame_size),
			Rect2())
	_draw_picture_and_sign(foot + PAPER_CENTRE)

## Lays the picture, and the sign in its seat beside it, centred as a pair on the paper's middle
## `centre`.
func _draw_picture_and_sign(centre: Vector2) -> void:
	if _sign.is_none():
		_draw_picture(centre, PICTURE_ALONE)
		return
	if _sign.is_on_picture():
		_draw_picture(centre, PICTURE_ALONE)
		_draw_sign(centre)
		return
	var seat := _seat_width()
	var box := _box_beside(seat)
	var width := _laid_width(box)
	var left := centre.x - (width + SIGN_GAP + seat) * 0.5
	var picture_left := left
	var seat_middle := left + width + SIGN_GAP + seat * 0.5
	if _sign.sits_left():
		picture_left = left + seat + SIGN_GAP
		seat_middle = left + seat * 0.5
	_draw_picture(Vector2(picture_left + width * 0.5, centre.y), box)
	_draw_sign(Vector2(seat_middle, centre.y))

## How wide the sign stands once turned: the width of its picture at rest for a turn that leaves it lying, its height
## for one that stands it up.
func _laid_sign_width() -> float:
	var size := _atlas.region(_sign.region()).get_size()
	return size.x if _sign.quarter_turns() % 2 == 0 else size.y

## The seat the sign is laid in: as wide as the sign, never under `SIGN_SEAT`.
func _seat_width() -> float:
	return maxf(SIGN_SEAT, _laid_sign_width())

## The box a picture is fitted in beside a sign in a seat `seat` wide: what the paper leaves of the gap and the seat.
func _box_beside(seat: float) -> Vector2:
	return Vector2(PAPER.x - SIGN_GAP - seat, PAPER.y)

## Lays the sign at its own size, turned as it says, centred on `middle`.
func _draw_sign(middle: Vector2) -> void:
	var texture := _atlas.region(_sign.region())
	var turns := _sign.quarter_turns()
	var size := texture.get_size() if turns % 2 == 0 \
			else Vector2(texture.get_size().y, texture.get_size().x)
	_drawer.draw(self, texture, Rect2((middle - size * 0.5).round(), size), Rect2(), Color.WHITE,
			turns)

## The scale a picture of `size` is laid at in `box`: never above 1, aspect kept, a width under
## `LEAST_SCALE` cut instead of shrunk, unless its height takes it under that anyway: then it is whole.
func _fit(size: Vector2, box: Vector2) -> float:
	var by_height := box.y / size.y
	var least := LEAST_SCALE if by_height >= LEAST_SCALE else 0.0
	return minf(1.0, minf(by_height, maxf(box.x / size.x, least)))

## How wide the picture is laid in `box`, the cut of a picture too wide included.
func _laid_width(box: Vector2) -> float:
	var size := _picture.size()
	var fit := _fit(size, box)
	return minf(size.x, box.x / fit) * fit

## Lays every layer of the picture at the middle `centre` of `box`, by one scale for all of them.
func _draw_picture(centre: Vector2, box: Vector2) -> void:
	var size := _picture.size()
	var fit := _fit(size, box)
	var kept := minf(size.x, box.x / fit)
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
