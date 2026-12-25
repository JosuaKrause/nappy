class_name Stroller
extends CharacterBody2D
## The parent-and-pram rig the player drives, with one presentation for the whole run.
##
## `position` is the parent's feet on the ground plane; everything is drawn upward from
## there so that y-sorting against buildings and props matches where the player actually stands.
## The pram is drawn ahead of them at the place the view that is drawn has for it
## (`PushingFigure`), so that both hands are on its bar in every view, or on its hood going south,
## where it is drawn without the bar.
##
## Pushing, the two are the pictures rendered from their models (`PushingFigure`); carrying the baby,
## the parent is the authored carrying set below.

## She has been let out of a checkpoint's hold and stands still, the frame she is shown again
## (`show_after_inspection()`): a heading the controls locked in with no finger down is dropped
## there (`_stand_still_after_the_hold()`).
signal let_out_of_the_hold

## Seconds a camera move that is not her walking — currently only the checkpoint's own ease onto
## the hut and back — takes to arrive. The move is smooth-stepped rather than linear so it reads
## as an ease rather than a slide or a cut; short enough that most of `EventCatalogue.CHECKPOINT_DETAIN_SECONDS`
## is spent settled on the hut rather than still travelling to it. See `Stroller.focus_camera_on()`.
const CAMERA_EASE_SECONDS := 0.5

## Vertical squash applied to ground-plane offsets, i.e. the obliqueness of the view.
const OBLIQUE_Y := 0.7
## Radians per second the rig turns to face a new input direction.
const FACING_TURN_SPEED := HerGround.TURNS_AT
## How fast the camera's look-ahead eases toward its lead, per second (the share of the way it goes in a second):
## all but a third of the way over 31 px of her walk. Worked from her walk, so a turn shows her what lies the new
## way after the same ground whatever her pace.
const CAMERA_LOOK_AHEAD_EASE := Tuning.WALK_SPEED / 30.7
## The camera's `position_smoothing_speed`, per second: the smoothing trails her by 14 px at a walk and by as much
## more as a run is faster. Worked from her walk, so that she stands at the same place on the screen at any pace and
## sees as far ahead of her; a fixed one leaves her further along the view the faster she goes.
const CAMERA_SMOOTHING := Tuning.WALK_SPEED / 14.4
## How fast the further reach up the screen (`Tuning.CAMERA_LOOK_AHEAD_UP`) comes in and goes, per second: slower
## than the rest of the lead, so that a turn up the screen sweeps the view little faster than it did
## without it. Worked from her walk as the ease above is: half of it is there 0.7s after she turns, nine tenths
## after 1.7s.
const CAMERA_UP_REACH_EASE := CAMERA_LOOK_AHEAD_EASE * 0.4

## How fast she must be going, as a share of her walk, for the growing lead (`LeadGrowth`) to read it as going
## a way at all. Low enough for her walk straight up the screen, which is seen to be slower.
const GOING_AT := 0.3

## `_update_view()` selects one of eight upright projections, indexed clockwise from east. Each
## 22.5° boundary has a five-degree hold so float noise cannot chatter the artwork while the
## physical facing remains continuous — `EightDirection.SECTOR_DEGREES` and
## `EightDirection.HYSTERESIS_DEGREES`, the same selector `CrowdAgent`'s walkers now share.

## Baked region names rather than `preload()`d textures, so the draw side asks for a region of the
## page the rig already holds instead of a second resident copy of a picture that page carries.
## The authoring SVG behind each name lives under `art/`, which the engine ignores, so there is
## nothing to load here even by accident. Each direction has contact A, feet together C, then the
## opposite contact B.
## The escape scene's rig — the baby in her arms, no pram. Drawn in place of `PushingFigure`'s
## whenever the baby is in her arms; see `_carrying_source()`.
const MOTHER_CARRYING_FRONT: Array[String] = [
	"rig/mother_carrying_front_a",
	"rig/mother_carrying_front_c",
	"rig/mother_carrying_front_b"]
const MOTHER_CARRYING_BACK: Array[String] = [
	"rig/mother_carrying_back_a",
	"rig/mother_carrying_back_c",
	"rig/mother_carrying_back_b"]
const MOTHER_CARRYING_SIDE: Array[String] = [
	"rig/mother_carrying_side_a",
	"rig/mother_carrying_side_c",
	"rig/mother_carrying_side_b"]
const MOTHER_CARRYING_FRONT_DIAGONAL: Array[String] = [
	"rig/mother_carrying_front_diagonal_a",
	"rig/mother_carrying_front_diagonal_c",
	"rig/mother_carrying_front_diagonal_b"]
const MOTHER_CARRYING_BACK_DIAGONAL: Array[String] = [
	"rig/mother_carrying_back_diagonal_a",
	"rig/mother_carrying_back_diagonal_c",
	"rig/mother_carrying_back_diagonal_b"]

## The escape scene's rig — the baby in his arms, no pram. Drawn in place of `PushingFigure`'s
## whenever the baby is in his arms.
const FATHER_CARRYING_FRONT: Array[String] = [
	"rig/father_carrying_front_a",
	"rig/father_carrying_front_c",
	"rig/father_carrying_front_b"]
const FATHER_CARRYING_BACK: Array[String] = [
	"rig/father_carrying_back_a",
	"rig/father_carrying_back_c",
	"rig/father_carrying_back_b"]
const FATHER_CARRYING_SIDE: Array[String] = [
	"rig/father_carrying_side_a",
	"rig/father_carrying_side_c",
	"rig/father_carrying_side_b"]
const FATHER_CARRYING_FRONT_DIAGONAL: Array[String] = [
	"rig/father_carrying_front_diagonal_a",
	"rig/father_carrying_front_diagonal_c",
	"rig/father_carrying_front_diagonal_b"]
const FATHER_CARRYING_BACK_DIAGONAL: Array[String] = [
	"rig/father_carrying_back_diagonal_a",
	"rig/father_carrying_back_diagonal_c",
	"rig/father_carrying_back_diagonal_b"]

## Radians of `_walk_phase` per pixel she walks carrying the baby, so her cadence goes with her speed:
## one turn, two steps, is about 70px. Pushing, her step is `PushingFigure`'s.
const GAIT_RATE := 0.09

## One distance-driven turn visits both open contacts with the shared passing pose between them.
const CARRYING_GAIT_LOOP: Array[int] = [0, 1, 2, 1]

const ALERT := "props/alert"
const ALERT_CLOSE := "props/alert_close"
## The baby's own three, which ride over the pram rather than over her. See `Baby.Cue`.
const BABY_ZZZ := "props/baby_zzz"
const BABY_FUSS := "props/baby_fuss"
const BABY_CRY := "props/baby_cry"
## How far above its canvas bottom each baby cue's registration line sits. Only the bottom of
## the lowest stroke falls below that line. `Sprites.draw_standing()` grounds an image on its
## canvas bottom, so the cue is drawn this much lower and the line, not the canvas edge, lands
## on the cue's anchor. Each SVG carries the same number in its own header.
const INDICATOR_BOTTOM_PADDING := {
	BABY_ZZZ: 2.0,
	BABY_FUSS: 3.0,
	BABY_CRY: 7.0,
}

## The baked `AtlasLibrary` groups everything she draws comes from.
##
## **The two parents are two pages and a run loads one of them.** *(PLAYTEST-109: "putting both
## genders in the player atlas is a bit wasteful since it's guaranteed to not use half of it.")*
## The choice is made once per run (`RunState.start_run()`) and `docs/GRAPHICS.md` holds it
## fixed — carrying and texture resolution never reroll it — so the other parent's pictures
## are a page nothing in the run can ever draw. `STROLLER_ATLAS` is what the two share: the pram
## itself, which either parent pushes.
##
## **The marks over her head are on the UI's page.** *(PLAYTEST-109: "the UI and head indicators
## could be combined. also, those are textures that should always be loaded.")* A page is not a
## pass: they are still drawn by their own pass, above her body, and still tinted on their own —
## sharing a page changes neither, because a tint is a colour handed to a draw call and a pass is
## an order of draw calls, and neither is a property of the texture.
##
## The caret and the tildes are `Sprites.draw_caret()` primitives with no texture behind them, so
## no group bakes them.
const MOTHER_ATLAS := &"mother"
const FATHER_ATLAS := &"father"
const STROLLER_ATLAS := &"stroller"
const INDICATOR_ATLAS := &"ui"

## Which parent's page a run draws from. Asked by `main`'s boot as well as by `_ready()`, so the
## answer lives here rather than being spelt out at each call site.
static func parent_atlas(male: bool) -> StringName:
	return FATHER_ATLAS if male else MOTHER_ATLAS

## How far above her head the warning mark floats, and how fast it flashes. She is 46px tall,
## so this clears her head by a few pixels and no more: at 68 the mark drifted far enough up
## the screen to read as belonging to whatever was standing behind her, which for a cue that
## means "this is about *you*" is the one thing it must not do.
const ALERT_HEIGHT := 54.0
const ALERT_FLASHES_PER_SECOND := 4.0
## The "too close" mark flashes faster, because it is the one that means *now*.
const CLOSE_FLASHES_PER_SECOND := 7.0

## How far above the pram the baby's own cue floats, and how far to one side when the pram is on
## her own axis — walking towards or away from the viewer, where "above the pram" is also over
## her legs or over her head. The second of those is where the exclamation mark lives, and **two
## cues in one column collide**: the mark means *this will end your day*, and a cue about the meter
## that can be read as part of it takes that meaning away from it.
##
## The lift clears the pram's own art: the top of the hood is 29 or 30px over its ground point, by the
## view, so the cue floats 6 or 7px over it. Over her head it keeps `BABY_CUE_LIFT - PRAM_ART_HEIGHT`,
## 6px, from `FIGURE_HEIGHT` (`baby_cue_lift()`). The lift and
## the step aside are set by looking: any less and the cue is inside the hood and reads as clutter
## on the pram, and with no lateral step it is over her chest walking south and over her head
## walking north.
const BABY_CUE_LIFT := 36.0
const BABY_CUE_ASIDE := 34.0
## Slow, because it is a state rather than an alarm; the two urgent ones flash and the two
## calm ones do not. The zzz breathes instead, which is a sleeping baby and not a warning.
const BABY_CUE_FLASHES_PER_SECOND := 2.0
const BABY_CUE_BREATH := 2.0

