class_name EntityHalo
extends Node2D
## The rim of redrawn offsets that turns a source's own silhouette into "this is charging you
## right now, and here is how much" — shared by `EventInstance` and `CrowdAgent` rather than
## living on either. *(2026-09-07, the player: "at the very least if something has a caret it
## needs a halo as well".)* A honking car and a bumped walker already draw a caret the same way an
## event does, so the class that draws the rim cannot belong to one of them without the other
## going without.
##
## Built by its owner with two callables: `draw_body(canvas: CanvasItem)` re-runs the owner's own
## body-drawing at whatever offset the ring asks for, and `bob() -> float` reads the owner's
## current vertical bob, so a walking or pacing entity's rim rides the same lift the body itself
## does rather than sliding off it. **The ring lifts the whole traced drawing by it, the same way
## the owner's own `_draw()` does**, so a part that stays on the ground while the body rises — a
## vehicle's wheels, which `CarLook.draw_body()` and `EventLook._draw_eight_view()` draw
## back down by the bob — stays on the ground in the rim too, and the rim is the outline of what is
## actually drawn. `set_glow()` is the only thing an owner calls afterwards, once
## a frame, with the *target* alpha and colour `ExcitementHalo` computed for it — this node eases
## its own drawn alpha and colour toward that target on its own `_process()`, so a caller never has
## to know about the fade.
##
## **Both channels ease at the same rate, and both ease toward a target rather than jumping.**
## *(2026-09-08, the player: "all changes should transition (hue and transparency) instead of
## immediately showing the actual value".)* `FADE_IN_SECONDS`/`FADE_OUT_SECONDS` below are the
## whole of it: a per-frame fraction of whichever duration applies moves both `_alpha` and
## `_colour` the same amount, so a burst brightens and reddens together and drains together rather
## than one channel snapping ahead of the other.
##
## **The entity's ordinary body is traced, on every frame it is visible at all.** Transfer textures
## use this same drawing path, so the halo follows the active silhouette without a second
## presentation node — and because `_draw()` is retained, following it means re-tracing it: the rim
## is re-drawn every frame while its own alpha is above zero rather than only while a fade is
## running, so a car changing view on an arc, a flock whose birds have moved, or a walker swapping
## gait frame is wearing the rim of the body it is drawing *now*. See `_process()`.
##
## **`show_behind_parent`** places the rim behind the entity, the crowd and the player the same
## way each entity's own shadow is placed, so it stays a hint rather than a wall. **The shared
## `ShaderMaterial`** is one resource for every rim in the game rather than a copy per instance,
## because the shader itself carries no state of its own to duplicate — see
## `assets/shaders/excitement_halo.gdshader` for why the per-instance colour and strength travel
## through `set_instance_shader_parameter()` rather than through the material or `modulate`: a
## fragment function that writes `COLOR` is not re-multiplied by a node's own `modulate`
## afterward, so `instance uniform` is the only channel that reaches one value per rim on one
## shared material.
##
## **That channel holds sixteen rims, so a rim exists only while it is lit or fading.** The
## Compatibility renderer — the one this project runs everywhere, the desktop as well as the Web
## export (`project.godot`, `rendering_method="gl_compatibility"`) — gives every canvas item that
## draws with an `instance uniform` a block of sixteen `vec4`s in one shared buffer, first free block
## first, and its canvas shader declares that buffer as an array of 256 (Godot 4.7.2,
## `MAX_GLOBAL_SHADER_UNIFORMS` in `drivers/gles3/rasterizer_canvas_gles3.cpp`, "arbitrary for
## now"). So only the first `COMPATIBILITY_RIM_BLOCKS` blocks are inside the array. A rim handed the
## seventeenth reads past the array's end, which GLSL leaves undefined: a desktop GL driver happens
## to read on into the bound buffer and draws the rim anyway, while a browser's WebGL reads zero and
## draws nothing for as long as the rim lives, however bright it is told to be, and nothing prints
## an error. A headless run has no renderer at all. That is how a rim built for every live event
## looked right on the desktop and left most events dark in every browser — the man shouting beside
## her doorstep among them. Both owners therefore build their rim on its first nonzero glow and give
## it back once it has faded, and `ExcitementHalo` builds a new one only while fewer than
## `RIM_BUDGET` exist, so every rim that exists holds a block the shader declares.
##
## **A rim is given back with `release()`, never `queue_free()`, because the engine hands out
## blocks before it takes a freed one back.** Freeing a canvas item in 4.7.2 clears its material,
## then works through every canvas item queued for an update — which allocates a block for any rim
## built earlier in the same frame — and only then releases the freed item's own block
## (`RendererCanvasCull::free()` in `servers/rendering/renderer_canvas_cull.cpp`). A queued free
## runs at the end of the frame, so a rim queued for deletion this frame still holds its block when
## the rims built this frame take theirs: the peak is every rim held at the frame's start plus every
## rim built in it, not the count after the frame. Freed on the spot, before `ExcitementHalo` builds
## anything that frame, the block is back first.

