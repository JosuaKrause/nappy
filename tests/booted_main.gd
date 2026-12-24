extends RefCounted
## **What the suites that boot the real `scenes/main.tscn` share**: the boot, waited on with real
## frames until the game shows her in her world, and the parts of the booted game found by the names
## and classes `main` gives them, so a suite reads no member of `main` itself. A helper, not a suite:
## the runner loads only `test_*.gd`.
##
## **Why the scene tree rather than queries on `main`.** `main` is the composition root: it hands
## every observer, the route rig and the scene recipes what each needs, and no game class reads
## anything back off it, so a query there, or a ready signal, would be heard by tests alone, which
## is not a seam. What `main` builds is in the tree under the names it gives (`City`, `Interior`,
## `Day`, `Resistance`, the stroller's `Stroller` and her `Baby`, the screens' own scene roots),
## which is what a suite finds here; the screens are pressed through the viewport as a player
## presses them (`tests/ui_screens.gd`).
##
## **When a boot has finished** is read off the tree as well: she is built after the canvas warm-up
## the boot holds for (`main._warm_the_canvas_shaders()`, two drawn frames, none for a scene
## recipe), and the boot frees the camera it names `BootCamera` once she stands (every path does,
## `main._retire_the_boot_camera()`, with no `await` after it), so once a frame has passed with her
## standing in a world and `BootCamera` gone the boot has finished, whichever path it took. Waiting
## on the camera as well keeps this true should a later step ever await after her. No frame count is
## assumed.
##
## **No boot reaches the player's save.** `boot()` hands every `main` a save at a scratch path
## (`main.use_save()`), whatever configuration it boots under.
##
## **The observers a boot hands its run to are the boot's sitting's.** `main` keeps the run log
## (`Telemetry`) and the page counter (`VisitCounter`) under the sitting, so freeing the boot, or
## the home its sitting is parked in, frees them with it and no later suite meets either. A suite
## that reads the lines a boot writes hands it a log of its own (`main.use_run_log()`, through
## `boot()`'s `before`) and frees that itself.