## The two things that can be true about the ground she is standing on. The danger vocabulary has
## exactly these and no more — a third level would be a number again.
enum Alert {
	NONE,
	## *This spot is about to be bad; move.* A telegraph whose radius already covers her, or a
	## car closing on the lane she is standing in.
	SOON,
	## *It is bad now and you are in it.* Something lethal is live and she is inside its reach
	## with one step left to make. This is the cue that lets every other one be quieter.
	NOW,
}

@onready var _camera: Camera2D = $Camera2D
## The baby rides in the pram and the rig draws itself, so the rig asks her what to draw. Null
## in a test rig built without one, which is why every use is guarded.
@onready var _baby: Baby = get_node_or_null("Baby")
## The pram's own body, kept on the circumference of her own circle — see `PRAM_BODY_RADIUS`'s doc
## for why this is a second `CollisionShape2D` on the same rig rather than one wider combined
## radius. Null in a test rig built without one.
@onready var _pram_collision: CollisionShape2D = get_node_or_null("PramCollisionShape2D")

var _facing := Vector2.DOWN

## The way she faces, the last way she moved or was turned.
func facing_direction() -> Vector2:
	return _facing

## The direction she is being steered this physics frame (`steering_direction()`).
var _steering := Vector2.ZERO

## The direction she is being steered this physics frame — the movement input after a capture's
## lock and a flight's redirection, zero when nothing is pressed. Unlike `velocity`, it still says
## where she is going when a wall stops her, which is what a push is: `PosterWalls` asks it to tell
## a heading pressed into a postered wall from one walking past it.
func steering_direction() -> Vector2:
	return _steering

## Bound by Main before the first drawing (`draw_as_father()`); reset, pause and carrying never
## choose it again.
var _is_male := false
## The run's parent pushing the stroller as they are drawn, and how far their step has come.
var _pushing := PushingFigure.new(false)

## Which parent she is drawn as, the father when `male` and the mother otherwise: told once by
## `main` as it makes her, before she enters the tree and takes her parent's page (`_enter_tree()`).
func draw_as_father(male: bool) -> void:
	_is_male = male
	_pushing = PushingFigure.new(male)
	_pushing.step_at(_step_rate)

## How much quicker she steps than her legs ask, pushing the stroller at a walk (`step_at()`).
var _step_rate := Vector2.ONE

## Has her step `rate` times as quickly, sideways (x) and up and down the screen (y), when she walks with
## the stroller (`PushingFigure.step_at()`): `main` hands her `--step-rate` as it makes her.
func step_at(rate: Vector2) -> void:
	_step_rate = rate
	_pushing.step_at(rate)

## The parent page `_ready()` took a reference on, so `_exit_tree()` gives back the same one even
## if `_is_male` were ever written afterwards. Empty before she is ready, which is why releasing it
## is safe only from `_exit_tree()`, which cannot run before `_ready()` has.
var _parent_atlas: StringName = &""
## The baked atlas pages she draws from (`AtlasLibrary`), handed by `main` before she enters the
## tree (`use_atlas()`); a stroller nobody handed one (a suite's) makes its own when she first
## enters the tree.
var _atlas: AtlasLibrary = null

## The atlas pages she draws from from now on (`_atlas`), handed by `main` as it makes her.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

## The escape scene's carrying rig: the baby in the parent's arms instead of ahead in the pram.
## Set once by `main` as the escape's first world is built, before she is ever drawn; nothing ever
## flips it back, so there is no case of switching mid-walk to account for. Her collision circle is
## unchanged either way — see `_shape`'s own doc.
var _carrying := false

## Whether the baby is in her arms instead of ahead in the pram.
func is_carrying() -> bool:
	return _carrying

## Puts the baby in her arms: the escape scene's rig, which `main` hands her as it builds the escape's
## first world.
func use_carrying_rig() -> void:
	_carrying = true

## The map of the world she walks (`WorldMap`), handed in by whoever puts her in it (`set_map()`).
## Asked every physics frame whether her *current* position sits on a flight of stairs
## (`WorldMap.slope_dir_at()`: `+1` descending toward east, `-1` toward west, `0` off any flight),
## so a sideways press is turned along the slope — see `_redirect_along_a_flight()`. Only the
## building has flights; the city's map and open ground, which a rig that names no map stands her
## on, answer `0` everywhere.
var _map := WorldMap.open_ground()

## Puts her on `map`, the world she walks from now on: `main` as each world is built and she is
## put into it, a test for the map it stands her on.
func set_map(map: WorldMap) -> void:
	_map = map

## Her own ground shape and the pram's, which their shadows are cast from (`_cast_shadows()`) — 9px
## and 12px, the same two numbers the shadow always used. Fixed rather than computed in a `setup()`, since
## neither figure changes size. **Not the same datum as the scene's own collision body**: the
## `CircleShape2D` on `scenes/player/stroller.tscn`'s `CollisionShape2D` is one combined physics
## radius for the whole rig, `Tuning.PLAYER_BODY_RADIUS` (14px) — already checked against the
## scene by `tests/test_stroller.gd`'s `_test_the_pram_is_the_size_the_rules_think_it_is` — and
## nothing here touches it. `_pram_shape`'s own 12px radius still sizes the pram's shadow, cue
## and field, which all stand where its art does (`pram_draw_offset()`); the pram's *collision* body
## is a separate, smaller datum — see `pram_body_shape` below.
var _shape := GroundShape.point(9.0)
var _pram_shape := GroundShape.point(12.0)
## `--polygon-shadows`: her shadow and the pram's are filled polygons inside her own drawing
## (`GroundShape.shadow_outline()`, filled by `_fill_shadow()`) and she builds no `GroundShadow`.
## Read off her library (`AtlasLibrary.draws_shadows_as_polygons()`) when she is ready.
var _polygon_shadows := false

## Her shadow and the pram's, each a child drawn on the shadow layer from its picture
## (`GroundShadow`), built in `_ready()` from her library. Shadows belong to the ground plane, so
## the layer puts both under every figure standing on it, hers included.
var _shadow: GroundShadow = null
var _pram_shadow: GroundShadow = null

## The node her marks are drawn on, the baby's cue and the exclamation mark: a child drawn on
## `DrawLayer.Layer.WARNING`, over the buildings, which sort among the entities with her. A mark
## is read wherever she stands, and a building she stands beside or behind draws over everything she
## is drawn with (docs/CITY.md, "Rendering"): the baby's cue stands `BABY_CUE_ASIDE` out from the pram.
var _marks: Node2D = null

## Her own ground shape, which the debug overlay draws as her shadow's outline.
func shape() -> GroundShape:
	return _shape

## The pram's ground shape, which the debug overlay draws as the pram's shadow's outline.
func pram_shape() -> GroundShape:
	return _pram_shape

## The pram's own body radius, smaller than `_pram_shape`'s 12px — **8px is the pinned
## recommendation, open to overturn** if the far half still reads as too much or too little to
## clip through. `PramCollisionShape2D`'s centre sits on the circumference of her own body
## (`Tuning.PLAYER_BODY_RADIUS`, 14px out along `_facing`) rather than at the pram's drawn
## presentation offset — *(PLAYTEST-57: "place the center of the stroller hitbox at the circumference
## of the player hitbox", "and don't make it too big")* — so the pram's far half overlaps whatever
## it meets and she can stand against a wall while the pram no longer clips through a corner whole.
## `scenes/player/stroller.tscn`'s own `CircleShape2D` on `PramCollisionShape2D` carries this same
## number; `tests/test_stroller.gd` checks the scene against it directly, the same way its
## `_test_the_pram_is_the_size_the_rules_think_it_is` does for her own body.
const PRAM_BODY_RADIUS := 8.0

## The ground she stands on now, her stroller's with it unless she carries the baby: what a vehicle must not touch
## (`VehicleTouch`).
func ground() -> HerGround:
	if _carrying:
		return HerGround.new(global_position)
	return HerGround.new(global_position, global_position + _facing * Tuning.PLAYER_BODY_RADIUS, PRAM_BODY_RADIUS)

## The current eight-direction projection, shared by both draw calls so mother and pram cannot
## disagree about which way the rig faces. Starts south to match the default `_facing`.
var _view_direction := 2
var _walk_phase := 0.0
## How long her own movement input stays ignored, set by `detain()`. Velocity is not touched here —
## it runs out through the ordinary friction the same as letting go of every key would, which is
## what makes a capture look like stopping rather than like being frozen. See `chatting_mother`.
var _detained_for := 0.0
## The heading and speed the game walks her by (`lead()`); a zero heading while her own input steers.
var _led_heading := Vector2.ZERO
## Whether the game has her by the hand, kept apart from the heading so that no heading can read as
## *not led* while her collision mask is away.
var _led := false
var _led_speed := 0.0
## Whether she has taken a step of her own since `reset_at()` put her down: moved from where she stood by her
## own input; pressing into a wall turns her and moves her nowhere, and `lead()` is the game's walk, so neither is
## one. Her
## view's look-ahead is for where she is going, so it stays at nothing until then.
var _has_stepped := false
## The collision mask she had before `lead()` took it away.
var _mask_before_the_lead := 0
## Deflection from being walked into, decaying like any other velocity. Kept apart from
## `velocity` so an input frame cannot quietly erase it.
var _shove := Vector2.ZERO
## How quickly a deflection runs out, in px a second each second: a bump moves her under 3 px. Its own number and not
## `Tuning.FRICTION`, since how far somebody knocks her has nothing to do with how quickly she stops.
const _SHOVE_RUNS_OUT := 900.0
## The loudest warning raised this frame, and how long is left on it. Several systems can warn
## her at once — the traffic, an event telegraphing on top of her — so it is a *level with a
## hold* rather than a boolean somebody owns: the last caller to say "no" must not be able to
## clear a warning another one has just raised.
var _alert := Alert.NONE
## Whether the exclamation mark is taken down (`mute_alert()`), as on a lost day's beat.
var _alert_muted := false
var _alert_left := 0.0
var _alert_phase := 0.0
## Who raised what is currently up, so that a system can take *its own* warning down early
## without being able to touch anybody else's. See `stand_down()`.
var _alert_source := &""