## The most opaque any halo may ever draw, once a source's `landed()` clears
## `ExcitementHalo.LOW_EMPHASIS_POINTS` — see docs/EVENTS.md, "Soft, and under everything." The rim's
## own alpha eases over this range, and `ExcitementHalo` scales its target by it.
const MAX_ALPHA := 0.75

## How many directions the ring redraws the body in. Checked against a leaf blower's own concave
## silhouette (the arm breaks the body's own outline) at 8 first, which already read as a smooth
## rim rather than a facetted one at this scale. 12 is kept anyway, in the middle of the "eight to
## sixteen" range this cue was asked to land in — the offsets are a fixed 4px translation
## regardless of the body they redraw, so a long straight run (a barricade's segments, a protest's
## rank of placards) is the shape most likely to show a gap between two adjacent copies. The extra
## four cost nothing at the handful of instances this ever runs for (`ExcitementHalo.MAX_SOURCES`,
## 8).
const HALO_OFFSETS := 12

## How far past the body's own edge each offset copy sits, in world px. *(2026-09-07, the player:
## "the halo should not extend more than a few pixels beyond the object's outline.")*
const HALO_MARGIN := 4.0

## How long a rim takes to reach a higher target from a lower one. *(2026-09-08, the player: "fade
## in and fade out smoothly using transparency. right now it's always abrupt".)* Felt rather than
## derived — expect to move once it has been looked at on screen.
const FADE_IN_SECONDS := 0.3

## How long a rim takes to drain to a lower target, longer than `FADE_IN_SECONDS` so a burst that
## expires all at once dims rather than switching off — a source dropped from the picked set, or
## whose points have just left `ExcitementSource.WINDOW`, is told a target of zero and fades out
## rather than vanishing on the spot.
const FADE_OUT_SECONDS := 0.8

var _draw_body: Callable
var _bob: Callable

## What is actually drawn, eased toward `_target_alpha`/`_target_colour` every `_process()` frame
## rather than set directly — see `FADE_IN_SECONDS`/`FADE_OUT_SECONDS`.
var _alpha := 0.0
var _colour := Color.WHITE
var _target_alpha := 0.0
var _target_colour := Color.WHITE

## How much of the drawn alpha a lost day's beat leaves (`dim_to()`), 1 for all of it.
var _dim := 1.0
## What `pin_full()` set aside: alpha, colour and the two targets, or empty while not pinned.
var _unpinned: Array = []

## One `ShaderMaterial`, shared by every `EntityHalo` rather than built per instance.
static var _shared_material: ShaderMaterial

## How many rims the Compatibility renderer can read at once: its canvas shader's 256-`vec4`
## instance buffer over the sixteen `vec4`s every rim's block takes — see the class doc. An engine
## fact rather than a choice, and the one to re-check when the engine version moves.
const COMPATIBILITY_RIM_BLOCKS := 256 / 16

## The most rims `ExcitementHalo` lets exist at once, lit and fading together: a newly picked
## source builds its rim only while fewer than this many exist, and otherwise is not lit until a
## block is free, the strongest picks first. One block short of `COMPATIBILITY_RIM_BLOCKS`, left
## for the throwaway quad `main.gd`'s shader warm pass draws with this same material
## (`_warm_the_canvas_shaders()`), which holds a block of its own while it is in the tree.
## `ExcitementHalo.MAX_SOURCES` has to stay under it, so the picked sources alone can never fill it
## and a pick is lit only once a fade gives a block back, never because nothing can.
const RIM_BUDGET := COMPATIBILITY_RIM_BLOCKS - 1

func _init(draw_body: Callable, bob: Callable) -> void:
	set_meta(FrameTiming.DRAW_KIND_META, FrameTiming.Draw.HALOS)
	_draw_body = draw_body
	_bob = bob
	name = "Halo"
	show_behind_parent = true
	material = _halo_material()
	draw.connect(_on_draw)

static func _halo_material() -> ShaderMaterial:
	if not _shared_material:
		_shared_material = ShaderMaterial.new()
		_shared_material.shader = preload("res://assets/shaders/excitement_halo.gdshader")
	return _shared_material

