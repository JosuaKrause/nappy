class_name MorningFade
extends CanvasLayer
## **The morning fade from the title screen to the park**: a cover over the whole screen, the title
## included, that goes to black over the title and then comes up from black through morning colours to
## the normal picture, as `MorningFadeClock` says. `went_black` is the moment under it: the title is
## closed and the day's opening shot is put up behind the black, so the park's first frame, its cars,
## its squirrels and its scenery are all in place before any of it shows and nothing appears during
## the fade. Flow layer: it draws a rectangle and counts a clock, and holds no input, no clock of the
## day and nothing of the shot's engagement, so play begins on the frame it would without it; a press that cuts
## the shot to her door (`OpeningShot.cut_short`) ends it at once on the normal picture.
##
## Lives under `Main`, runs while the tree is paused as the title and the shot do, and frees itself
## when the clock is done.

## The clock reached black: close the title and put the park up.
signal went_black

## Above the title (layer 95) and the pause screen, so the title goes to black under it.
const LAYER := 99

var _clock: MorningFadeClock
var _cover: ColorRect

func _init(clock: MorningFadeClock) -> void:
	name = "MorningFade"
	layer = LAYER
	_clock = clock
	_cover = ColorRect.new()
	_cover.name = "Cover"
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.color = clock.cover()
	add_child(_cover)

## Ends the fade on the normal picture when `shot` is cut to her door, whenever that is.
func watch(shot: OpeningShot) -> void:
	shot.cut_short.connect(_on_the_shot_is_cut)

func _on_the_shot_is_cut() -> void:
	_clock.skip()
	_show()

func _process(delta: float) -> void:
	var reached := _clock.advance(delta)
	_show()
	if reached:
		went_black.emit()
		_show()

func _show() -> void:
	if _clock.phase() == MorningFadeClock.Phase.DONE:
		if not is_queued_for_deletion():
			_cover.color.a = 0.0
			queue_free()
		return
	_cover.color = _clock.cover()