## The point the camera is easing onto instead of following her — set by `focus_camera_on()`,
## cleared by `release_camera_focus()`. Read by `_update_camera()`, the only place any of this
## group is used.
var _camera_focused := false
## The shake of her view an explosion close by gives (`shake_the_view()`), and how much of the
## camera's offset is that shake this tick, taken off before the next tick's follow.
var _shake := ViewShake.new()
var _shaken_by := Vector2.ZERO
var _camera_focus_point := Vector2.ZERO
## Where the current ease started and how long it has been running — smooth-stepped over
## `CAMERA_EASE_SECONDS` rather than snapped, whether easing onto a focus or back to her.
var _camera_ease_from := Vector2.ZERO
var _camera_ease_elapsed := 0.0
## Whether the camera is easing back to her after a focus ended, as opposed to the ordinary
## per-frame follow `_update_camera()` gives her while walking — the one flag that keeps the two
## from fighting over `_camera.global_position` in the same frame.
var _camera_easing_back := false
## Whether the camera smooths its own follow when it is hers rather than parked on a focus.
## `focus_camera_on()` switches smoothing off for the duration and this is what it is switched
## back to, so the setting lives in the scene and never in two places.
var _camera_smoothing_when_free := true

## Takes her three groups each time she enters the tree, the other half of `_exit_tree()`'s
## release. **On entering, not in `_ready()`**, because she can leave the tree and come back:
## the escape moves her from the building to the city (`main._build_the_escape_city()`), and
## `_ready()` runs only once in a node's life while `_exit_tree()` runs on every exit, so a pair
## split across the two gave her pages back once more than it took them (the rule
## `Building._enter_tree()` states for the same reason). Three references rather than a load:
## `main`'s boot has already taken every one of these pages and holds them for the life of the
## process, so each of these only bumps a count that proves the page is there while she draws
## from it. **The parent is read here**, and `_exit_tree()` gives back the same one — `_is_male`
## is bound before she enters the tree (`main._make_player()`) and `docs/GRAPHICS.md` holds it
## fixed for the run, so the two can never name different pages.
func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	_parent_atlas = parent_atlas(_is_male)
	_atlas.acquire(_parent_atlas)
	_atlas.acquire(STROLLER_ATLAS)
	_atlas.acquire(INDICATOR_ATLAS)

func _ready() -> void:
	add_to_group("player")
	_marks = Node2D.new()
	_marks.name = "Marks"
	DrawLayer.draw_on(_marks, DrawLayer.Layer.WARNING)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_polygon_shadows = _atlas.draws_shadows_as_polygons()
	if not _polygon_shadows:
		_shadow = GroundShadow.new(_atlas)
		add_child(_shadow)
		_pram_shadow = GroundShadow.new(_atlas)
		_pram_shadow.name = "PramShadow"
		add_child(_pram_shadow)
		# Moved between two ticks (`_stand_the_shadows()`), so they are never drawn between two places.
		_shadow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_pram_shadow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_cast_shadows()
	if _pram_collision:
		_pram_collision.disabled = _carrying
	# The camera's own smoothing is the scene's, read once here, and a focus can switch it off
	# without owning the default: `_camera_smoothing_when_free` is what it returns to.
	_scene_smoothing = _camera.position_smoothing_enabled
	_camera.position_smoothing_speed = CAMERA_SMOOTHING
	_camera_smoothing_when_free = _scene_smoothing
	# After the camera, so each tick it reads the place the camera's own step made.
	_tick_place = CameraTickPlace.new(_camera)
	_tick_place.name = "CameraTickPlace"
	add_child(_tick_place)
	if _camera_mode_handed:
		_apply_the_camera_mode()

## The camera's smoothing as `scenes/player/stroller.tscn` sets it, which a drawn camera has.
var _scene_smoothing := true

## **Whether her camera sits exactly on where the tick put it, or eases and interpolates the way a
## drawn picture wants.** The drawn camera (the default, the scene's smoothing and physics
## interpolation) sits between two ticks by how far into the next one the frame is, so where it
## looks from at the top of a tick is a fact of the frame's wall-clock timing. What she can see is
## read from that place only where nothing hands the manager a view focus (`view_centre_of()`); the game
## does (`view_place_of_the_tick()`), so what she can see is decided from the place her camera held on
## the tick, and two runs of one day stand every event where the other does with either camera. The
## steady camera (smoothing and interpolation off) looks from the tick's own place, so a screen
## shows what a headless run plays, and it needs no switch before the camera enters the tree, since
## its smoothing is off. `main` hands the answer of `RunConfig` and the platform: steady where no
## screen is drawn, or where `--steady-camera` asks for it.
func use_a_steady_camera(steady: bool) -> void:
	_steady_camera = steady
	_camera_mode_handed = true
	if is_node_ready():
		_apply_the_camera_mode()

## Whether her camera is the steady one (`use_a_steady_camera()`), applied once she is ready.
var _steady_camera := false
## Whether a caller has handed the camera mode at all: a her nobody hands one keeps the camera as
## the scene made it.
var _camera_mode_handed := false

func _apply_the_camera_mode() -> void:
	_camera.position_smoothing_enabled = _scene_smoothing and not _steady_camera
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if _steady_camera \
			else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_camera_smoothing_when_free = _camera.position_smoothing_enabled

## Hands all three of her groups back — the other half of `_enter_tree()`'s own acquire. **A
## reference taken and never released is a page held at shutdown**, so nothing here waits for it
## to be asked for again. A second rig alive at the same time would simply hold a second
## reference on the same page rather than lose it, since `AtlasLibrary` counts references rather
## than owners; there is
## never more than one of her in a running game. In the running game none of these three drops a
## page: the boot's own residency is still holding each of them underneath her.
func _exit_tree() -> void:
	_atlas.release(_parent_atlas)
	_atlas.release(STROLLER_ATLAS)
	_atlas.release(INDICATOR_ATLAS)

## Takes her out of the world without taking her out of the tree, for the title screen's attract
## mode: the home and the street in front of it, with nobody in it.
##
## **Leaving the `player` group is the whole of it**, and it is worth being explicit about why that
## is the right switch rather than one more flag. Everything that happens *to* her is reached
## through that group and nothing else is: `EventManager`, handed her, streams, places what the
## director owes, tells the events where she is, warns her about the ground she is on and checks the
## hard fails only while she is in it (`EventWorld.has_player()`); the crowd, the poster walls and the
## blackout are handed her only when the day is engaged (`WorldSimulation.meet_her()`), so behind
## the title the crowd has nobody to bump, honk at or run over and no crew pastes for her. Out of
## the group, none of it can fire — so a lethal thing on the doorstep cannot end a day nobody is
## playing, and the city in the background is genuinely only a city.
##
## **Her camera stays behind, and it has to keep running.** The view is hers, and the shot the title
## screen wants is the one she would be looking at on the first morning — but the title stops the
## day, which stops her, and `position_smoothing_enabled` is applied in the **camera's own** process
## callback. A paused camera therefore never travels to the thing it is following: it stays at the
## world origin, clamped to the corner of the boundary wall, while the whole crowd walks about the
## doorstep a thousand pixels off-camera — an empty title screen, with nothing whatever wrong with
## the thing it is supposed to be showing.
##
## What is *not* the reason, having been checked rather than assumed: hiding a `Node2D` does not
## deactivate a `Camera2D` under it. `visible` is all this needs to be.
func stand_aside() -> void:
	remove_from_group("player")
	visible = false
	_camera.process_mode = Node.PROCESS_MODE_ALWAYS
	_tick_place.process_mode = Node.PROCESS_MODE_ALWAYS
	_camera.reset_smoothing()

## The opening in a house's wall she is coming out through, in world px, down to the wall's foot; empty when
## she is coming out of none.
var _doorway := Rect2()
## Where the engine draws her from, towards where she is, between two ticks: her place as the last tick began, or
## where she was last put outright.
var _drawn_from := Vector2.ZERO
## How dark she is drawn deep inside the house, and at the wall's foot no more.
const INDOORS := Color(0.3, 0.3, 0.38)
const _DOORWAY_SHADER := preload("res://assets/shaders/doorway.gdshader")

## The material that hides her behind the wall round a doorway, drawn once before play so that no frame of
## it compiles the shader.
static func doorway_material() -> ShaderMaterial:
	var through := ShaderMaterial.new()
	through.shader = _DOORWAY_SHADER
	return through

## **Puts her at `inside`, behind the wall `doorway` is in**, to walk out through it (`DoorStepOut`): until
## she is drawn with her feet past the wall's foot she is drawn over the house, but only where the doorway shows
## her, out of the dark of the hall into the day's light. She is in the picture and not in the world yet:
## `step_back_in()` is the day's start.
func come_from_behind(doorway: Rect2, inside: Vector2) -> void:
	_doorway = doorway
	global_position = inside
	var through := doorway_material()
	through.set_shader_parameter("opening",
			Vector4(doorway.position.x, doorway.position.y, doorway.end.x, doorway.end.y))
	material = through
	_marks.visible = false
	visible = true
	_reset_interpolation_if_shown()
	DrawLayer.draw_on(self, DrawLayer.Layer.WARNING)
	_come_through_the_doorway()

## Lights her as she comes to the doorway, and draws her like anybody in the street once she is through. **Through
## is both ends of the way she is drawn on past the wall's foot**, where she was as the last tick began as well as
## where she is: the engine draws her between the two, and in the street a picture of her with her feet behind the
## foot has the house sorted over it.
func _come_through_the_doorway() -> void:
	if not _doorway.has_area():
		return
	if minf(_drawn_from.y, global_position.y) <= _doorway.end.y:
		self_modulate = INDOORS.lerp(Color.WHITE,
				clampf(inverse_lerp(_doorway.position.y, _doorway.end.y, global_position.y), 0.0, 1.0))
		return
	_doorway = Rect2()
	self_modulate = Color.WHITE
	material = null
	_marks.visible = true
	DrawLayer.draw_on(self, DrawLayer.Layer.ENTITIES)

## And back in, when the day starts. The camera goes back to being part of the game, so that a real
## pause stops the view moving along with everything else.
func step_back_in() -> void:
	if not is_in_group("player"):
		add_to_group("player")
	visible = true
	_camera.process_mode = Node.PROCESS_MODE_INHERIT
	_tick_place.process_mode = Node.PROCESS_MODE_INHERIT

## **Whether anything of her, or of the pram, is drawn over `area`** (world px) in this picture: the part of each
## picture the atlas holds (what has anything on it and the pixel the bake keeps round that,
## `AtlasLibrary.region()`), where the engine draws her between two ticks. What her street door waits on before it
## shuts (`DoorOpening`).
func draws_over(area: Rect2) -> bool:
	var drawn := pose(clampf(_pace(), 0.0, 1.6))
	var at := _drawn_from.lerp(global_position, DrawnStep.into_the_tick(self))
	if _inked(drawn.parent_texture(), at + drawn.parent_foot, drawn.mirrored).intersects(area):
		return true
	return not _carrying and _inked(drawn.pram_texture(), at + drawn.pram_foot, false).intersects(area)