## The one `ShaderMaterial` every rim shares, built if this is the first call. `main.gd`'s warm
## pass calls this to get the material built and then draws one throwaway quad with it, so the
## Compatibility renderer's shader program compiles before the day starts rather than at the
## first real halo — see the warm pass's own doc for why a hidden draw is what 4.7 offers here.
static func shared_material() -> ShaderMaterial:
	return _halo_material()

## Frees `rim` on the spot — out of its owner, then the object itself — so its block in the
## renderer's instance buffer is released before anything later this frame builds a rim and asks
## for one. See the class doc for why `queue_free()` is not enough. The one way an owner gives a
## rim back: `SourceRim`, from its `release()` and from `set_strength()` once a fade is over.
static func release(rim: EntityHalo) -> void:
	var owner_node := rim.get_parent()
	if owner_node:
		owner_node.remove_child(rim)
	rim.free()

## Sets the alpha and colour this rim is easing *toward* — see the class doc. `colour`'s own alpha
## is ignored, the same as before: `alpha` is the one channel that reaches the shader, so a caller
## never has to remember to zero both to turn a rim off.
func set_glow(alpha: float, colour: Color) -> void:
	_target_alpha = alpha
	_target_colour = colour

## Draws the rim at `share` (0 to 1) of its alpha, whatever it is easing toward: a lost day takes the
## halos but the cause's away this way (`LossFocus`), with the tree paused, so no fade runs over it.
func dim_to(share: float) -> void:
	_dim = share
	_push()
	queue_redraw()

## Draws the rim at `MAX_ALPHA` in `colour` at once, the cause's halo on a lost day (`LossFocus`),
## remembering what it was.
func pin_full(colour: Color) -> void:
	if _unpinned.is_empty():
		_unpinned = [_alpha, _colour, _target_alpha, _target_colour]
	_alpha = MAX_ALPHA
	_colour = colour
	_target_alpha = MAX_ALPHA
	_target_colour = colour
	_push()
	queue_redraw()

## Puts back what `pin_full()` set aside.
func unpin() -> void:
	if _unpinned.is_empty():
		return
	_alpha = _unpinned[0]
	_colour = _unpinned[1]
	_target_alpha = _unpinned[2]
	_target_colour = _unpinned[3]
	_unpinned = []
	_push()
	queue_redraw()

## Draws the owner's own picture, as it is drawn now, on `canvas` at the canvas's origin, lifted by the
## owner's bob: the picture `LossCauseCopy` shows in colour over the grey.
func draw_owner_on(canvas: CanvasItem) -> void:
	Sprites.set_base_transform(canvas, Transform2D.IDENTITY)
	canvas.draw_set_transform(Vector2(0.0, _bob.call()), 0.0, Vector2.ONE)
	_draw_body.call(canvas)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Hands the shader this rim's colour and alpha, the alpha less what `dim_to()` took.
func _push() -> void:
	set_instance_shader_parameter("halo_colour", Color(_colour.r, _colour.g, _colour.b, _alpha * _dim))

## Whether this rim has finished fading to nothing — told a target of zero and drawn at
## (approximately) zero. `CrowdAgent` and `EventInstance` both give their halo child back once the
## fade is over rather than the frame the target reaches zero, or a burst that just left
## `MAX_SOURCES` would cut off mid-fade instead of draining.
func is_faded_out() -> bool:
	return _target_alpha <= 0.0 and _alpha <= 0.001

## Whether the eased alpha and colour have both arrived at whatever `set_glow()` last asked for.
## The two channels are asked together because they ease together — see the class doc.
func _has_settled() -> bool:
	return is_equal_approx(_alpha, _target_alpha) and _colour.is_equal_approx(_target_colour)

## Whether this rim is putting anything on the screen right now — its **drawn** alpha rather than
## the target it was last told, so a rim on its way down is still showing until the fade is over.
##
## Two things read it and they are the pair that makes the rim follow its owner: `_on_draw()` traces
## nothing below it, and `_process()` asks for a fresh trace on every frame it is true, whether or
## not either channel is still easing. Nothing about a steady glow says the body under it is
## steady — see `_process()`.
func _is_showing() -> bool:
	return _alpha > 0.0