const UI := preload("res://tests/ui_screens.gd")
## `main`'s script, the type a booted `main` is held and handed to `before` as.
const MainScript := preload("res://src/main.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DaySummaryScript := preload("res://src/ui/day_summary.gd")

## How many real frames a boot may take before a suite stops waiting: the canvas warm-up holds a
## boot for two, so this is many times what any boot needs, and only a boot that never finishes
## (an authored scene that did not stand) reaches it.
const BOOT_FRAMES := 30

## The time scale a still boot runs at: a tick moves nothing a pixel can show, and is not zero.
const STILL_SCALE := 0.0000001

## A booted `main` and the scratch save it was handed. `free_all()` frees both and removes the
## scratch file.
class Booted:
	var main: MainScript
	var save: GameSave
	var path := ""

	func free_all() -> void:
		var tree := main.get_tree() if main.is_inside_tree() else null
		if tree:
			tree.paused = false
		main.free()
		save.free()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

## The real `main.tscn`, handed `config` (none: the process's own) and a save at `scratch_path`,
## put under `t` and waited on, real frames passing, until she stands in a world (see this file's
## doc). `before` is called with the unbooted `main` before it enters the tree, for whatever else
## the suite hands it (`use_reload()`, `use_sitting_home()`). **`still`** holds the boot still
## (`until_booted()`), for a suite that reads a position or a crowd state after it. `maps`, when
## given, is where the boot's cities come from (`main.use_city_maps()`), a suite passing the cache
## of generated cities (`tests/city_map_cache.gd`'s `source()`); a boot handed none generates its
## own. A boot that has not finished within `BOOT_FRAMES` fails `t`'s check and is returned as it
## stands.
static func boot(t: TestRunner, scratch_path: String, config: RunConfig = null,
		before := Callable(), still := false, maps := Callable()) -> Booted:
	var booted := Booted.new()
	booted.path = scratch_path
	booted.save = GameSave.new(scratch_path)
	booted.main = MAIN_SCENE.instantiate() as MainScript
	booted.main.use_save(booted.save)
	if maps.is_valid():
		booted.main.use_city_maps(maps)
	if config:
		booted.main.configure(config)
	if before.is_valid():
		before.call(booted.main)
	t.add_child(booted.main)
	await until_booted(t, booted.main, still)
	if not still:
		await wait_out_her_door(t, booted.main)
	return booted

## Lets real frames pass until `main`'s boot has finished: a frame has passed with her in a world
## and the boot's own camera freed.
## Fails `t`'s check after `BOOT_FRAMES`.
##
## **`still` runs the boot at a time scale of `STILL_SCALE`.** A boot takes as many physics ticks as
## the wall clock gives it frames, so the crowd a suite takes hold of has walked a few ticks more or
## fewer from run to run; at that scale a tick's delta moves nothing a pixel can show (never 0: the
## crowd divides a step by its delta), and every boot starts its suite from the same dawn. The
## engine's scale is put back before this returns, so no tick passes between the boot and the suite.
static func until_booted(t: TestRunner, main: Node, still := false) -> void:
	var clock := Engine.time_scale
	if still:
		Engine.time_scale = STILL_SCALE
	var frames := 0
	while frames < BOOT_FRAMES:
		await t.get_tree().process_frame
		frames += 1
		if player(main) != null and main.get_node_or_null("BootCamera") == null:
			Engine.time_scale = clock
			return
	Engine.time_scale = clock
	t.check(false, "the boot finished within %d frames" % BOOT_FRAMES)

## A node of the suite's own under `t`, standing for the tree's root, with a sitting parked in it
## that plays `run`: handed to a boot (`main.use_sitting_home()`, through `boot()`'s `before`), it
## is the sitting the boot takes, so the game plays the run the test made and hands it down, rather
## than one of its own. A reload the boot asks for leaves that sitting where it is, and the boot
## standing for the reload takes it again, as a real one takes the sitting parked at the root. The
## caller frees the home.
static func home_playing(t: TestRunner, run: RunState) -> Node:
	var home := Node.new()
	t.add_child(home)
	var sitting := Sitting.new()
	sitting.name = Sitting.NODE_NAME
	sitting.use_run(run)
	home.add_child(sitting)
	return home

## Whether `layer` carries the rotation a portrait touch window presents screen furniture under:
## it sends the corners and the centre of the 1280x720 design box to where
## `ScreenOrientation.to_presented_space()` says they belong once rotated.
static func carries_the_rotation(layer: CanvasLayer) -> bool:
	for point: Vector2 in [Vector2.ZERO, ScreenOrientation.DESIGN_SIZE, ScreenOrientation.DESIGN_SIZE * 0.5,
			Vector2(300.0, 40.0)]:
		if not (layer.transform * point).is_equal_approx(
				ScreenOrientation.to_presented_space(point, true)):
			return false
	return true

## A debug build's configuration from command-line `words`, unsaved and uncounted.
static func config(words: Array) -> RunConfig:
	var given := PackedStringArray(["--no-save", "--no-telemetry"])
	given.append_array(PackedStringArray(words))
	return RunConfig.parse(given, "", true)

# ------------------------------------------------------------------- the booted game ---

## The city she walks, or null before there is one (the escape's building).
static func city(main: Node) -> City:
	return main.get_node_or_null("City") as City

## The escape's building, or null on a boot that built none.
static func interior(main: Node) -> InteriorScene:
	return main.get_node_or_null("Interior") as InteriorScene

## The day's clock.
static func day(main: Node) -> DayController:
	return main.get_node_or_null("Day") as DayController

## The resistance, or null in the escape.
static func resistance(main: Node) -> ResistanceDirector:
	return main.get_node_or_null("Resistance") as ResistanceDirector

## Her, in whichever world she stands: on its entities layer, the node both worlds name `Entities`
## (`WorldContext.add_entity()`), read by path since a suite asks every tick.
static func player(main: Node) -> Stroller:
	for world_name: String in ["City", "Interior"]:
		var her := main.get_node_or_null(world_name + "/Entities/Stroller") as Stroller
		if her:
			return her
	return null

## The baby she carries.
static func baby(main: Node) -> Baby:
	var her := player(main)
	return her.get_node("Baby") as Baby if her else null

static func summary(main: Node) -> DaySummaryScript:
	return main.get_node_or_null("DaySummary") as DaySummaryScript

static func title(main: Node) -> TitleScreen:
	return main.get_node_or_null("TitleScreen") as TitleScreen

static func pause(main: Node) -> PauseScreen:
	return main.get_node_or_null("PauseScreen") as PauseScreen

static func hud(main: Node) -> CanvasLayer:
	return main.get_node_or_null("Hud") as CanvasLayer

## The developer readout's label, the text the readout builds a few times a second on a debug build
## (`DebugReadout`, handed this label by `main`).
static func readout_label(main: Node) -> Label:
	return main.get_node_or_null("CanvasLayer/Status") as Label

## The on-screen controls, on the layer `main` builds for them.
static func touch_controls(main: Node) -> TouchControls:
	return main.find_child("TouchControls", true, false).find_child("TouchControls", false, false) \
			as TouchControls

# ------------------------------------------------------------------------ pressing ---

## A press on the title's button `button_name` ("Left", "Tap", "Right"), pushed through the
## viewport where the layout draws it, with the frames the tap's acknowledgement takes.
##
## **Day 1's opening shot, which the press starts under the morning fade, is skipped the way a
## player taps through it** unless `plays_the_shot`, so the day is being played when this returns;
## with `plays_the_shot` the fade's first phase is waited out in real frames, so the shot is running.
static func press_title(t: TestRunner, main: Node, button_name := "Tap",
		plays_the_shot := false) -> void:
	await press_title_button(t, main, button_name)
	if not plays_the_shot:
		await skip_the_opening_shot(main)
		return
	await wait_for_the_opening_shot(main)

## The press alone, returning with the title going to black under the morning fade, before the
## shot is put up.
static func press_title_button(t: TestRunner, main: Node, button_name := "Tap") -> void:
	var screen := title(main)
	await UI.frames(t)
	UI.push(screen, UI.touch_at(UI.centre(UI.button(screen, button_name)), true))
	await UI.frames(t)

## **Skips day 1's opening shot** the way a player does, with two presses of a key pushed through the viewport, the
## first cutting the view to her door and the second starting play where her walk out of it ends, when
## one is running under `main`; does nothing otherwise. A press before the shot has begun does
## nothing, and the title starts the run two frames after its own press, so this is called a frame
## or two after the title's press. The title's fade to black is waited out first
## (`wait_for_the_opening_shot()`), so the shot has begun, and two frames of it are drawn before the
## key, as a player sees the shot before pressing. The frame the key is pushed in can still hold
## physics ticks that ran under the shot's pause, so a suite that wants a tick of the day awaits
## what that tick does.
static func skip_the_opening_shot(main: Node) -> void:
	if a_fade_stands(main) and not _a_shot_runs(main):
		await wait_for_the_opening_shot(main)
		for _frame in 2:
			await main.get_tree().process_frame
	for found: Node in main.find_children("*", "OpeningShot", false, false):
		var shot := found as OpeningShot
		if shot == null or not shot.is_running():
			continue
		for _press in 2:
			if shot.is_running():
				press_a_key(main)
		return

## A key pressed and let go, pushed through `main`'s viewport.
static func press_a_key(main: Node) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	UI.push(main, key)
	var release := InputEventKey.new()
	release.keycode = KEY_SPACE
	UI.push(main, release)

## Lets real frames pass while a morning fade is on its way and no opening shot is running, until the
## shot it puts up has begun; returns at once when there is no fade or a shot is already running.
static func wait_for_the_opening_shot(main: Node) -> void:
	var give_up_at := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < give_up_at and a_fade_stands(main) and not _a_shot_runs(main):
		await main.get_tree().process_frame

## The opacity of the morning fade's cover now: 0 when no fade stands or one is ending.
static func morning_fade_cover(main: Node) -> float:
	for found: Node in main.find_children("*", "MorningFade", false, false):
		if not found.is_queued_for_deletion():
			return ((found as MorningFade).get_node("Cover") as ColorRect).color.a
	return 0.0

static func a_fade_stands(main: Node) -> bool:
	for found: Node in main.find_children("*", "MorningFade", false, false):
		if not found.is_queued_for_deletion():
			return true
	return false

static func _a_shot_runs(main: Node) -> bool:
	for found: Node in main.find_children("*", "OpeningShot", false, false):
		if (found as OpeningShot).is_running():
			return true
	return false

## A press on the summary's continue button (a brief, a day's end, an outcome screen), the way the
## title's is pressed. **A day that starts at her door is waited out to the moment she steps out**
## (`wait_out_her_door()`), so the day is being played when this returns.
static func press_continue(t: TestRunner, main: Node) -> void:
	await press_continue_button(t, main)
	await wait_out_her_door(t, main)

## The press alone, returning with the day's start (her door's opening) under way and not waited out.
static func press_continue_button(t: TestRunner, main: Node) -> void:
	var screen := summary(main)
	await UI.frames(t)
	UI.push(screen, UI.touch_at(UI.centre(UI.button(screen, "Continue")), true))
	await UI.frames(t)

## **Waits out what her door holds the start of a day for** (`DoorOpening`: its open beat and her walk out of it), on real physics frames
## (the engine's time scale is left alone: a raised one disturbs the ticks counted after it), when one is running under `main`; does nothing otherwise. A suite that starts
## a day through a continue, or boots one carried on from a checkpoint, and reads the day at once calls
## this first, since the day is engaged only once she stands where play begins.
static func wait_out_her_door(t: TestRunner, main: Node) -> void:
	var opening := main.get_node_or_null("DoorOpening") as DoorOpening
	if opening != null and opening.is_holding():
		var limit := ceili(opening.takes() * Engine.physics_ticks_per_second) + 30
		while is_instance_valid(opening) and opening.is_holding() and limit > 0:
			await t.get_tree().physics_frame
			limit -= 1

## **Waits out the beat a lost day holds on its cause** (`LossHold`), which nothing skips, on real
## physics frames, when one is running under `main`; does nothing otherwise. A suite that loses a
## day and reads the outcome screen at once calls this first, since the screen comes up only when the
## beat ends.
static func wait_out_the_loss_beat(t: TestRunner, main: Node) -> void:
	for found: Node in main.find_children("*", "LossHold", false, false):
		var hold := found as LossHold
		if hold == null or not hold.is_running():
			continue
		var limit := ceili((LossHold.STILL_SECONDS + LossHold.EASE_SECONDS + LossHold.HOLD_SECONDS)
				* Engine.physics_ticks_per_second) + 30
		var frames := 0
		while is_instance_valid(hold) and hold.is_running() and frames < limit:
			await t.get_tree().physics_frame
			frames += 1
		return

## The mode's name the title draws, or `""` while its `ModeName` label is hidden (a new game, where
## the checkbox asks): the label's own text and visibility.
static func mode_name_drawn(title: TitleScreen) -> String:
	var label := title.find_child("ModeName", true, false) as Label
	return label.text if label != null and label.visible else ""

## The `ui` atlas region the save symbol's `Icon` is drawing, or an empty `Rect2` when it has no
## `Icon` or the `Icon` draws no atlas region. A symbol that changed parents has re-acquired its page
## and holds a new texture object for the same region, so pictures are compared by rectangle: the
## rectangle the bake gave the picture on its page (`AtlasTable.region_rect()`), which is the one every
## library's `region()` hands out for it.
static func _save_symbol_region(indicator: SaveIndicator) -> Rect2:
	var icon := indicator.find_child("Icon", true, false) as TextureRect
	if icon == null or not icon.texture is AtlasTexture:
		return Rect2()
	return (icon.texture as AtlasTexture).region

## Whether the save symbol is drawing the struck-through picture (`ui/save_unavailable`).
static func save_symbol_struck(indicator: SaveIndicator) -> bool:
	var region := _save_symbol_region(indicator)
	return region.has_area() and region == Rect2(AtlasTable.baked().region_rect(&"ui/save_unavailable"))

## Whether the save symbol shows at all, fully or fading: its `Icon` draws at an alpha above zero,
## which the symbol sets from its timeline on every change and every frame it is up. A symbol with
## no `Icon` shows nothing.
static func save_symbol_shows(indicator: SaveIndicator) -> bool:
	var icon := indicator.find_child("Icon", true, false) as TextureRect
	return icon != null and icon.modulate.a > 0.0

## Whether the save symbol is drawing the plain picture (`ui/save`). **Missing the `Icon` is not
## plain**: a symbol with no icon fails this as it fails `save_symbol_struck()`, so a negative check
## on the struck picture is written as this and cannot pass on a symbol that draws nothing.
static func save_symbol_plain(indicator: SaveIndicator) -> bool:
	var region := _save_symbol_region(indicator)
	return region.has_area() and region == Rect2(AtlasTable.baked().region_rect(&"ui/save"))