## Where the page's part of a picture standing on `foot` lands: the picture's empty rows and columns, the region's
## margin (`AtlasLibrary.region()`), left out.
static func _inked(texture: AtlasTexture, foot: Vector2, mirrored: bool) -> Rect2:
	var canvas := Sprites.standing_rect(foot, texture.get_size())
	var inked := Rect2(canvas.position + texture.margin.position, texture.region.size)
	if mirrored:
		inked.position.x = 2.0 * foot.x - inked.end.x
	return inked

func _physics_process(delta: float) -> void:
	_drawn_from = global_position
	var input_dir := input_she_moves_by()
	if _detained_for > 0.0:
		_detained_for = maxf(0.0, _detained_for - delta)
		# Ignored rather than read: the run key doing nothing during a capture falls out of this
		# for free, since `top_speed` below is only ever reached through a nonzero `input_dir`.
		input_dir = Vector2.ZERO
	input_dir = _redirect_along_a_flight(input_dir)
	var top_speed := Tuning.RUN_SPEED if Input.is_action_pressed("run") else Tuning.WALK_SPEED
	if is_led():
		input_dir = _led_heading
		top_speed = _led_speed
	_steering = input_dir

	if input_dir != Vector2.ZERO:
		velocity = eased(_map.ground_rule().travel(), velocity, input_dir, top_speed, delta)
		_turn_toward(input_dir.normalized(), delta)
	else:
		velocity = eased(_map.ground_rule().travel(), velocity, Vector2.ZERO, 0.0, delta)
	_update_view()
	if _pram_collision:
		# Unsquashed, unlike `pram_draw_offset()`: the collision body stays in the plain 2D plane
		# every other body in the game collides in, on the circumference of her own
		# `Tuning.PLAYER_BODY_RADIUS` circle rather than out at the pram's drawn position.
		_pram_collision.position = _facing * Tuning.PLAYER_BODY_RADIUS
	_cast_shadows()
	var before_the_slide := global_position
	move_and_slide()
	_went = (global_position - before_the_slide) / delta
	# A step is a move her own steering made: not a turn against a wall, and not one the game's hand led
	# her, as out of her door, where the view follows her with no lead to take back as she turns.
	if input_dir != Vector2.ZERO and not is_led() and not global_position.is_equal_approx(before_the_slide):
		_has_stepped = true

	_come_through_the_doorway()

	# The deflection is moved separately rather than added to `velocity`, which stays what she
	# is steering. Folding it in would have made `is_idle()` and `run_excess_ratio()` — the two
	# questions the baby asks the rig — answer for the crowd rather than for the player.
	if _shove != Vector2.ZERO:
		move_and_collide(_shove * delta)
		_shove = _shove.move_toward(Vector2.ZERO, _SHOVE_RUNS_OUT * delta)
	# Stride cadence is driven by the ground covered, so it stays in step at any speed and whichever way she goes.
	if _carrying:
		_advance_walk_phase(current_speed() * delta)
	else:
		_pushing.cover(velocity * delta, _runs_at(_pace()), _map.ground_rule().travel())
		_stand_the_shadows()

	_alert_phase = wrapf(_alert_phase + delta, 0.0, 1.0)
	_alert_left = maxf(0.0, _alert_left - delta)
	if _alert_left <= 0.0:
		_alert = Alert.NONE
	_update_camera(delta)
	queue_redraw()

## **Her velocity as seen, one tick of `delta` on from `from`**: toward `heading`, her steering, at `speed` px of ground
## a second, or toward standing with no heading, as quickly as `Tuning.quickness()` says. She goes the way she is
## steered on the screen, and speeds up, goes and slows over the ground she covers (`travel`, `GroundRule.travel()`), so
## up the screen she is seen to go slower by the share of speeds and takes as long to get there. What a movement script's
## plan works her walk out by too (`WalkPlan`).
static func eased(travel: UnshortenedGround, from: Vector2, heading: Vector2, speed: float, delta: float) -> Vector2:
	var going := travel.of_seen(from)
	var wanted := travel.of_seen(travel.step(heading, speed))
	var rate := Tuning.quickness(going, wanted)
	return travel.seen(going.move_toward(wanted, rate * delta))

## **Walking with the stroller, she is drawn anew in every drawn frame**, since the engine draws her between
## two ticks and the picture of her step goes with the ground she is drawn on
## (`PushingFigure.show_between_ticks()`). Standing, running and carrying she changes with a tick alone.
func _process(_delta: float) -> void:
	if _carrying or not PushingFigure.walks(_pace(), _runs_at(_pace())):
		return
	_pushing.show_between_ticks(DrawnStep.into_the_tick(self))
	_stand_the_shadows()
	queue_redraw()

## Her speed over the ground, over her walking speed.
func _pace() -> float:
	return current_speed() / Tuning.WALK_SPEED

## Whether she runs at `gait`, a share of her walking speed: `run_excess_ratio()`'s answer, which everything
## drawn of her asks.
static func _runs_at(gait: float) -> bool:
	return _run_excess_at(gait * Tuning.WALK_SPEED) > 0.0

## Puts her shadow and the pram's with the two as they are drawn (`PushingFigure.off_their_ground()`), by
## moving the nodes and not by casting them again, so nothing is redrawn for it.
func _stand_the_shadows() -> void:
	if _polygon_shadows:
		return
	var off := _pushing.off_their_ground(_pace(), _runs_at(_pace()))
	_shadow.position = off
	_pram_shadow.position = off

## Her shadow under her and the pram's under the pram where it is drawn this frame, or none while
## she carries the baby in her arms and there is no pram. A cast that moved nothing redraws nothing.
func _cast_shadows() -> void:
	if _polygon_shadows:
		return
	_shadow.cast(_shape.shadow_ovals(Vector2.ZERO))
	_pram_shadow.visible = not _carrying
	_pram_shadow.cast(_pram_shape.shadow_ovals(pram_draw_offset()))

## On a diagonal flight tile, a sideways press walks the slope rather than the screen axis it was
## pressed on — *(2026-09-10, playtest 55: "holding right or left on the switchback stairs moves
## the player diagonally")*. Her map's `slope_dir_at()` answers `+1` on a tile descending toward
## east, `-1` toward west, `0` everywhere else (including a flat landing and every tile outdoors);
## off a flight `raw` is returned unchanged.
##
## The redirection reads only `raw.x`'s **sign**, never its `y` component or which device pressed
## it — key, tap and joystick share this one call. Pressing *toward* the flight's own descending
## side (`sign(raw.x) == slope`) walks toward its lower end; pressing the other way climbs toward
## its upper end; a press with no horizontal component (`raw.x == 0`, including a pure up/down
## press) moves nowhere, since there is no floor beside the tread to step onto. The result keeps
## `raw`'s own magnitude, so an analog joystick still climbs or descends at partial speed.
func _redirect_along_a_flight(raw: Vector2) -> Vector2:
	var slope := _map.slope_dir_at(global_position)
	if slope == 0:
		return raw
	if raw.x == 0.0:
		return Vector2.ZERO
	var sign_matches := 1.0 if signf(raw.x) == signf(slope) else -1.0
	return Vector2(slope, 1.0).normalized() * sign_matches * raw.length()

## Locks her own movement input for `seconds` — the one mechanic in the catalogue that takes the
## controls away rather than costing a meter. Called by `EventManager` the frame `chatting_mother`
## decides a conversation has started.
##
## **Takes the longest hold rather than adding them**, the same rule `warn()` uses for the mark: two
## captures can only ever mean one of them is spent trying to start while the other is already
## running, and `EventDef.validate()` refuses a second conversation on an instance that has already
## had one, so this is a defensive maximum rather than something play can actually reach.
##
## Velocity is untouched — it runs out through `Tuning.FRICTION` in `_physics_process`, exactly as
## it would if every key had simply been let go, and the pause menu and the run key are both
## unaffected: pausing stops physics for everybody, and holding run buys nothing when no direction
## is ever read.
func detain(seconds: float) -> void:
	_detained_for = maxf(_detained_for, seconds)

## Whether her own movement input is currently being ignored. For the telemetry, which has to be
## able to tell a capture apart from a player who is simply not moving.
func is_detained() -> bool:
	return _detained_for > 0.0

## Whether the game has her by the hand (`lead()`).
func is_led() -> bool:
	return _led

## **The game walks her on by herself**: she goes `heading` at `speed` px of ground a second whatever is held, through
## anything that would stop her, the map's boundary walls included, since the escape's end walks her
## past the map's edge into the tunnel or across the bridge (`EscapeWalkIn`). Her body, her gait,
## her view and her camera are the ordinary ones; only the steering and the ground are not hers.
## Asked every tick the walk goes on; `release()` gives her back. Her collision mask is put away
## for it and restored there, whatever the heading; at no speed she stands still at once, led, turning to it.
func lead(heading: Vector2, speed: float) -> void:
	if not is_led():
		_led = true
		_mask_before_the_lead = collision_mask
		collision_mask = 0
	_led_heading = heading.normalized()
	_led_speed = speed
	if speed <= 0.0:
		velocity = Vector2.ZERO

## Darkens what hangs over her, `share` of the way to nothing (0 for none of it): the baby's cue, her exclamation mark and
## her thought, whatever of hers is on the warning layer. That is over the stone of the tunnel she is walked into, where the
## dark that lies over her cannot reach them.
func go_into_the_dark(share: float) -> void:
	var left := 1.0 - clampf(share, 0.0, 1.0)
	for child in get_children():
		var hanging := child as CanvasItem
		if hanging != null and DrawLayer.is_drawn_on(hanging, DrawLayer.Layer.WARNING):
			hanging.self_modulate = Color(left, left, left, left)

## Hands her back to her own input and her own ground after `lead()`, standing still.
func release() -> void:
	if not is_led():
		return
	collision_mask = _mask_before_the_lead
	_led = false
	_led_heading = Vector2.ZERO
	velocity = Vector2.ZERO

## A checkpoint's own *"gone inside"* — called by a `detains_again()` event instance the frame its hold
## starts, on the same `visible` switch `stand_aside()` uses for the same reason: hiding a
## `Node2D` does not touch physics, the meters, `is_detained()`'s own lock, or the `Camera2D`
## riding under it, so the day keeps advancing around a mother the player simply cannot see for a
## moment. The pram, its cue and the alert mark are all drawn from `_draw()`, so one switch is all
## "hidden with her" needs.
func hide_for_inspection() -> void:
	visible = false