## Eases the drawn alpha and colour toward their targets, one shared per-frame step size driving
## both — see the class doc for why neither channel may snap ahead of the other — and re-traces the
## rim for as long as anything is drawn at all. **`move_toward` per channel, not `Color.lerp`**: a
## proportional lerp only ever closes a fraction of whatever gap remains, so it never actually
## arrives — after a full `FADE_IN_SECONDS` of stepping by 1/18th of the remaining distance each
## frame (at 60fps) a third of the original gap is still open. Moving a fixed distance per second,
## the way `_alpha` already does, is what makes "reaches its target in about the stated seconds"
## true rather than approximately true forever.
##
## **The redraw is not conditional on the fade, because the body is not.** `_draw()` is retained,
## so a rim traced once stays exactly as it was traced until something asks for another one — and
## the owner's drawn body moves under a perfectly steady glow all the time: a car changes view as
## its heading sweeps round an arc, a flock's birds are at new positions every frame, a walker's
## stride swaps frames. Redrawing only while a channel was still easing left every one of those
## wearing the silhouette it happened to have when the glow settled. So the rule is *while anything
## is drawn*: at `_alpha` zero nothing is traced anyway (see `_on_draw()`), and above it the rim is
## re-traced every frame. The cost is bounded by the selection rather than by the crowd —
## `ExcitementHalo.MAX_SOURCES` (8) rims of `HALO_OFFSETS` (12) body re-draws apiece, whatever is
## happening on screen.
func _process(delta: float) -> void:
	var settled := _has_settled()
	# `_has_settled()` is approximate (within `CMP_EPSILON`), so a step that leaves `_alpha` a hair
	# above a target of zero reads as settled and is never stepped again: the rim would stay "showing"
	# and be re-traced every frame at an alpha no one can see. Arriving is exact, so the last hair is
	# closed here, and the redraw below clears the rim off the screen.
	var snapped := settled and (_alpha != _target_alpha or _colour.r != _target_colour.r
			or _colour.g != _target_colour.g or _colour.b != _target_colour.b)
	if snapped:
		_alpha = _target_alpha
		_colour = Color(_target_colour.r, _target_colour.g, _target_colour.b, _colour.a)
		_push()
	if not settled:
		var fading_in := _target_alpha > _alpha
		var duration := FADE_IN_SECONDS if fading_in else FADE_OUT_SECONDS
		# A channel spans 0..1, so covering the whole of it in `duration` seconds is a step of
		# `delta / duration` per frame -- the same shape `_alpha`'s own step takes, scaled to its own
		# 0..MAX_ALPHA range instead.
		var channel_step := delta / duration
		_alpha = move_toward(_alpha, _target_alpha, MAX_ALPHA * channel_step)
		_colour.r = move_toward(_colour.r, _target_colour.r, channel_step)
		_colour.g = move_toward(_colour.g, _target_colour.g, channel_step)
		_colour.b = move_toward(_colour.b, _target_colour.b, channel_step)
		_push()
	# The frame a fade finally reaches zero still redraws once, which is what clears the last rim
	# off the screen; after that a dark halo costs nothing at all.
	if not settled or snapped or _is_showing():
		queue_redraw()

## The ring this rim is traced at: `HALO_OFFSETS` translations `HALO_MARGIN` out, all riding
## whatever lift the owner's body currently has. A pure function of the bob, so a test can hold the
## ring without a draw pass.
static func trace_offsets(bob: float) -> Array[Vector2]:
	var ring: Array[Vector2] = []
	for i in HALO_OFFSETS:
		var angle := TAU * float(i) / float(HALO_OFFSETS)
		ring.append(Vector2(0.0, bob) + Vector2(cos(angle), sin(angle)) * HALO_MARGIN)
	return ring

## Re-runs the owner's own body drawing at a ring of offsets around it, flattened to a silhouette
## by the shared shader. Skipped entirely at zero drawn alpha, which is what lets `CrowdAgent` leave
## this node built and simply never pay for a redraw between one startle and the next.
##
## **Each offset is told to `Sprites` as well as to the canvas, and the pair is what makes a
## mirrored view have a rim at all.** `draw_set_transform` replaces rather than composes and nothing
## can read back what it replaced, so `Sprites.draw_standing()`'s own mirror — the only flipped draw
## path in the game, and the one every west-facing sector of every eight-view family goes through —
## has to be handed the offset rather than left to discover it. See `Sprites.BASE_TRANSFORM_META` for
## what it looked like when it was not: twelve copies stacked on the body and no ring.
func _on_draw() -> void:
	if not _is_showing():
		return
	var bob: float = _bob.call()
	for offset in trace_offsets(bob):
		var base := Transform2D(0.0, offset)
		Sprites.set_base_transform(self, base)
		draw_set_transform_matrix(base)
		_draw_body.call(self)
	Sprites.set_base_transform(self, Transform2D.IDENTITY)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
