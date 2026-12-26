class_name LossDrain
extends CanvasLayer
## The colour a lost day's frozen frame loses, while the beat on its cause runs (`LossHold`) and
## then behind the loss's screen for as long as it is up (`Main`, one of these each): a
## full-screen rectangle drawn over the world and under the HUD whose shader reads the screen and
## mixes it toward grey (`assets/shaders/loss_drain.gdshader`), and darkens the corners (the
## vignette). **A drain, not a tint**: nothing is added to the picture, so every cue in it keeps its
## shape, its place and its brightness, and loses only the hue it was told apart by (a rim's amber
## and red among them). The cause's own picture is drawn over it in colour (`LossCauseCopy`).
##
## **Why not `CanvasModulate`**: it multiplies every colour by one colour, so it can darken or
## tint the world and cannot take a colour out of it; grey is a per-pixel mix with the pixel's own
## brightness, which only a shader that reads the screen does.

## The shader's name for how much colour is gone.
const DRAINED := &"drained"
## The shader's name for how dark the corners are.
const VIGNETTE := &"vignette"

var _material := ShaderMaterial.new()

## A material with the grey's shader, for the boot's warm pass to draw once (`Main`), so the shader
## compiles before the first loss: the flash is timed by physics ticks, and a compile in the beat's
## own first frame would use up its fade.
static func warm_material() -> ShaderMaterial:
	var warm := ShaderMaterial.new()
	warm.shader = preload("res://assets/shaders/loss_drain.gdshader")
	return warm

func _init() -> void:
	name = "LossDrain"
	# Under the HUD's layer (1), over the world's own (0).
	layer = 0
	var cover := ColorRect.new()
	cover.name = "Cover"
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material.shader = preload("res://assets/shaders/loss_drain.gdshader")
	_material.set_shader_parameter(DRAINED, 0.0)
	cover.material = _material
	add_child(cover)

## How much of the colour is gone, `share` from 0 (the frame as it is) to 1 (grey).
func drain_to(share: float) -> void:
	_material.set_shader_parameter(DRAINED, clampf(share, 0.0, 1.0))

## How much of each half of the screen, along its own axis, the vignette leaves clear.
func clear_in_the_middle(share: float) -> void:
	_material.set_shader_parameter(&"clear_share", share)

## How dark the corners are, `darkness` from 0 (clear) to 1 (black): the vignette that fades in
## with the zoom, in the same pass as the grey (one full-screen quad, one shader).
func vignette_to(darkness: float) -> void:
	_material.set_shader_parameter(VIGNETTE, clampf(darkness, 0.0, 1.0))