## The other half, called the frame the hold ends, the frame after `teleport_to()` has already put
## her on the far side — see that function's own doc for why the two are split across a physics
## and a drawn frame the way they are, and why the order here is "moved, then shown". `visible` is
## set first, so `_reset_interpolation_if_shown()` below is the reset that actually lands — see
## its own doc for the mechanism.
func show_after_inspection() -> void:
	visible = true
	_reset_interpolation_if_shown()
	_stand_still_after_the_hold()

## **Being let out leaves her standing still unless an input was held through the hold**
## *(2026-10-10, the player: "let's reset the movement to 0 when leaving so the player has a
## choice"; corrected 2026-10-11, #697: "if I don't lift my finger during the move I don't expect
## the movement to get reset", and for a key: "If I don't lift it I expect it to remain active")*.
## The teleport zeroes her velocity; whatever the controls still hold then accelerates her again on
## the next frame. A key, a finger and a joystick drag held through the hold are all still read, so
## they keep steering her. One lifted during the hold is already gone from `Input.get_vector()`, so
## she stands still. A heading a tap or a drag locked in whose finger is up is dropped by the
## controls, since its action stays pressed with nothing holding it: she says she was let out
## (`let_out_of_the_hold`), and whoever builds the controls connects it to them (`main`, to
## `TouchControls.stand_still_after_hold()`).
func _stand_still_after_the_hold() -> void:
	velocity = Vector2.ZERO
	let_out_of_the_hold.emit()

## The held input as she moves by it, the way she heads on the screen. **What is pressed is a heading on the ground**
## (`Input.get_vector()`), shown as the ground is by the share of speeds (`GroundRule.travel()`): two arrow keys held
## together walk her as far across as up on the ground, so on the screen less far up. Whatever steers her toward a point
## on the screen presses `press_for()` instead. Read-only, for the telemetry's blocked watch and the joystick's knob too,
## which must show the heading she walks.
func input_she_moves_by() -> Vector2:
	return _map.ground_rule().travel().heading_seen(Input.get_vector("move_left", "move_right", "move_up", "move_down"))

## What to press for her to walk `heading` on the screen: the same way on the ground, as long. For a finger, which she
## goes exactly where it points (`TouchControls`), and for the rigs that walk her toward a point.
func press_for(heading: Vector2) -> Vector2:
	return _map.ground_rule().travel().heading_of_seen(heading)

## Resets physics interpolation on her own body, but only where the reset can do anything.
##
## **Godot silently skips a `reset_physics_interpolation()` call made while `is_visible_in_tree()`
## is false**, for the node itself or for any ancestor — not the node's own `visible`, which can
## read `true` while an ancestor's `false` still hides it in the tree. She has sat at the door, not
## moving, for the whole hold, so the interpolated pair a hidden `Node2D` still carries underneath
## is her position going in, twice over. `teleport_to()` calls this while a door's release still
## has her hidden — a documented no-op there — and `show_after_inspection()` calls it again a line
## after setting `visible = true`, which is the one that actually collapses the pair: without it,
## the first frame drawn once she reappears still blends from the door toward the release point,
## briefly reading as *at the door, then teleported* — shorter than the un-hidden slide this whole
## mechanism exists to prevent, but not gone. `reset_at()` calls this the same way, after its own
## `visible = true`, for a day boundary that lands mid-hold.
func _reset_interpolation_if_shown() -> void:
	_drawn_from = global_position
	if is_visible_in_tree():
		reset_physics_interpolation()

## `focus_camera_on()`'s own reset, forced through even though she is already hidden by the time
## it runs.
##
## **The `Camera2D` rides under this body, and `is_visible_in_tree()` still walks the real parent
## chain regardless of `top_level`** — `top_level` decouples the camera's *transform* from hers and
## nothing else, so `CheckpointController.check_detentions()`'s `hide_for_inspection()` (called
## one line before `focus_camera_on()`, in a file this fence does not own) makes the camera
## exactly as hidden-in-tree as she is, whatever the camera's own `visible` says. A plain
## `_camera.reset_physics_interpolation()` here would be the identical silent no-op
## `_reset_interpolation_if_shown()` exists to avoid above — except there is no later call that
## shows the camera again to catch it the way `show_after_inspection()` catches the body's: the
## world keeps being drawn through her for the whole hold, only her own body goes dark, so the
## reset has to land on this call or not at all.
##
## Toggling `visible` true for the one synchronous call and back is what makes it land: nothing is
## drawn between one call and the next frame, so the toggle is never itself seen, and
## `is_visible_in_tree()` is true for exactly as long as the reset needs it to be.
func _force_reset_camera_interpolation() -> void:
	if is_visible_in_tree():
		_camera.reset_physics_interpolation()
		return
	visible = true
	_camera.reset_physics_interpolation()
	visible = false

## Where her camera is actually drawing from, in world space.
##
## **Not `Camera2D.global_position`, and the difference is the whole of a jump cut.** That is where
## the camera's *transform* sits; what the player is looking at is that point after
## `position_smoothing_enabled` has finished catching up to it, plus the walking look-ahead in
## `offset`, clamped to the city limits. Every one of the three can be worth a screenful. A camera
## that is not the current one has no screen centre at all — Godot only recomputes it for the one
## being drawn — so its transform is the honest answer there.
func _camera_screen_center() -> Vector2:
	return CameraTickPlace.screen_centre_of(_camera)

## **Where her camera looked from on the last tick**, the place the decisions about what she can see
## are taken against (`StrollerViewFocus`): the camera's place right after its own physics step
## (`CameraTickPlace`), which no drawn frame touches, unlike `view_centre_of()`'s, which the drawn
## camera overwrites with a value between two ticks.
func view_place_of_the_tick() -> Vector2:
	return _tick_place.where()

## **How far her drawn camera can stand from `view_place_of_the_tick()`**, per side, in world px
## (`CameraTickPlace.margin()`): what a thing placed out of her sight is placed beyond.
func view_margin_of_the_tick() -> float:
	return _tick_place.margin()

## Held from `_ready()`: a node that runs after the camera's step.
var _tick_place: CameraTickPlace

## Where the camera is drawing from for `player`, the one rule everything that asks what she can
## see shares: her own camera's `_camera_screen_center()` for a `Stroller`, and the body's own
## position for anything with no camera (a rig).
static func view_centre_of(player: Node2D) -> Vector2:
	var stroller := player as Stroller
	return stroller._camera_screen_center() if stroller else player.global_position

## Eases the camera onto `point` instead of following her — a checkpoint's hut or gate,
## currently the only caller — over `CAMERA_EASE_SECONDS`, smooth-stepped rather than
## snapped or slid. `release_camera_focus()` is what hands it back.
##
## **The ease starts from where the camera was drawing, and the camera is put there in the same
## breath.** Two things otherwise happen between this call and the first frame of the ease, and
## both are the jump the player sees. `top_level` stops the camera's transform being composed with
## hers, and Godot keeps the node's *local* position when it does — which is `Vector2.ZERO`,
## the world origin, a whole city away — so every frame drawn before `_update_camera()` next runs
## is drawn from there. And smoothing is applied in the camera's **own** process callback, so even
## once the ease starts writing positions the drawn point is chasing them from wherever the lurch
## left it. So: read the drawn point first, take the look-ahead out of `offset` (the ease owns the
## whole move now, and a leftover offset would arrive beside the hut rather than on it), put the
## camera exactly there, and switch smoothing off for the duration — the ease *is* the smoothing,
## and two of them in series is what made a half-second move read as a cut.
func focus_camera_on(point: Vector2) -> void:
	var drawn_from := _camera_screen_center()
	_camera_smoothing_when_free = _camera.position_smoothing_enabled
	_camera.position_smoothing_enabled = false
	_camera.top_level = true
	_camera.offset = Vector2.ZERO
	_up_reach_now = 0.0
	_growth.reset()
	_shaken_by = Vector2.ZERO
	_camera.global_position = drawn_from
	# Stops a one-tick slide from the old place: `top_level` just changed how this position is
	# computed, and without this the first interpolated frame draws from wherever the camera's
	# transform sat under the old composition. Forced through even though
	# `CheckpointController.check_detentions()` — which this file does not own — has already called
	# `hide_for_inspection()` by the time it calls here: see `_force_reset_camera_interpolation()`'s
	# own doc for why a plain `_camera.reset_physics_interpolation()` would be exactly the silent
	# no-op `_reset_interpolation_if_shown()` guards against above, one level down.
	_force_reset_camera_interpolation()
	_camera.reset_smoothing()
	_camera_ease_from = drawn_from
	_camera_ease_elapsed = 0.0
	_camera_focused = true
	_camera_focus_point = point
	_camera_easing_back = false

## Eases the camera back onto her — the other half of `focus_camera_on()`. The target is her *own*
## `global_position`, read fresh every frame in `_update_camera()` rather than captured here, so a
## release that teleports her mid-ease (`teleport_to()`, the same frame a checkpoint's hold ends)
## still arrives at where she actually ends up rather than where she was caught.
func release_camera_focus() -> void:
	_camera_ease_from = _camera_screen_center()
	_camera_ease_elapsed = 0.0
	_camera_focused = false
	_camera_easing_back = true

## Whether the baby is awake right now — for anything that has to price itself differently by her
## state without ever writing to her meters. `true` with no baby at all, which is what a test rig
## built without one gets: the ordinary behaviour, rather than a silent asleep-shaped one.
func baby_is_awake() -> bool:
	return _baby == null or _baby.is_awake()

## How many times she has been put somewhere outright rather than walked there — `teleport_to()`
## and `reset_at()` each count one. `EventManager`'s walk-under check reads it to tell a door's line
## she walked across from one she was set down across: an inspection's release puts her on the far
## side of that same line, and that is the lawful way through. A count rather than a flag, so no
## reader has to clear it and two readers cannot disagree about whether it has been seen.
var _outright_moves := 0

## How many times she has been put somewhere outright rather than walked there (`teleport_to()`
## and `reset_at()` each count one), for a reader that keeps the count it last saw and compares.
func times_put_down() -> int:
	return _outright_moves

