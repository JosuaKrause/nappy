class_name SoftArrival
extends Node
## **The meters, the clock and the pause button come in softly once a day begins**, a moment after the
## picture has come to rest and never on the frame play begins on *(inbox #2742: "there is a freeze / jump
## after the camera stops in the beginning and the player starts. it's really jarring and it's worse
## because it also coincides with the player showing up and the UI showing up")*.
##
## **Until then they stand in the picture unseen** (`hold_back()`), shown to the engine and too transparent for
## the eye (`UNSEEN`): a text rasterizes its glyphs in its first draw and the renderer takes them up when it is
## first rendered, so a HUD hidden until the day began cost that day's first frame the first draw of every
## line on it. Behind the title, a brief or the shot the same draws cost a frame nobody sees move. The pause
## button is the exception: the controls hide it while the tree is paused (`TouchControls.match_the_pause()`),
## so it is first drawn as play begins, unseen until it comes in with the others.
##
## A start that held nothing back (a rig's, an authored scene's) has them there at once: `come_in()` then
## does nothing. No danger's mark is among them: a badge at the screen's edge shows when its danger does.
## View layer: it is handed the things it shows and knows nothing of who begins the day.

## Seconds from the day's first frame until they begin to show: she has begun to walk by then.
const WAITS := 0.35
## Seconds they take to come in, evenly.
const COMES_IN := 0.6

## How much of them shows while they are held back: no eye sees a hundredth, and the renderer still draws it,
## where it leaves out what is under 0.007.
const UNSEEN := 0.01

## What comes in together.
var _items: Array[CanvasItem] = []
## How much of them shows: `UNSEEN` while held back, 1 once they are in.
var _share := 1.0
## Seconds since the day began, once `come_in()` has been said.
var _elapsed := 0.0

func _init() -> void:
	name = "SoftArrival"

func _ready() -> void:
	set_process(false)

## Hands over one more thing that comes in with the others.
func use(item: CanvasItem) -> void:
	_items.append(item)

## Takes them all out of sight, too transparent for the eye and not hidden, until `come_in()`.
func hold_back() -> void:
	set_process(false)
	_elapsed = 0.0
	_show_at(UNSEEN)

## The day has begun: they come in, `WAITS` from now. Nothing when they were not held back.
func come_in() -> void:
	set_process(_share < 1.0)

func _process(delta: float) -> void:
	_elapsed += delta
	_show_at(clampf((_elapsed - WAITS) / COMES_IN, UNSEEN, 1.0))
	set_process(_share < 1.0)

func _show_at(share: float) -> void:
	_share = share
	for item in _items:
		item.modulate.a = share