## Puts her at `where` outright — the checkpoint's own teleport, released from a detention on the
## far side of the band she was captured in. Nothing else in this game has ever moved the player;
## everywhere else "where she is" is the honest sum of what she pressed and what the world did to
## it, and a route that could be won by teleporting through a wall would make every closure a
## suggestion.
##
## **Not `move_and_collide()` or `move_and_slide()`.** Both resolve a *displacement* against the
## world she is already touching — the checkpoint's own body is exactly what she is inside of at
## the moment of release, so either would immediately re-collide with the thing she is being moved
## clear of, and a slide along it could walk her back toward the band rather than away from it.
## Setting `global_position` outright is the one honest way to say *this frame, she is simply
## there* — same as `reset_at()` puts her on the doorstep at the start of a day.
##
## Velocity and the shove are both zeroed, not merely left to run out: `_shove`'s own slowing is
## keyed to wherever the last contact pushed it, and a residual one now points at the pavement she
## was just standing on — inside the band she is being released from — so letting it run out would
## carry her straight back in. See `CheckpointController._release_finished_holds()`, the only
## caller.
func teleport_to(where: Vector2) -> void:
	global_position = where
	_outright_moves += 1
	# Stops a one-tick slide from the old place — except while a checkpoint's hold still has her
	# hidden, where `_reset_interpolation_if_shown()` is a documented no-op and
	# `show_after_inspection()`'s own call, a line later, is the one that actually lands. See that
	# function's own doc.
	_reset_interpolation_if_shown()
	velocity = Vector2.ZERO
	_shove = Vector2.ZERO

## Knocks her off her line. Called by `Crowd` when she walks into somebody: the contact
## displaces them both, so a crowd is something she has to steer through rather than walk over.
func shove(impulse: Vector2) -> void:
	# The strongest contact of the frame wins rather than the sum of them, or being caught
	# between two people would fire her out of the crowd.
	if impulse.length() > _shove.length():
		_shove = impulse

## Raises a warning over her head for `seconds`, on behalf of `source`.
##
## Additive rather than a setter, and that is the whole reason it is shaped this way: the crowd
## and the events both watch the ground she is standing on, and a setter would let whichever ran
## second clear what the first had just said. The louder level wins while both are live, and a
## `NOW` never gets quietly downgraded to a `SOON` by a system that cannot see the lethal thing.
##
## An *upgrade* takes the new caller's hold rather than keeping the old one's remainder: a
## `SOON` with a second left becoming a `NOW` that is re-raised every frame is the same mark for
## as long as the `NOW` is true, and a second of leftover `SOON` underneath it is a second of
## the mark meaning nothing.
func warn(level: Alert, seconds: float, source: StringName = &"") -> void:
	if level == Alert.NONE:
		return
	var live := _alert_left > 0.0
	if live and level < _alert:
		return
	var extending := live and level == _alert
	_alert = level
	_alert_left = maxf(_alert_left if extending else 0.0, seconds)
	_alert_source = source

## Takes down a warning `source` raised, and only that one.
##
## The hold on a warning exists to bridge a gap in the thing it warns about — the space between
## two cars in one lane — and it cannot tell that apart from the danger being over. Only the
## system that raised it can, so only that system may lower it: the check on the source is what
## keeps this from being the setter the rule above exists to prevent, because a caller that has
## been outbid by something louder finds nothing of its own to take down.
##
## A mark that stays up after the thing it warns about has gone is not useful; it is the complaint
## about getting the exclamation marks after the fact, one step later.
func stand_down(source: StringName) -> void:
	if _alert_left > 0.0 and _alert_source == source:
		_alert = Alert.NONE
		_alert_left = 0.0

## What is currently over her head: what is drawn there, so none while the beat on a lost day has the
## mark down (`mute_alert()`). For the telemetry observer, which has to be able to say whether she was
## warned before she was killed (it asks in the frame the day ends, before the beat).
func alert_level() -> Alert:
	if _alert_muted:
		return Alert.NONE
	return _alert if _alert_left > 0.0 else Alert.NONE

## How far to one side the baby's cue is stepped, and why it is a function rather than four lines
## inside `_draw`: this is a claim about a *moment*, and nothing that only exists inside a `_draw`
## can be asked about one. The badge's own two questions are static functions for the same reason.
##
## **There is one reason to step aside and it is conditional**, on the two facings that put the
## pram in her column — `_pram_shares_her_column()`. Walking due towards or away from the viewer,
## "above the pram" is also the exclamation mark's column, and that column is only occupied while
## there is a mark in it.
##
## The rule is one rule: *dodge the mark, and only the mark*. Walking south, "above the pram" is
## over her own chest and nothing about that depends on what else is on screen — which is an
## argument for lifting the cue over her head, and that is `baby_cue_lift()`, not for shoving it
## sideways off the thing it is about. Made unconditional it produces the picture nobody wants: a
## sleeping baby, nothing else happening, and a zzz a full body's width to the right of the pram.
##
## It reads `alert_level()` rather than the flash phase: the mark blinks and the cue beside it
## must not hop back and forth in time with it.
func baby_cue_aside() -> float:
	if not _pram_shares_her_column():
		return 0.0
	if alert_level() == Alert.NONE:
		return 0.0
	# Carrying, the bundle has no side to follow: stepping to whichever side she faces would swap
	# the cue from one shoulder to the other every time a turn crossed the vertical.
	if _carrying:
		return BABY_CUE_ASIDE
	return BABY_CUE_ASIDE if _facing.x >= 0.0 else -BABY_CUE_ASIDE

## Whether the pram is drawn in her own column, which is the one question both cues below turn on.
##
## **Not *which axis is she mostly facing*.** That answer puts a **diagonal** on the vertical side
## of the line, so a diagonal walk takes the southward lift, over a pram that was never behind her
## to begin with.
##
## Asked as geometry instead, because it is a question about geometry: the pram's drawn place
## carries a horizontal component on every diagonal, and only a due north or south leaves the pram
## in her column. That is **six of the eight facings** it has nothing to do on, where the axis test
## said four.
##
## It is a distance rather than `absf(facing.x) > absf(facing.y)` for a second reason worth
## keeping: `_turn_toward` rotates by an angle and normalises, so on a diagonal the two components
## are equal only to within float noise, and a strict comparison between them lets the cue flicker
## between two positions while she walks in a straight line. A report of the cue moving on its own
## is not worth saving 10px of margin over.
func _pram_shares_her_column() -> bool:
	# Carrying, `pram_draw_offset()` is always `Vector2.ZERO` — the bundle rides at her own
	# position on every facing, so it shares her column on all eight rather than on two.
	if _carrying:
		return true
	return absf(pram_draw_offset().x) < Tuning.PLAYER_BODY_RADIUS

## How far above the pram's ground point the cue floats, which differs on exactly one of the eight
## facings.
##
## `BABY_CUE_LIFT` is measured from the pram's ground point and clears the pram's own art, which is
## all it has to do when the pram is the topmost thing under the cue. Walking **due south** it is
## not: the pram is in front of her and therefore *lower* on the screen, so a cue lifted off the
## pram alone lands over her chest. There the cue is measured from her instead: `FIGURE_HEIGHT`
## plus 6px (`BABY_CUE_LIFT` less `PRAM_ART_HEIGHT`), so it sits just above her head, over the pram's
## own column, with no extra gap. The lift is taken from the pram's ground point, so the pram's offset below her feet is
## added back.
##
## South**-east** and south-west are not that facing, whatever they have in common with it: the
## pram already has enough horizontal separation to sit outside her column, and the extra height
## would lift the cue off a pram it is supposed to be sitting on.
##
## Carrying has no pram at all, so the cue is measured from her on every facing: `FIGURE_HEIGHT`
## plus the same 6px above her feet, just over her head. Every carrying sprite is at most
## `FIGURE_HEIGHT` tall (45px for the mother, 46px for the father), so it never overlaps the art.
func baby_cue_lift() -> float:
	# Carrying, the cue is just over her head on every facing. Lifted only walking south, it dropped
	# to her chest the moment a turn crossed the horizontal and jumped back on the way out; lifted
	# a whole `BABY_CUE_LIFT` over her head, it floated a pram's height above it.
	if _carrying:
		return FIGURE_HEIGHT + (BABY_CUE_LIFT - PRAM_ART_HEIGHT)
	if _pram_shares_her_column() and _facing.y > 0.0:
		return FIGURE_HEIGHT + (BABY_CUE_LIFT - PRAM_ART_HEIGHT) + pram_draw_offset().y
	return BABY_CUE_LIFT

## What is taken off `BABY_CUE_LIFT` for the clearance the cue keeps over her head, in px: the
## pram's height from its ground point, the top of its hood.
const PRAM_ART_HEIGHT := 30.0

## How tall she is, in px, from the ground point her sprite is anchored at. Only the cue above the
## pram needs it, and it needs it as a number rather than as a texture size because the cue is
## placed before anything is drawn.
const FIGURE_HEIGHT := 46.0

func _turn_toward(target: Vector2, delta: float) -> void:
	var step := FACING_TURN_SPEED * delta
	var diff := angle_difference(_facing.angle(), target.angle())
	_facing = _facing.rotated(clampf(diff, -step, step)).normalized()

## Her own walking follow — `_camera.offset`'s look-ahead lerp — for every frame that is not a
## focus or its own return; a focus takes the camera off her entirely, driven below instead.
func _update_camera(delta: float) -> void:
	if _camera_focused:
		_camera_ease_elapsed += delta
		var t := clampf(_camera_ease_elapsed / CAMERA_EASE_SECONDS, 0.0, 1.0)
		_camera.global_position = _camera_ease_from.lerp(
				_camera_focus_point, smoothstep(0.0, 1.0, t))
		return
	if _camera_easing_back:
		_camera_ease_elapsed += delta
		var t := clampf(_camera_ease_elapsed / CAMERA_EASE_SECONDS, 0.0, 1.0)
		_camera.global_position = _camera_ease_from.lerp(global_position, smoothstep(0.0, 1.0, t))
		if t >= 1.0:
			# Arrived: hand the camera back to the ordinary parented follow rather than keep
			# driving `global_position` by hand forever. `position = Vector2.ZERO` is exactly what
			# `top_level = false` already means for a camera sitting on her — the ease's own target
			# was her `global_position`, so there is nothing to reconcile. Smoothing comes back on
			# here and nowhere else, since the ease was standing in for it.
			_camera_easing_back = false
			_camera.top_level = false
			_camera.position = Vector2.ZERO
			# Stops a one-tick slide from the old place: handing the transform back to the
			# parented follow is its own jump in the composed global position, same as the
			# focus took one going the other way.
			_camera.reset_physics_interpolation()
			_camera.position_smoothing_enabled = _camera_smoothing_when_free
			_camera.reset_smoothing()
		return
	# The shake rides on the look-ahead and is taken off again before the next lerp, so it never
	# drags the follow.
	var shake := _shake.step(delta)
	var share := clampf(delta * CAMERA_LOOK_AHEAD_EASE, 0.0, 1.0)
	# The further reach up the screen is eased once by itself before the follow takes it, so it
	# starts from rest at a turn and the view starts no faster than without it.
	_up_reach_now = lerpf(_up_reach_now, _up_reach(), clampf(delta * CAMERA_UP_REACH_EASE, 0.0, 1.0))
	# Led by the game (`lead()`) she goes no way of her own, so to the growing lead she stands.
	var goes := not is_led() and _went.length() > Tuning.WALK_SPEED * GOING_AT
	_growth.step(_went.normalized() if goes else Vector2.ZERO, delta)
	var target := _lead() + Vector2(0.0, -_up_reach_now) + _growth.offset()
	_camera.offset = (_camera.offset - _shaken_by).lerp(target, share) + shake
	_shaken_by = shake

## **Where her walking follow's look-ahead comes to rest, facing `facing`** (unit): `Tuning.CAMERA_LOOK_AHEAD`
## px ahead of her, squashed on the screen's up-down axis as the ground is, and `up` px more straight
## up the screen as far as she faces that way (`_share_up()`): what she has from her first steps, and keeps
## while she stands. The part that grows as she goes on is `longest_lead_for()`'s.
static func lead_for(facing: Vector2, up := Tuning.CAMERA_LOOK_AHEAD_UP) -> Vector2:
	return Vector2(facing.x, facing.y * OBLIQUE_Y) * Tuning.CAMERA_LOOK_AHEAD \
			+ Vector2(0.0, -up * _share_up(facing))

## **The furthest her view leads her going `way`** (unit), once the part that grows is whole at the longest
## reach a run may ask for: `lead_for()` and `LeadGrowth.furthest_for()`. What has to hold wherever her view can
## come to asks this one.
static func longest_lead_for(way: Vector2) -> Vector2:
	return lead_for(way) + LeadGrowth.furthest_for(way)

## How much of the further reach up the screen a way of facing takes: 1 straight up, none across or
## down, and the square between them, so it comes in smoothly from a walk across and a walk at a
## slant up leaves the view's far corner within `Tuning.OUT_OF_SIGHT` of her.
static func _share_up(facing: Vector2) -> float:
	var up := maxf(-facing.y, 0.0)
	return up * up

## The look-ahead's part along the way she faces, without the further reach up the screen
## (`_up_reach()`): nothing while she has not stepped since `reset_at()` (turning on the spot leads
## nowhere), so the view stands still on her from the day's first frame and eases in on her first step.
func _lead() -> Vector2:
	return lead_for(_facing, 0.0) if _has_stepped else Vector2.ZERO

## The further reach up the screen she is owed now, in px; nothing before her first step, as `_lead()`.
func _up_reach() -> float:
	return Tuning.CAMERA_LOOK_AHEAD_UP * _share_up(_facing) if _has_stepped else 0.0

## The part of the further reach up the screen eased in so far, in px.
var _up_reach_now := 0.0

## The lead that grows the longer she keeps going one way; none until `use_lead_growth()`.
var _growth := LeadGrowth.new()
## The way her own steps took her on the last tick, in px a second: none against a wall she is steered at, so
## the lead grows by the way she gets on and never by the way she presses.
var _went := Vector2.ZERO

## **Leads her further the longer she keeps going one way**, on top of the rest of the lead: by up to
## `reach.x` px across the screen and `reach.y` down it, and up it by as much less as `Tuning` has up less
## than down. `main` hands the run's answer (`RunConfig.lead_growth()`).
func use_lead_growth(reach: Vector2) -> void:
	_growth = LeadGrowth.new(reach.x, reach.y,
			reach.y * Tuning.CAMERA_LEAD_GROWS_UP / Tuning.CAMERA_LEAD_GROWS_DOWN)

## **Shakes her view a little for an explosion landing `share` of its full strength on her** (0
## to 1; `ViewShake`): eased, small, and on the walking follow only, so a focus on a hut is never
## shaken. Told by the light of the bombs (`BlastLight`).
func shake_the_view(share: float) -> void:
	_shake.start(share)

## Rests her view's look-ahead at once on the lead of the way she faces, as if she had already
## stepped, for a scripted scene whose first view is a walk's in progress (the scene recipes' settled
## camera). Her camera follows from there as it follows any walk.
func rest_the_look_ahead() -> void:
	_has_stepped = true
	_up_reach_now = _up_reach()
	_camera.offset = _lead() + Vector2(0.0, -_up_reach_now)

## Puts the rig back on the doorstep at the start of a day, stopped and facing the street.
func reset_at(where: Vector2, look: Vector2 = Vector2.DOWN) -> void:
	global_position = where
	_outright_moves += 1
	velocity = Vector2.ZERO
	go_into_the_dark(0.0)
	_facing = look.normalized()
	_has_stepped = false
	_shove = Vector2.ZERO
	_detained_for = 0.0
	_alert = Alert.NONE
	_alert_left = 0.0
	_alert_source = &""
	# A day boundary can land mid-hold if the run ends inside one; neither a stuck hidden rig nor
	# a camera still glued to a `top_level` focus should ever survive into the next day.
	visible = true
	# Stops a one-tick slide from the old place: a day boundary (or a finale section's own
	# restart) has no previous frame worth drawing a glide from. After `visible = true` above, not
	# before it — `_reset_interpolation_if_shown()`'s own doc says why a reset made while still
	# hidden is silently a no-op, which a day ending mid-checkpoint-hold would otherwise make this.
	_reset_interpolation_if_shown()
	# After that reset, which leaves her drawn here and nowhere else: put down past the wall of a doorway she
	# was coming out of, she is through at once.
	_come_through_the_doorway()
	_camera_focused = false
	_camera_easing_back = false
	_shake = ViewShake.new()
	_shaken_by = Vector2.ZERO
	_up_reach_now = 0.0
	_growth.reset()
	if _camera:
		_camera.top_level = false
		_camera.position = Vector2.ZERO
		_camera.offset = Vector2.ZERO
		_camera.position_smoothing_enabled = _camera_smoothing_when_free
		_camera.reset_smoothing()
		# Same reset as her own, for the same reason: the camera has just been snapped back onto
		# her rather than eased there, so there is no previous frame to draw a glide from either.
		_camera.reset_physics_interpolation()
		# The tick's place is where the camera now stands, limits and look-ahead as the camera applies
		# them (it is asked to work its place out now), not where it was before she was put down.
		_camera.force_update_scroll()
		# She stands, so the look-ahead has no step to take on the camera's first tick: the view
		# holds still until her first step, and the first step of a camera starting from rest is
		# what `VisibleView.MARGIN_FLOOR` covers.
		_tick_place.hold_at(CameraTickPlace.screen_centre_of(_camera))
	# A reset has no preceding turn to preserve, so choose `look` directly instead of applying the
	# moving-view hold from whichever direction the last day happened to finish facing.
	_view_direction = _nearest_view_direction()
	_walk_phase = 0.0
	_pushing.restart()
	# The view has changed with no tick behind it, and a day can be put down on a paused tree, so the
	# pram's shadow goes where the pram is drawn now.
	if _shadow:
		_cast_shadows()
		_stand_the_shadows()
	queue_redraw()

## Takes the limits off the camera, which is Godot's own default: it follows her, centered, with
## the look-ahead, wherever she stands. The city has no limits, since the ground past its edge
## is painted for whatever view asks (`City.scenery_ground_source()`), and leaving an interior
## goes through here so the interior's limits do not stay on the street camera.
func clear_camera_limits() -> void:
	_camera.limit_left = -10000000
	_camera.limit_top = -10000000
	_camera.limit_right = 10000000
	_camera.limit_bottom = 10000000

## Stops the camera from panning past the edge of the space she is in (an interior's walls).
func set_camera_limits(bounds: Rect2) -> void:
	_camera.limit_left = int(bounds.position.x)
	_camera.limit_top = int(bounds.position.y)
	_camera.limit_right = int(bounds.end.x)
	_camera.limit_bottom = int(bounds.end.y)

## Her own camera, the one that follows her and shows the world while she walks: `main` turns it
## with the screen's rotation (`ScreenOrientation.apply_to_camera()`), as it turns the boot camera
## that stands in for it before she exists.
func camera() -> Camera2D:
	return _camera

# ------------------------------------------------------------------ queries ---
# Consumed by `Baby` to decide how the meters move.

## How much ground she covers a second, whichever way she goes: `Tuning.WALK_SPEED` at a walk. How fast she is seen to go
## is `velocity`'s own length, less up and down the screen where the share of speeds is under 1.
func current_speed() -> float:
	return _map.ground_rule().travel().length(velocity)

## True when the rig is close enough to stationary that sleepiness should drain.
func is_idle() -> bool:
	return current_speed() < Tuning.IDLE_SPEED_THRESHOLD

## 0.0 at walking pace or below, 1.0 at a full sprint. Scales excitement from running, and above 0.0
## is what "she runs" means: whoever asks whether she runs asks this, and never compares her speed
## with `Tuning.WALK_SPEED` on its own.
func run_excess_ratio() -> float:
	return _run_excess_at(current_speed())

## `run_excess_ratio()` of a body going at `speed`. **A walk is exactly 0.0 in every direction**: a
## velocity is two rounded numbers, so at a slant, and at a share of speeds under 1, the ground a full walk
## covers comes out a few millionths of a px/s to either side of `Tuning.WALK_SPEED`, and a speed the engine
## calls equal to it is the walk.
static func _run_excess_at(speed: float) -> float:
	if speed <= Tuning.WALK_SPEED or is_equal_approx(speed, Tuning.WALK_SPEED):
		return 0.0
	return minf((speed - Tuning.WALK_SPEED) / (Tuning.RUN_SPEED - Tuning.WALK_SPEED), 1.0)

## Where the visible pram, its shadow, baby cue and debug field sit relative to the parent's feet:
## the place the view that is drawn has for it, and not one that turns on smoothly with `_facing`,
## which would take the bar out of the hands between two views. `Vector2.ZERO` while the baby is in
## the parent's arms, since there is no pram to be ahead of them. **Not the collision body's own
## offset**: `PramCollisionShape2D` sits on her own circumference, unsquashed, since physics stays in
## the plain 2D plane.
func pram_draw_offset() -> Vector2:
	return Vector2.ZERO if _carrying else PushingFigure.stroller_place(_view_direction)

# ------------------------------------------------------------------ drawing ---

## Fills `shape`'s shadow at `at` as a polygon inside her own drawing (`--polygon-shadows`); nothing
## for a shape too small to cast one.
func _fill_shadow(shape: GroundShape, at: Vector2) -> void:
	if shape.casts_a_shadow():
		draw_colored_polygon(shape.shadow_outline(at), Palette.SHADOW)

func _draw() -> void:
	# Carrying her in arms rather than pushing her ahead in the pram: there is no second figure
	# and nothing offset in front of her, so the cue over the bundle floats over her own column —
	# see `_draw_baby_cue()` and `baby_cue_lift()`, both of which already treat a zero offset as
	# "shares her column" without a branch of their own.
	var gait := clampf(_pace(), 0.0, 1.6)
	var drawn := pose(gait)

	if _polygon_shadows:
		# Shadows belong to the ground plane, so they go underneath both figures.
		var off := Vector2.ZERO if _carrying else _pushing.off_their_ground(gait, _runs_at(gait))
		_fill_shadow(_shape, off)
		if not _carrying:
			_fill_shadow(_pram_shape, pram_draw_offset() + off)
	if _carrying:
		_draw_parent(drawn)
	elif PushingFigure.is_stroller_farther(_view_direction):
		_draw_pram(drawn)
		_draw_parent(drawn)
	else:
		_draw_parent(drawn)
		_draw_pram(drawn)

	_marks.queue_redraw()

## Her marks, on `_marks` over everything she is drawn with.
func _draw_marks() -> void:
	_draw_baby_cue(_marks, pram_draw_offset())
	_draw_alert(_marks)

## The picture supplies the complete body, the stride and its small bob included.
func _draw_parent(pose: Pose) -> void:
	Sprites.draw_standing(self, pose.parent_texture(), pose.parent_foot, Vector2.ZERO, pose.mirrored)

## The pram, a picture of its own for every view.
func _draw_pram(pose: Pose) -> void:
	Sprites.draw_standing(self, pose.pram_texture(), pose.pram_foot)

## Distance advances the gait so slowing down changes cadence without changing the depicted loop.
func _advance_walk_phase(distance: float) -> void:
	_walk_phase = wrapf(_walk_phase + distance * GAIT_RATE, 0.0, TAU)

## The frame of the gait she is in, for the scene recipes' manifest: carrying, the pose of the
## carrying set; pushing, the picture of the walk or the run.
func gait_frame(gait: float) -> int:
	return _carrying_frame(gait) if _carrying else _pushing.frame(_runs_at(gait))

## Carrying plays contact, passing, opposite contact, passing over one full turn. Keeping
## that loop on `TAU` preserves the contact/passing change frequency instead of doubling step rate.
func _carrying_frame(gait: float) -> int:
	if gait <= PushingFigure.STANDS_UP_TO:
		return 1
	var quarter := int(floor(_walk_phase / (TAU / 4.0))) % CARRYING_GAIT_LOOP.size()
	return CARRYING_GAIT_LOOP[quarter]

## What she is drawn as this frame, the one thing `_draw()` draws from and the one thing a test
## reads to know what was drawn. `gait` is her speed over `Tuning.WALK_SPEED`; at or below
## `PushingFigure.STANDS_UP_TO` she stands, whatever the phase of her stride. Walking with the stroller,
## the two are put down together off her own ground by `PushingFigure.off_their_ground()`, so her hands stay
## on its bar.
func pose(gait: float) -> Pose:
	var drawn := Pose.new()
	drawn.view = _view_direction
	drawn.atlas = _atlas
	if _carrying:
		drawn.mirrored = EightDirection.is_mirrored(_view_direction)
		drawn.parent_source = _carrying_source(_carrying_frame(gait))
		return drawn
	var runs := _runs_at(gait)
	drawn.parent_source = _pushing.parent_picture(_view_direction, gait, runs)
	var off := _pushing.off_their_ground(gait, runs)
	drawn.parent_foot = off + Vector2(0.0, PushingFigure.PARENT_BELOW_THE_GROUND)
	drawn.pram_source = _pushing.stroller_picture(_view_direction)
	drawn.pram_foot = off + pram_draw_offset() + Vector2(0.0, PushingFigure.STROLLER_BELOW_THE_GROUND)
	return drawn

## The drawn state of `pose()`.
class Pose extends RefCounted:
	## The eight-view sector (`EightDirection`).
	var view := 0
	## Whether the parent is the east-facing picture mirrored about the feet: the carrying set's alone.
	var mirrored := false
	## The baked path of the parent's picture, and where the middle of its bottom edge stands.
	var parent_source := ""
	var parent_foot := Vector2.ZERO
	## The same two of the pram; no path while the baby is carried.
	var pram_source := ""
	var pram_foot := Vector2.ZERO
	## The library her pages are acquired on (`Stroller._atlas`), which the pictures are read from.
	var atlas: AtlasLibrary = null

	## The region she is drawn in; the run's own parent page is acquired for the whole run in
	## `_enter_tree()`, so this is always the baked region and never the raw source.
	func parent_texture() -> AtlasTexture:
		return atlas.region(StringName(parent_source))

	## The region of the pram, off the page the two parents share.
	func pram_texture() -> AtlasTexture:
		return atlas.region(StringName(pram_source))

## The authored carrying view this frame draws, as the path it is baked under.
func _carrying_source(frame: int) -> String:
	if _view_direction == 0 or _view_direction == 4:
		return FATHER_CARRYING_SIDE[frame] if _is_male else MOTHER_CARRYING_SIDE[frame]
	if _view_direction == 1 or _view_direction == 3:
		return (FATHER_CARRYING_FRONT_DIAGONAL[frame] if _is_male
				else MOTHER_CARRYING_FRONT_DIAGONAL[frame])
	if _view_direction == 2:
		return FATHER_CARRYING_FRONT[frame] if _is_male else MOTHER_CARRYING_FRONT[frame]
	if _view_direction == 5 or _view_direction == 7:
		return (FATHER_CARRYING_BACK_DIAGONAL[frame] if _is_male
				else MOTHER_CARRYING_BACK_DIAGONAL[frame])
	return FATHER_CARRYING_BACK[frame] if _is_male else MOTHER_CARRYING_BACK[frame]

## Decides the eight-direction projection for this frame, with hysteresis rather than a single
## switching angle — `EightDirection.update()`, the selector `CrowdAgent`'s walkers now share.
##
## The east/west mirror the side view picks by the sign of `facing.x` needs no hysteresis of its
## own: turning between facing mostly-east and mostly-west at `FACING_TURN_SPEED` sweeps through
## facing mostly-north-or-south on the way, which is deep in the front-or-back band, not near
## either side boundary, so the new direction is already decided by the time either draw function
## reads it.
func _update_view() -> void:
	_view_direction = EightDirection.update(_view_direction, _facing)

## The nearest of the eight projections, without the moving-view hysteresis.
func _nearest_view_direction() -> int:
	return EightDirection.nearest(_facing)

## How the baby is, drawn where the player is already looking — a zzz above the stroller when the
## baby is asleep, and something louder as the excitement approaches full, rather than a number
## she has to look away from the street to read.
##
## Four states, no gauge, and the reasoning for both is on `Baby.Cue`. What is decided *here* is
## only where it goes: over the pram, and stepped aside when the pram is behind her, so that the
## one cue in the game that means "this will end your day" never has to share a column with a
## cue about a meter.
func _draw_baby_cue(canvas: CanvasItem, pram_offset: Vector2) -> void:
	if not _baby:
		return
	var cue := _baby.cue()
	if cue == Baby.Cue.NONE:
		return
	var path := BABY_ZZZ
	var flashing := false
	match cue:
		Baby.Cue.UNSETTLED:
			path = BABY_FUSS
		Baby.Cue.NEARLY_CRYING:
			path = BABY_CRY
			flashing = true
		Baby.Cue.STIRRING:
			flashing = true
	if flashing and fmod(_alert_phase * BABY_CUE_FLASHES_PER_SECOND, 1.0) > 0.6:
		return

	var aside := baby_cue_aside()
	# The steady ones breathe rather than sit still, or a mark that is up for the whole walk
	# home stops being read. The urgent two flash instead.
	var breath := 0.0 if flashing else sin(_alert_phase * TAU) * BABY_CUE_BREATH
	Sprites.draw_standing(canvas, _atlas.region(StringName(path)),
			_indicator_anchor(path, pram_offset + Vector2(aside, -baby_cue_lift() + breath)))

## The draw anchor that puts a cue's registration line (`INDICATOR_BOTTOM_PADDING` above its
## canvas bottom) on `at`. The left and right margins are equal, so x needs nothing.
func _indicator_anchor(path: String, at: Vector2) -> Vector2:
	return at + Vector2(0.0, float(INDICATOR_BOTTOM_PADDING.get(path, 0.0)))

## *This spot is about to be bad; move* — or, doubled and red, *it is bad now.* Drawn over the
## player rather than over the thing that is coming, because "there is a car on this road" is
## information and "you are standing in front of it" is an instruction, and only the second one
## is a move.
##
## This is the load-bearing cue of the danger vocabulary. Every other mark says *a thing exists*;
## this one says the fairness contract is now about you and the clock has started. The traffic
## needs it as much as the events do, because a lethal car has no telegraph phase to ring.
##
## Flashing rather than steady: a mark that is always there stops being read, and the flash is
## also what distinguishes it from the props she walks past. See docs/EVENTS.md, "The visual
## vocabulary".
func _draw_alert(canvas: CanvasItem) -> void:
	if alert_level() == Alert.NONE:
		return
	var rate := CLOSE_FLASHES_PER_SECOND if _alert == Alert.NOW else ALERT_FLASHES_PER_SECOND
	if fmod(_alert_phase * rate, 1.0) > 0.55:
		return
	var mark := ALERT_CLOSE if _alert == Alert.NOW else ALERT
	Sprites.draw_standing(canvas, _atlas.region(StringName(mark)),
			Vector2(0.0, -ALERT_HEIGHT))

## Takes the exclamation mark over her down or puts it back, and redraws: the beat on a lost day
## (`LossFocus`) marks only what caused the loss.
func mute_alert(muted: bool) -> void:
	_alert_muted = muted
	queue_redraw()
