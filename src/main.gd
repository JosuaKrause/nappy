extends Node2D
## Boot scene: generate the city, drop the player just below her door, then the HUD.
##
## **The composition root.** The run's configuration (`config`, a `RunConfig`) is resolved once at
## boot and handed from here: to the observers (the run log `Telemetry`, `GameSave`, `VisitCounter`,
## each kept under the sitting) as the config itself, and to the world, the day and the baby as the
## plain values each needs out of it — a day's length, whether the clock stands still, how the
## ground is scheduled.
##
## The developer's furniture — the right-hand readout, the frame graph, the debug view's overlays,
## the routes and their keys — is `DebugReadout`'s (`src/dev/debug_readout.gd`), handed what it reads
## from here. A rig's lock-out is `RigLock`'s (`src/dev/rig_lock.gd`), and the half second of ignored
## input after the game gets focus back is `ReturnWindow`'s (`src/ui/return_window.gd`).

const CITY := preload("res://scenes/world/city.tscn")
const STROLLER := preload("res://scenes/player/stroller.tscn")
const HUD := preload("res://scenes/ui/hud.tscn")
const DAY_SUMMARY := preload("res://scenes/ui/day_summary.tscn")
## The HUD's and the day summary's scripts, the types `_hud` and `_summary` are held as: neither
## script has a `class_name`, so a name typed through its preloaded script is how its calls are
## typed calls.
const HudScript := preload("res://src/ui/hud.gd")
const DaySummaryScript := preload("res://src/ui/day_summary.gd")
const PAUSE_SCREEN := preload("res://scenes/ui/pause_screen.tscn")
const TITLE_SCREEN := preload("res://scenes/ui/title_screen.tscn")
const TOUCH_CONTROLS := preload("res://scenes/ui/touch_controls.tscn")

## Every baked atlas page an ordinary day can draw, taken at boot and held for the life of the process. A
## page only one day draws is held for that day alone (`_hold_the_days_own_pages()`).
##
## *(PLAYTEST-109: "we probably could preload everything. or at least load everything needed for a
## day during the day brief. and everything that might always be needed at startup" · "don't
## unload anything that might be needed in one day and in the next".)* Holding all of them from
## startup is the simpler of the two shapes the player allowed and it makes the second sentence
## true by construction: a consumer's own `release()` can only ever drop the count back to the
## residency underneath it, so a city torn down between two runs or a node re-entering the tree
## never costs a reload in a played frame.
##
## **The run's own parent is not in this list** — it is not the same page on every run — and is
## taken beside it in `_hold_every_page_a_day_draws()`. **Nor is `interior`**, which no ordinary
## day enters a building to draw; the escape's own boot takes that one.
##
## **`events`, `men`, `dogs` and `BarrierKit.PAGE` are held like every other one.** They carry the drawn things of the catalogue and
## the finale's crater; the policeman, the guard and the robber; the dogs (the dog walker is out on every day); and the roadblocks and the checkpoint's
## booths and boom. A day can stream any row drawn from them into reach at any moment — so there is no smaller set to hold and no later moment to hold it in.
##
## **The five pages of the vehicles that park are held on every day**, about 4.4 MB of texture in all: the delivery and
## moving vans come from day 1, the repair van and the ice cream truck from day 2, and each comes on every day after its
## first. The backing truck (from day 3, 0.3 MB) and the burnt-out cars (from act II, 0.4 MB) are the two an early day
## cannot draw, and letting them go there would save under a megabyte on two or three days of the run.
##
## **The crane's three pages are not in this list**, about 2 MB that only a day with a crane in a street draws. Which day that
## is, is known only once its streets are shut, so `_start()` builds a day with a loading window open, and what stands in them
## takes and gives back its own pages there.
const RESIDENT_GROUPS: Array[StringName] = [
	&"ui", &"stroller", &"buildings", &"house_fronts", &"street_kit", &"city_edge", &"ground", &"decoration", &"crowd", &"park",
	&"events", &"men", &"dogs", &"front_fire", &"shadows",
	&"vehicle_delivery_and_moving", &"vehicle_ice_cream_truck", &"vehicle_repair_van",
	&"vehicle_backing_truck", &"vehicle_burnt_out_cars", &"vehicle_police_car", &"vehicle_fire_truck",
	SidewalkFilling.PAGE, SiteCrew.PAGE, BarrierKit.PAGE, CarCrash.PAGE, SidewalkPeople.PAGE,
	&"burst_water_main_across", &"burst_water_main_up", &"burst_water_main_paved_across",
	&"burst_water_main_paved_up", &"burst_water_main_still", StreetLoop.FALLS_PAGE,
]
## What an ordinary day's boot holds on top of `RESIDENT_GROUPS`: nothing. Declared rather than
## written as a literal at the call site, because an untyped `[]` passed into an
## `Array[StringName]` parameter is coerced at the boundary and retains its arguments — see the
## **godot** skill, "Passing an untyped Array into an Array[T] parameter leaks at shutdown".
const NO_FURTHER_GROUPS: Array[StringName] = []
## And what a boot into the escape holds on top of them: the building's pictures, which no day
## enters a building to draw.
const ESCAPE_ONLY_GROUPS: Array[StringName] = [&"interior"]
## And what one that opens in the building holds until she has walked out of it: the modelled rooms.
const BUILDING_ONLY_GROUPS: Array[StringName] = [&"interior", BuildingRooms.GROUP]

@onready var _status: Label = $CanvasLayer/Status
@onready var _status_layer: CanvasLayer = $CanvasLayer

## This run's configuration, resolved once at boot — see `configure()`, which also sets the members
## below that are read from it.
var config: RunConfig

## `--start-escape`, kept in a member so a test can set it directly and check the release shape.
var _escape_scene_requested := false

## The run's way through its screens — which screen is up, what its continue leads to, how this
## boot came to the run, and the day being walked — see `RunFlow`. Its `authored` configuration is
## set in `_ready()` when a scene recipe is loaded.
##
## Whether this boot reached the escape as **a run's own ending** (`RunFlow.escape_from_a_run()`)
## rather than through the flag changes three things: the run is already there, so no
## `RunState.start_run()`; the save is live, so the symbol that announces a write is built; and
## getting out of the city settles the run (`RunCalendar.finish_day()`) — the flag's run
## is a day-1 run that only jumped here, so its own way out settles nothing.
var _flow := RunFlow.new()

## `--no-focus-pause`, kept in a member so a test can set it directly and check the release shape.
var _no_focus_pause := false

## The developer's furniture over the run — see `DebugReadout`. Built in `_ready()`; null for a
## script-only `main` a test drives with no boot behind it.
var _readout: DebugReadout
## A rig's lock-out — see `RigLock`. Built first thing in `_ready()`.
var _rig_lock: RigLock
## The half second of ignored input after the game gets focus back — see `ReturnWindow`. Built in
## `_ready()`; its departures open the pause through `_pause_on_focus_lost()`.
var _return_window: ReturnWindow

var _city: City
## The run this boot plays, taken off its sitting once, with the sitting (`_take_the_run()`):
## the sitting is where the run lives (`Sitting.take_the_run()`), since the sitting outlives the
## scene reloads that carry a run on, and this is where it is reached. This file reads the run through
## `_run` and hands it, typed `RunState`, to `GameSave` and to every reader it builds. Null
## until a sitting is taken.
var _run: RunState
## The parts of the run's state this node reads and writes most, taken off the run once and held.
var _spend: AttemptSpendState
var _facts: RunFacts
## The escape's building. In the escape it is built first and `_city` follows when she walks out of
## the service exit, so the two *are* both non-null for the whole of the city section — the
## building stays on its own map with nobody on it. On an ordinary run `_interior` is null and
## `_city` is the only world there is.
var _interior: InteriorScene
## **What stands the simulation in every world this boot builds** (`SimulationBuilder`): made once
## a boot (`_simulation_builder()`), handed what every part is equipped with and what the
## developer's flags decide, and asked for the city's simulation and the building's.
var _simulations: SimulationBuilder
## The drawn view of this boot's screen (`_the_drawn_view()`), null until something is handed it.
var _drawn_view: DrawnView = null
## The simulation standing in `_city` (`WorldSimulation`): the day's events, the crowd, the poster
## walls and the blackout. Stood with the city, by `_build_the_city()`; null before.
var _city_simulation: WorldSimulation
## The simulation standing in the escape's building: its events — the fire, the masked man, the
## rat, the steam and the explosions outside — run by the day's own `EventManager` on the
## building's map, from the building's own placements (`BuildingPlan`).
var _building_simulation: WorldSimulation
## The seed the building's placements and its night are drawn from, once a boot
## (`RunCalendar.day_rng(day, "finale-interior")`), so every attempt is the same building.
var _building_seed := 0
var _player: Stroller
var _baby: Baby
var _day: DayController
## The escape's last steps, the game walking her into the tunnel or across the bridge once the
## city section is won (`_walk_out_of_the_city()`). Built with the day.
var _walk_in: EscapeWalkIn
## The game walking her out of her door on the days that walk a tutorial route
## (`_step_her_out_of_the_door()`). Built with the day.
var _step_out: DoorStepOut
## Her street door's opening and shutting (`DoorOpening`), which day 1's opening shot ends in and
## `_open_her_door_for_the_day()` runs at every other start of a day at her door. Built when first
## needed, once the city's door stands (`_the_door_opening()`); null before.
var _door_opening: DoorOpening
## The sidewalk below her door, kept clear of the crowd until she has walked off it
## (`_keep_the_crowd_off_her_doorstep()`); null before the first start of a day at her door.
var _doorstep_hold: DoorstepHold = null
var _resistance: ResistanceDirector
## Where the hands of the officers who put up day 12's barrier are in their pictures, read with their page
## (`_hold_the_days_own_pages()`); null before the first day that needs it.
var _hand_places: HandPlaces = null
## The run log's owner for this boot — see `RunSession`. Built first in `_ready()`; null for a
## script-only `main` a test drives with no boot behind it.
var _session: RunSession

## The trace this boot hands game logic: the session's, or a silent one for a script-only `main`.
func _the_trace() -> RunTrace:
	return _session.trace() if _session else RunTrace.new()
var _hud: HudScript
## Kept because the run log is handed what it announces (`badges()`), to say what she is being
## warned about; the layer around it is kept only so the title screen can take it off the street.
var _edge: DangerEdge
var _edge_layer: CanvasLayer
## The light of the bombs over the escape city (`BlastLight`), built with the escape's city alone and
## kept so each start of its walk starts its night again (`_the_world_of()`).
var _blast_light: BlastLight
## What is currently charging the meter, drawn under the world rather than over it — see
## `_add_excitement_halo()`.
var _halo: ExcitementHalo
## Every frame's time by system, under `--frame-record`/`?framerecord=1`, or `null`. The readout
## carries its line, the last slow frame's three largest costs, so a stutter caught on a phone shows
## as caught.
var _frame_recorder: FrameRecorder
## What asks the page for the seconds its start takes (`use_start_times_page()` hands in another).
var _start_times_page := StartTimesPage.new()
## This start's seconds, or null where the page's address did not ask. Held for the life of the boot:
## the picture it waits for is drawn after `_ready()` has returned.
var _start_times: StartTimes
## The pointer controls, on their own layer for the same reason the danger edge is: they have to
## sit above the world they are drawn over. Built in `_ready()`, alongside `_touch_layer`.
var _touch_controls: TouchControls
## What brings the HUD, the pause button and the developer's readout in softly as a day begins.
var _arrival: SoftArrival
## Built in `_ready()` for `_touch_controls` to live on — `_apply_orientation()` needs somewhere to
## rotate, the same reason it exists before the controls question used to be answered.
var _touch_layer: CanvasLayer
var _summary: DaySummaryScript
var _pause: PauseScreen
## The beat a lost day holds on its cause before the summary (`_show_the_day_over()`). **It is kept
## after it has run out, until the next walk starts here** (`_hand_back_the_loss_view()`), since its
## camera holds the framing behind the lost day's screen; null otherwise. Whether the beat runs is
## `is_running()`'s answer, which focus loss asks (`_pause_on_focus_lost()`).
var _loss_hold: LossHold
## The loss's sentence while the beat runs, turned with the other screens if the window turns mid-beat.
var _loss_reason: LossReason
## The grey the world stays in behind a loss's screen, or null while no such screen is up
## (`_keep_the_world_grey_behind_a_loss()`).
var _loss_screen_grey: LossDrain
## Whether the screen-edge badges were up when the loss's screen took them down.
var _edge_was_up_before_the_loss := false
## Day 1's opening shot (`OpeningShot`) while it runs, between the title's dismissal and the first
## step; null otherwise. Focus loss asks it (`_pause_on_focus_lost()`).
var _opening_shot: OpeningShot
## The morning fade from the title to the park (`MorningFade`) while the title is going to black;
## null before and after, when the fade only draws.
var _morning_fade: MorningFade
## Whether the window lost focus while the title went to black, the opening shot ran or her door held
## the start of the day, so the pause opens when play begins.
var _focus_lost_in_the_shot := false
var _title: TitleScreen
## The small corner symbol a change in the save state shows — see `SaveIndicator`'s own doc. Raised
## by `_raise_save_indicator()`: in `_ready()`, ahead of the charge that can end a resumed run, and
## for the escape only when it is a run's own — the flag's escape touches the save not at all
## (`GameSave._uses_save()` refuses every one of them), so a symbol there could only ever stay dark.
## It may be the one a reloading `main` handed to the sitting (`_sitting`), not a child of this node.
var _save_indicator: SaveIndicator

## What this sitting keeps across the scene reloads a run makes — see `Sitting`'s own doc: the run
## carried on from its checkpoint, the title's answer, the title's restart stamp, the frame record's
## file and the save symbol a reload carries. Taken in `_ready()` by `_take_the_sitting()`: the one
## the boot before parked in the sitting's home, else built here; and handed to the title, the frame
## recorder and the save symbol. A `main` that never enters the tree has none.
var _sitting: Sitting
## The save this boot reads and writes: the one parked under the sitting (`GameSave`), which outlives
## the reload that frees this node, or the one `use_save()` handed in, which its caller owns. A
## handed save is set at once; otherwise `_ready()` takes it from under the sitting, or makes one.
var _save: GameSave
## The run log this boot writes (`Telemetry`): the one under the sitting, which outlives the reload
## that frees this node as the save does, or the one `use_run_log()` handed in, which its caller
## owns. Taken or made beside the save in `_ready()`, and handed to `RunSession`, which opens it.
var _run_log: Telemetry
## What the page counts (`VisitCounter`): the one under the sitting, made and handed the game's bus,
## the page's outbox and the engine's platform answers on the sitting's first boot, so its count
## of the run outlives every reload.
var _visit_counter: VisitCounter
## Where the sitting is parked before a reload and looked for at boot (`_park_the_sitting()`,
## `_take_the_sitting()`): the tree's root, which a reload leaves alone, unless `use_sitting_home()`
## handed another node. A test hands a node of its own, so a reload it stands in for parks and
## finds the sitting exactly as a real one does.
var _sitting_home: Node

## The player's own folder for desktop frame records, which a boot writes in unless a test hands it
## another (`use_frame_records_dir()`).
const FRAME_RECORDS_DIR := "user://frame-records"
var _frame_records_dir := FRAME_RECORDS_DIR

## Where the maps this boot's cities are built on come from (`use_city_maps()`): asked with the
## run's seed and the streets' layout (`_lattice`), it returns a map of its own. The generator, unless a
## suite hands another.
var _city_maps: Callable = CityGenerator.generate

## **How this game's streets and blocks are laid out**, made once by `configure()` of the run's own sizes
## (`RunConfig.city_sizes()`) under its ground rule (`RunConfig.ground_rule()`) and handed to everything that asks: the
## maps this boot's cities are built on and the rows of the catalogue.
var _lattice: StreetLattice = null

## What `_reload_the_scene()` calls in place of reloading the scene, set only by `use_reload()`. An
## empty `Callable`, the default, reloads normally.
var _reload_override := Callable()
## What `_quit()` and `_end_with()` (a scene recipe's ending of the game) call in place of quitting the
## tree, set only by `use_quit()`. An empty
## `Callable`, the default, quits normally.
var _quit_override := Callable()

## Owns the `--follow` camera and the event id it tracks between frames — the one piece of
## `DevRig` (`src/dev/dev_rig.gd`) that has to survive across calls, so it is the one piece kept
## on an instance rather than called as a `static`. The `--spawn`/`--overview`/`--meters` lookups
## against the live city need no instance and are called on `DevRig` itself.
var _dev_rig := DevRig.new()
## **The run's catalogue** (`EventCatalogue`), every row as this run plays its chargers: built
## once by `configure()` and handed to everything that reads a row.
var _rows: EventCatalogue = null
## `--route`'s own walker, `null` outside a debug build or with no `--route` given — see
## `src/dev/route_rig.gd`. Unlike `_dev_rig`, this owns a whole target queue that has to survive
## across a day's frames, so it is a child node rather than a bag of static lookups.
var _route_rig: RouteRig
## `--route` in the escape's building: see `_add_the_building_walker()`.
var _building_walker: BuildingWalker
## Whether the next walk is this boot's first: the developer's start flags apply to it only (`--spawn`
## and `--meters` on a day, `--start-escape <part>` in the building), and every later walk starts
## where the game puts her, with a fresh baby, like the game intends.
var _first_day := true
## Where the day director gets each walk's world (`DayWorldSource`): this scene, through
## `_stand_the_world()`.
var _worlds: DayWorldSource
## `GameSave.try_resume()`'s own return: `{}` on a fresh run, or `{"day_under_way": bool}` once
## the run already carries a resumed run's fields — set once in `_ready()` and read by
## `_on_title_start()`, which is the only place the title's own dismissal is not simply "start
## playing": with a save on disk, pressing start opens the day brief instead — or, when the load
## spent a hard run's last nerve, the ending. (A normal run's last nerve spent by the load opens the
## brief too, on its checkpoint's day.) Empty for every dev-flag or headless boot, since
## `GameSave._uses_save()` already refuses all of them — see that function's own doc — and for a
## boot that carries a run on from a checkpoint (`RunFlow.Opening.CARRIED_FROM_CHECKPOINT`).
var _resume := {}

## Whether opening the save spent a normal run's last nerve and sent it back to its checkpoint —
## set once in `_ready()`, before the charge, and read by `_show_the_resume_gate()` for the line the
## day brief carries. A hard run's last nerve ends the run instead (`RunHeader.ending()`).
var _resume_went_back := false

## Read once, in `configure()` — a run's touch hardware does not change, and `--touch` is the run's
## configuration — and handed to every screen that asks (`use_touch()`, `use_platform()`), so
## `_process()` can ask `ScreenOrientation.wants_rotation` every frame without asking the platform.
var _touch_available := TouchInput.available()
## The rotation `_apply_orientation()` last actually applied, so `_process()` can ask the same
## question every frame and reapply only on change — see that function's own doc for why a signal
## alone is not enough.
var _rotated := false
## The camera `_new_boot_camera()` made current while the boot's own player does not exist yet,
## until `_retire_the_boot_camera()` frees it — kept so `_apply_orientation()` can turn it with
## the window the same way it turns hers.
var _boot_camera: Camera2D

func _init() -> void:
	configure(RunConfig.at_boot())
	_worlds = Worlds.new(_stand_the_world)

## **The main scene's worlds, as the day director asks for them** (`DayWorldSource`): every walk's
## world is stood by `main._stand_the_world()`, which holds both the day's city and the escape's
## worlds and everything they are built from.
class Worlds extends DayWorldSource:
	var _stand: Callable

	func _init(stand: Callable) -> void:
		_stand = stand

	## Overrides DayWorldSource.stand.
	func stand(spec: DaySpec) -> DayWorld:
		var world: DayWorld = _stand.call(spec)
		return world

## Hands this boot its run configuration and sets the members read from it. `_init()` hands it the
## process's own (`RunConfig.at_boot()`); a test hands it one of its own before the boot runs, and a
## recipe's boot hands it the same run with the recipe on top.
func configure(run_config: RunConfig) -> void:
	config = run_config
	if _lattice == null or _lattice.sizes().words() != config.city_sizes().words() \
			or not _lattice.ground_rule().same_as(config.ground_rule()):
		_lattice = StreetLattice.new(config.city_sizes(), config.ground_rule())
	# Before anything is built from a catalogue row: every row as this run plays its chargers,
	# built once here and handed to every reader of a row. A second configure() at the same
	# timing (a recipe's boot) keeps the catalogue the first one built.
	_rows = EventCatalogue.of_run(_rows, config.charger_timing(), _lattice)
	_escape_scene_requested = config.starts_in_the_escape()
	_no_focus_pause = config.skips_the_focus_pause()
	_touch_available = TouchInput.available(config)

## Hands this boot what it calls instead of reloading the scene (a held restart, a continue that
## reloads, the escape's hand-over): a reload replaces the scene a test runner stands in. Set before
## the boot runs; a boot never handed one reloads normally.
func use_reload(reload: Callable) -> void:
	_reload_override = reload

## Hands this boot what it calls instead of quitting the game (the pause screen's quit, and a scene
## recipe's ending of the game, `_end_with()`). Set before
## the boot runs; a boot never handed one quits normally.
func use_quit(quit: Callable) -> void:
	_quit_override = quit

## Hands this boot a save of the caller's own (`GameSave`) in place of the one under its sitting: a
## suite's, at a scratch path, so nothing it drives reaches the player's save file. The caller owns
## it and hands the boot that stands for a reload the same one. Set before the boot runs.
func use_save(save: GameSave) -> void:
	_save = save

## Hands this boot a run log of the caller's own (`Telemetry`) in place of the one under its
## sitting: a suite's recording fake, so the boot writes nothing under the player's own and the
## suite reads back the lines it was handed. Set before the boot runs; the caller frees it.
func use_run_log(run_log: Telemetry) -> void:
	_run_log = run_log

## Hands this boot the node its sitting is parked in before a reload and looked for at boot, in
## place of the tree's root (`_sitting_home`): a suite's own node, which it frees afterwards, so
## nothing it drives is left at the root. Set before the boot runs; the boot that stands for the
## reload is handed the same node.
func use_sitting_home(home: Node) -> void:
	_sitting_home = home

## Hands this boot the page its start's seconds are read from and shown on (`StartTimes`), in place
## of the browser. Set before the boot runs.
func use_start_times_page(page: StartTimesPage) -> void:
	_start_times_page = page

## Hands this boot the folder its frame recorder writes a desktop record in, in place of the
## player's own (`FRAME_RECORDS_DIR`): a suite's scratch folder, so a boot that records reaches
## nothing real. Set before the boot runs.
func use_frame_records_dir(dir: String) -> void:
	_frame_records_dir = dir

## Hands this boot where the maps its cities are built on come from, in place of the generator
## (`CityGenerator.generate`): `source.call(seed, lattice)` returns a `CityMap` this boot owns from then
## on, asked once for each city it builds (the day's and the escape's), since each is repainted and
## closed on its own. A suite hands a cache of generated cities (`tests/city_map_cache.gd`), so a
## boot does not generate the city its seed already generated in the same process. The run's
## city is drawn through whichever source is set (`_the_run_city()`), the cache included. An authored
## scene's own map still wins. Set before the boot runs.
func use_city_maps(source: Callable) -> void:
	_city_maps = source

func _ready() -> void:
	if config.settings_refusal() != "" and _refuse_the_settings():
		return
	# Before anything reads what the sitting kept: the run carried over, the title's answer, the
	# save symbol a reload carried, the save itself.
	_take_the_sitting()
	# Null unless the page's address asked: the two moments below are then read off no clock.
	_start_times = StartTimes.for_this_start(config, _start_times_page)
	if config.asks_for_a_frame_record() and not _sitting.kept_frame_timing() is FrameRecord:
		_sitting.use_frame_timing(FrameRecord.new())
	# Before anything can end the run, so every boot (the escape's and a recipe's too) deletes the
	# save when its run ends.
	_save.clear_when_a_run_ends()
	if not config.recipe_path().is_empty() and not _author_the_scene():
		return
	# Before anything the observers watch can happen: the run log's header, the save's gate and
	# what the page counts all read this boot's configuration rather than the command line.
	_run_log.configure(config)
	_save.configure(config)
	_visit_counter.configure(config, _run)
	# The page counter outlives this boot under the sitting; the walks it counts begin on this boot's
	# own flow.
	_visit_counter.listen_to_the_flow(_flow)
	# The run log's owner, listening on the bus from here on, and the trace everything this boot
	# builds writes its own account into: the save and the atlas pages, which outlive this boot
	# under the sitting, take this boot's.
	_session = RunSession.new()
	_session.name = "RunSession"
	add_child(_session)
	_session.setup(_run_log, config, EventBus, _flow, _run, _run.attempt_spend().block_arcs())
	_run.use_trace(_session.trace())
	_save.use_trace(_session.trace())
	_sitting.atlas().use_trace_note(_session.trace().note)
	_sitting.atlas().use_polygon_shadows(config.draws_shadows_as_polygons())
	# Esc has to work even while a summary has the tree paused (a won day's or a won ending's),
	# so this node keeps running through a pause. Everything under it that *is* the game is put
	# back to pausable as it is created — see `_pauses_with_the_game()`. A child left on the
	# default INHERIT inherits ALWAYS from here, and then the pause does nothing to it: the
	# summary sets `get_tree().paused` while the player walks, the crowd drives and the
	# resistance deadline runs out behind a screen saying the day is over.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# As early as this scene's own script can act — see `RigLock`'s own doc for why nothing earlier
	# is reachable from GDScript at all.
	_add_the_rig_lock()
	WebDisplay.apply(config)
	_add_the_return_window(get_viewport())
	# A recording's own real wall clock runs several times slower than its game clock (saving one
	# frame costs far longer than the 1/60s it represents) — see `RigLock._quit_game_seconds`'s doc.
	# Physics interpolation blends a rendered frame between two physics ticks by how far the
	# frame's own real presentation time sits between them, so under that mismatch the blend never
	# advances: every recorded frame reads as the same tick, and her camera, the crowd and the
	# clock all read as frozen even though the simulation underneath is running correctly (confirmed
	# against the run log while building this). Off only for a recording — real play keeps the
	# smoothing `--fixed-fps` never runs under.
	if config.records_a_movie():
		get_tree().physics_interpolation = false
	# The developer's furniture, on whichever day the boot opens — see `DebugReadout`. It starts in
	# the shape it should have on this build rather than trusting the scene file's own default.
	_add_the_readout()
	# Read before `try_resume()` touches it, so the check below can tell a save that already
	# carried a section on the sitting's run (a handover reload,
	# `RunFlow.Opening.ESCAPE_HANDED_OVER`) from one that only got there because the line just
	# after this read it off the file (`RunFlow.Opening.ESCAPE_RESUMED`).
	var escape_section_before_resume := _facts.escape_section()
	if _escape_scene_requested:
		_start_the_flags_run()
	else:
		_settle_the_run()
	# **Whether a genuinely resumed escape is what this boot opens**: the game was closed inside a
	# section and opened again, as against the handover reload a won day 14 takes into the escape,
	# which reaches this boot with the same `run.facts().escape_section() != NONE`, the same non-empty
	# `_resume` and no way to ask either one which of the two just happened. Still `NONE` before
	# `try_resume()` and something else after means the value just arrived from the file it read,
	# since a handover already wrote it to the sitting's run (which a scene reload does not clear)
	# before this boot's own `_ready()` ever ran. A resumed escape opens on the title first, the
	# way a resumed day does; a handover opens straight on the building's brief.
	if _flow.escape_from_a_run() and _escape_section_came_from_the_file(
			escape_section_before_resume, _facts.escape_section()):
		_flow.set_opening(RunFlow.Opening.ESCAPE_RESUMED)
	var first := _the_first_day()
	# After the run seed is settled and before anything is generated, so the log opens on the
	# seed it is a trace of. A run carried on from a checkpoint, or handed over to the escape, keeps
	# writing the log it already has — see `RunSession.open()`.
	_session.open(_run.header().run_seed(), _somebody_is_playing(),
			_flow.opening() == RunFlow.Opening.CARRIED_FROM_CHECKPOINT
					or first.section_kind() != DaySpec.Section.NONE)
	# Before the city, before the player, before the title: every page a day can draw is on disk
	# already and this is the last moment nobody is watching a frame. After the log is open, so
	# the run log carries a line per page with the moment it loaded in — see `AtlasLibrary`.
	#
	# **The escape's own pictures are held here too, at its boot rather than behind a section's
	# brief**, which is the screen PLAYTEST-109 asks for — "this is only needed in the escape day
	# brief" — because the brief is raised *over* a section that has already been assembled and she
	# has already been put down in: there is no frame between the two for a page to arrive in. The
	# rule the moment exists for is satisfied here instead, at the one point in the sequence where
	# nobody is watching a frame, and no ordinary day pays for those pictures.
	if first.section_kind() == DaySpec.Section.NONE:
		_hold_every_page_a_day_draws(AtlasLibrary.MOMENT_STARTUP, NO_FURTHER_GROUPS, false)
	else:
		_hold_every_page_a_day_draws(AtlasLibrary.MOMENT_ESCAPE, BUILDING_ONLY_GROUPS
				if first.section_kind() == DaySpec.Section.BUILDING else ESCAPE_ONLY_GROUPS, true)
	# A save whose day was under way when it was written loses that day, through the same code
	# path an ordinary lost day takes — one nerve, the resistance given back, the same day again,
	# and the last nerve doing exactly what it does there: a hard run ends, a normal one goes back
	# to its checkpoint. Applied before anything downstream (the HUD, the city's own act) ever reads
	# a nerve count or a resistance state that has not been charged yet. A hard run's last nerve
	# ends the run here (`RunHeader.ending()`), and `_on_title_start()` shows that ending, or the
	# brief, once the title itself has been dismissed. An escape section is never saved as under way
	# (`DaySpec.is_saved_as_under_way()`), so a resumed escape is never charged here.
	#
	# **The symbol exists before this charge**, because the charge can end the run and the run's
	# end deletes the save, a change the symbol shows (`GameSave.clear()` announces it on
	# `EventBus`, which only an indicator already built hears). The flag's escape touches the save
	# not at all, so it gets none.
	if first.section_kind() == DaySpec.Section.NONE or _flow.escape_from_a_run():
		_raise_save_indicator()
	if _resume.get("day_under_way", false):
		_resume_went_back = _run.calendar().a_loss_goes_back_to_the_checkpoint()
		_run.calendar().finish_day(GameEnums.DayResult.LOST_HARD_FAIL)
	# **One boot, and the first day decides its world.** A day is walked in the city, built here
	# around her doorstep; the escape's sections build their own worlds when each begins
	# (`_stand_the_world()`, asked by the day director after the section is announced), so
	# whatever the building or the city does as it is built is already that section's.
	var walks_a_day := first.section_kind() == DaySpec.Section.NONE
	var ground := Vector2.ZERO
	if walks_a_day:
		var elapsed := Time.get_ticks_msec()
		_build_the_city()
		if _start_times:
			_start_times.city_stands()
		print("[Main] city generated in %d ms (seed %d)" % [
			Time.get_ticks_msec() - elapsed, _city.map().city_seed()])
		ground = _city.map().stepping_out_position()
	# Where she is put down (just below her door) before her own `Camera2D` exists, so the two frames `_warm_the_canvas_shaders()`
	# awaits below draw the ground the title screen and the day itself will, rather than the
	# world's default identity transform — see `_new_boot_camera()`'s own doc. Freed once she has
	# been put down for real. In the escape nothing of the world is built yet, so world origin is
	# as good as any other point.
	var boot_camera := _new_boot_camera(ground)
	if config.warms_the_canvas_shaders():
		await _warm_the_canvas_shaders(boot_camera.global_position)

	if walks_a_day:
		_player = _make_player()
		_city.add_entity(_player)
		_player.clear_camera_limits()
		_baby = _player.get_node("Baby")
		_put_her_in(_city.map(), _city)

	_build_the_screens()

	# After every layer `_apply_orientation()` touches exists — it reaches `_summary`, `_pause`
	# and `_title` too, not just the HUD and the two layers built just above. `_process()` is what
	# keeps it current from here on, not a `size_changed` connection — see that function's own doc.
	_apply_orientation()

	# No `ResistanceDirector` in the escape: it has no subquest to advance.
	if walks_a_day:
		_resistance = ResistanceDirector.new()
		_resistance.name = "Resistance"
		add_child(_resistance)
		_pauses_with_the_game(_resistance)
		_resistance.use_trace(_the_trace())
		_resistance.use_atlas(_sitting.atlas())
		_resistance.use_hand_places(_hand_places)
		_resistance.use_bus(EventBus)
		_resistance.use_frame_timing(_sitting.kept_frame_timing())
		var events := _city_simulation.events()
		_resistance.setup(_rows, _city.map(), _run, events, _city.streets(), _city.fronts(),
				_city, _city.navigator(), events.spawn_siting())
		_resistance.use_player(_player)
		# The director's own question about her view — no camera of its own, so it asks the day's
		# one view (`VisibleView`) rather than growing a second one: "has she seen this" for a
		# mark's notice. Whether anything it places or removes is anywhere on screen, covered
		# corners included, is the city's siting's, over the same view.
		_resistance.set_sight(events.visible_view())

	_day = DayController.new()
	_day.name = "Day"
	_day.set_invincible(config.is_invincible())
	_day.set_daylight_at_the_start(config.daylight())
	add_child(_day)
	_pauses_with_the_game(_day)
	_day.setup(_run)
	_day.day_finished.connect(_on_day_finished)
	# Deliberately **not** `_pauses_with_the_game()`: the walk-in runs while the tree is paused, the
	# world frozen around her (`_walk_out_of_the_city()`).
	_walk_in = EscapeWalkIn.new()
	_walk_in.name = "WalkIn"
	add_child(_walk_in)
	# Pauses with the game: a real pause stops her steps as it stops her.
	_step_out = DoorStepOut.new()
	_step_out.name = "StepOut"
	add_child(_step_out)
	_pauses_with_the_game(_step_out)
	if _readout:
		_readout.watch(_player, _baby, _day)

	if walks_a_day and config.asks_for_a_frame_trace():
		var trace := FrameTrace.new()
		trace.name = "FrameTrace"
		add_child(trace)
		trace.setup(_flow.in_the_title, _readout.readout_on, _readout.graph_on, _run_log.is_active,
				_event_source(), _crowd_now(), _player, _day, Array(config.dev_flag_words()), _run)

	if walks_a_day and config.asks_for_a_frame_record():
		_frame_recorder = FrameRecorder.new()
		add_child(_frame_recorder)
		_frame_recorder.setup(_flow.in_the_title, _in_the_opening_shot, _event_source(), _crowd_now(),
				_city.ground_mode_in_force(), _city.water_pictures, _player, _day,
				_run, _sitting, _frame_records_dir)
		_readout.watch_frames(_frame_recorder)

	# Built before `_start()`, whose `day_planned` starts it once the day it is meant to walk
	# actually exists — see `src/dev/route_rig.gd`.
	if walks_a_day and not config.route_targets().is_empty():
		_add_the_route_rig(_resistance)

	# `VisitCounter`'s own "the escape: begun" — the fresh handover from a won day 14 only, never a
	# resume of one already under way, which is not the sequence beginning.
	if not walks_a_day and _flow.opening() == RunFlow.Opening.ESCAPE_HANDED_OVER:
		EventBus.escape_begun.emit()
	# The day's spec is read again rather than `first`'s, since a resumed day under way may have
	# just been charged back to its checkpoint's day above.
	if not _start(_day_spec(config, _run.header().day()) if walks_a_day else first):
		_retire_the_boot_camera()
		return
	if walks_a_day:
		_write_dawn_for_a_resumed_run()
	else:
		# The section's world was built inside the start above, after the boot's own orientation
		# pass.
		_apply_orientation()
	# `_player.reset_at()` above has just put her own camera exactly where the boot camera was
	# standing in for it, so retiring it now hands the viewport's current camera straight to hers —
	# see `_new_boot_camera()`'s own doc.
	_retire_the_boot_camera()
	# No step below waits for a frame, so the next picture drawn is the first with the whole start
	# done and the title, or the escape's first screen, up.
	if _start_times:
		_start_times.she_can_walk_from_the_next_picture()

	if config.asks_for_the_overview() and _city:
		DevRig.make_overview_camera(self, _city.camera_bounds(Tuning.CAMERA_LOOK_AHEAD), get_viewport_rect().size)
	if walks_a_day:
		_dev_rig.setup_follow_camera(self, config.follow_target(), config.zoom_override())
	_add_trailer_rigs()
	if _flow.plays_an_authored_scene():
		_begin_the_scene(walks_a_day)

	_add_the_screenshot_rig()

	# Apart from the boot-order block above and below: `StillWatch` only reads the city's map,
	# lights, events and crowd, `_player` and `_day`, which already exist by here, and does not
	# affect what day starts or how.
	if walks_a_day and config.quits_when_still():
		var still_watch := StillWatch.new()
		still_watch.name = "StillWatch"
		add_child(still_watch)
		still_watch.use_trace(_the_trace())
		still_watch.setup(_city.map(), _city.traffic_signals(), _event_source(), _crowd_now(), _player,
				_day, config.quit_when_still_seconds(), StillWatch.telemetry_picture_dir(_run_log),
				config.records_a_movie())

	# The escape's first screen — see `_open_the_first_screen_of_the_escape()`. An authored scene
	# has already started playing above.
	if not walks_a_day:
		if _flow.plays_an_authored_scene():
			return
		_open_the_first_screen_of_the_escape(_flow.opening() == RunFlow.Opening.ESCAPE_RESUMED)
		return
	# **Except under a rig.** A screenshot tool that opened onto the title screen would photograph
	# the title screen, which is every `tools/shot.sh` recipe quietly answering the wrong
	# question, and `--press` and `--walk` would hold keys against a game that has not begun.
	# A rig is driving, so it starts the day the way the player would. `--title` is how the screen
	# itself gets photographed. `_resume` is always empty here for every one of these branches —
	# `GameSave._uses_save()` already refuses a dev-flagged or headless run, so a rig boot and a
	# resumed boot can never both be true — but the title still comes up for an ordinary resumed
	# boot exactly as it does for a fresh one; see `_on_title_start()` for what pressing start on it
	# then leads to.
	# Through `config`, whose command-line flags answer nothing outside a debug build, so a release
	# export cannot be told to skip its own front door: `--no-title` is a rig's convenience like
	# every other flag here, and the title screen is the game's first screen.
	#
	# The continue that carried the run on here was the press that starts the checkpoint's day, so
	# no title and no brief stand in front of it: she is playing it from this frame, and the save
	# says so.
	if _flow.opening() == RunFlow.Opening.CARRIED_FROM_CHECKPOINT:
		if not _open_her_door_for_the_day():
			_engage_the_day()
		return
	if _show_an_ending_for_a_rig():
		return
	if config.skips_the_title():
		_flow.engage()
		_hand_the_streets_her()
		return
	_open_the_title()
	if config.asks_for_the_walking_trial():
		_hand_over_to_the_walking_trial()

## `?debug=1&trial=walking`: the walking people of the trial wait at the tree's root for this title to be seen, then take this
## scene off and are timed alone (`src/dev/walking_trial.gd`). Loaded here and not preloaded, so that no other boot reads it.
func _hand_over_to_the_walking_trial() -> void:
	_the_first_start_is_over()
	var script: GDScript = load("res://src/dev/walking_trial.gd")
	var trial: Node = script.new(get_tree().unload_current_scene, _lattice)
	get_tree().root.add_child.call_deferred(trial)

## **The escape opens on its section's brief**, the screen a day's continue would otherwise lead to
## — **unless it is a genuinely resumed escape** (`resumed_from_disk`, which `_ready()` reads off
## `_escape_section_came_from_the_file()`), which opens on the title first, exactly as a resumed day
## does, and the title's start then shows the brief (`_show_the_resume_gate()`). Either screen
## pauses the tree, so the section's clock, started by `_start()`, stands still behind it.
## A walker (`--route`) has the brief's continue pressed for it by the route rig (`RouteRig.press_the_brief()`),
## through the run flow's own `brief_opened`. Its own function so a test booting the real scene can
## drive every answer.
func _open_the_first_screen_of_the_escape(resumed_from_disk: bool) -> void:
	if resumed_from_disk:
		_open_the_title()
	else:
		_show_the_section_brief()

## The run this boot plays, when it plays a day or a run's own escape: carried on from a
## checkpoint, picked back up from the save, or begun fresh.
func _settle_the_run() -> void:
	# Tried before a fresh run is started, so a resumed run keeps the seed, the day and everything
	# else it held rather than being handed a new one. `GameSave._uses_save()` is the one gate every
	# read and write of the save goes through, so a dev flag, a headless boot or a release build
	# with nothing on disk yet all fall straight through to `_resume.is_empty()` and an ordinary
	# fresh run below — see `GameSave`'s own doc. Kept on the instance, not a local, so
	# `_on_title_start()` can still read it once the title's own start button is pressed.
	#
	# **A run carried on from a checkpoint reads no file**: the sitting's run already holds it, and
	# `GameSave.load_in_memory()` puts it back through the same JSON and the same `_apply()` a load
	# does, so this boot builds on exactly what a load would give it, on any run.
	var carried := _sitting.carries_the_run_over()
	_sitting.spend_the_carry()
	if carried:
		_save.load_in_memory(_run)
	else:
		_resume = _save.try_resume(_run)
	# **`run.facts().escape_section()` is asked before a fresh run is started, not after.** It is set
	# two ways and both of them must survive this line: the save above restores it for a game
	# closed inside a section, and a handover from day 14 leaves it set on the sitting's run across
	# the scene reload that reaches this boot — a reload under a dev flag or in a headless rig,
	# where `GameSave._uses_save()` refuses every read, would otherwise start a brand new run over
	# the one that just earned its ending.
	if _resume.is_empty() and _facts.escape_section() == DaySpec.Section.NONE \
			and not carried:
		_run.start_run(config.seed_override())
		_apply_the_parent_flag()
		_run.header().set_day(config.day_override())
		_apply_the_mode_flags()
	# `VisitCounter`'s own "a run begun fresh, or resumed from the save" — fired once here for
	# every path through this function, ordinary or handed over to the escape, since run.header().day()
	# is already settled for both by this line. `resumed` says only whether `GameSave.try_resume()`
	# found a file; it cannot also tell a file a real previous visit left from one a
	# `reload_current_scene()` earlier in this same page's life just wrote — a won day 14 handing
	# over to the escape is exactly that case. `VisitCounter` is where that distinction is made,
	# since only it can know whether *this page* has already reported a run beginning once before.
	#
	# Not for a run carried on from a checkpoint, which is the same run going on, not one beginning.
	if not carried:
		EventBus.run_begun.emit(_run.header().day(), not _resume.is_empty())
	# The run's ending, played rather than announced: a won day 14 with every task complete hands
	# over to the escape, and a game closed inside a section opens on it again — which of the two
	# `_ready()` tells once it knows whether the section came from the file.
	if carried:
		_flow.set_opening(RunFlow.Opening.CARRIED_FROM_CHECKPOINT)
	elif _facts.escape_section() != DaySpec.Section.NONE:
		_flow.set_opening(RunFlow.Opening.ESCAPE_HANDED_OVER)
	elif not _resume.is_empty():
		_flow.set_opening(RunFlow.Opening.RESUMED)

## `--start-escape`: the escape with no run behind it, so a rig or a person can walk it on demand. A
## fresh run of its own, on day 1 — `--day` does not move it; an authored scene's own day does
## (`config.day_override()`, the recipe's day once `RunConfig.with_recipe()` has laid it on) —
## and no `run_begun`, since nothing about it is a run the page should count.
func _start_the_flags_run() -> void:
	_flow.set_opening(RunFlow.Opening.ESCAPE_BY_FLAG)
	_press_the_escape_briefs_for_a_rig()
	_run.start_run(config.seed_override())
	_apply_the_parent_flag()
	if _flow.plays_an_authored_scene():
		_run.header().set_day(config.day_override())
	_apply_the_mode_flags()

## A rig on `--start-escape` (`--walk`, `--after`, `--press`, a script) has each escape section's
## first brief pressed for it, as `--route`'s walkers do (`BriefPresser`): a capture rig never
## wants the brief standing, which holds the tree paused over a walk that goes nowhere. A person's
## run is no rig and keeps its brief. A `--route` run has its own walker press the same brief; the
## second continue is absorbed, since `RunFlow.continued()` answers only a continue raised in the
## mode the flow is in. The retry brief after a loss is left to a person, as there.
func _press_the_escape_briefs_for_a_rig() -> void:
	if not config.runs_as_a_rig():
		return
	var presser := BriefPresser.new([DaySpec.Section.BUILDING, DaySpec.Section.CITY])
	presser.use_continue(_on_summary_continued)
	_flow.brief_opened.connect(func(spec: DaySpec) -> void: await presser.press(get_tree(), spec))

## The day this boot opens on: the run's own day, or one of the escape's two sections. **Which
## section is the run's own record where there is one** (`run.facts().escape_section()`, which a save
## closed inside the city carries), and the flag's word where there is none — `city` boots the
## city section on its own, with no building built at all.
func _the_first_day() -> DaySpec:
	if _escape_scene_requested or _flow.escape_from_a_run():
		var start_at_the_city := _escape_start_part() == "city" \
				or (_flow.escape_from_a_run() and _facts.escape_section() == DaySpec.Section.CITY)
		return _escape_section_spec(DaySpec.Section.CITY if start_at_the_city
				else DaySpec.Section.BUILDING, config.escape_section_length(), config.escape_bag())
	return _day_spec(config, _run.header().day())

## One of the fourteen days as this boot walks it: `day`, its clock `config`'s length for it
## (`RunConfig.day_length_for()`, which `--day-length` compresses). The one spec a day is handed to
## its clock, its HUD and its events alike, an authored scene's day included.
static func _day_spec(run_config: RunConfig, day: int) -> DaySpec:
	return DaySpec.for_day(day, run_config.day_length_for(day))

## One of the escape's two sections, `length` seconds long, with its own words — *"Escape the
## building"* and *"Escape the city"*, the player's names for the two screens — handed to the spec
## here, since the spec is data and names nothing of the UI's. `section` is a `DaySpec.Section` as
## an `int`.
static func _escape_section_spec(section: int, length: float, escape_bag: String) -> DaySpec:
	return DaySpec.for_section(section, length, Texts.ESCAPE_BUILDING
			if section == DaySpec.Section.BUILDING else Texts.ESCAPE_CITY, escape_bag)

## The screens every boot stands around the walk, built the same way whichever day it opens on:
## the HUD; the screen-edge badge, the halo and the debug view when a world already stands (the
## escape's sections add theirs as each world is built); the touch controls; the summary, the pause
## and the title, with one set of handlers for all three.
func _build_the_screens() -> void:
	_hud = HUD.instantiate()
	_hud.use_atlas(_sitting.atlas())
	_configure_the_hud()
	_hud.use_touch(_touch_available)
	add_child(_hud)
	_flow.day_started.connect(_hud.use_the_day)
	# The walk out of her door starts wherever a day 1 or 2 begins (a title, a brief, the shot, a summary's
	# continue, a retry, a rig), once she is put down; it waits behind whatever gate has the tree paused.
	_flow.day_planned.connect(_step_her_out_of_the_door.unbind(2))
	if _player:
		_add_danger_edge()
		_add_excitement_halo()
		_add_debug_layers()
		_add_route_lines()
	_add_touch_controls()
	_summary = DAY_SUMMARY.instantiate()
	_summary.use_touch(_touch_available)
	_summary.use_atlas(_sitting.atlas())
	add_child(_summary)

	# Deliberately not `_pauses_with_the_game`: a pause screen that pauses with the game cannot
	# unpause it. It inherits ALWAYS from this node, which is what it wants.
	_pause = PAUSE_SCREEN.instantiate()
	_pause.use_platform(_touch_available, QuitOption.available(config))
	_pause.use_run(_run)
	_pause.use_atlas(_sitting.atlas())
	add_child(_pause)
	# So `_pause.open()`/`close()` can stash and restore the heading she carried into an ordinary
	# Esc-pause — see `PauseScreen._touch_controls`'s own doc. `_add_touch_controls()` already ran
	# above, so `_touch_controls` exists by now.
	_pause.set_touch_controls(_touch_controls)

	_arrival = SoftArrival.new()
	add_child(_arrival)
	_arrival.use(_hud.whole())
	_arrival.use(_touch_controls)
	_arrival.use(_status)

	_connect_summary_and_pause_signals()

	# Same reasoning, one screen further out. See `TitleScreen`.
	_title = TITLE_SCREEN.instantiate()
	_title.use_platform(_touch_available, QuitOption.available(config))
	_title.use_run(_run)
	_title.use_sitting(_sitting)
	_title.use_atlas(_sitting.atlas())
	add_child(_title)
	_title.start_requested.connect(_on_title_start)
	_title.quit_requested.connect(_quit)

## Whether `escape_section` arrived from a file `GameSave.try_resume()` just read, rather than
## surviving on the sitting's run from a handover reload earlier in this same process — see where
## `_ready()` sets `RunFlow.Opening.ESCAPE_RESUMED` for why the two need telling apart at all.
## Pulled out, the two live reads of `run.facts().escape_section()` taken out of it, so a test
## can drive every combination directly rather than only through a real save on disk.
static func _escape_section_came_from_the_file(before_resume: int, after_resume: int) -> bool:
	return before_resume == DaySpec.Section.NONE and after_resume != DaySpec.Section.NONE

## `--screenshot` and the timed runs `AutoScreenshot` drives, on any day; nothing without one. An
## authored scene played by script times the capture off its own physics clock and prepares it.
func _add_the_screenshot_rig() -> void:
	var screenshot := AutoScreenshot.from_config(config)
	if not screenshot:
		return
	if _flow.plays_an_authored_scene() and _flow.scene().plays_by_script():
		screenshot.use_simulation_clock(_flow.scene().elapsed)
		screenshot.use_before_capture(_flow.scene().prepare_capture)
	add_child(screenshot)

## `--parent mother|father` over the roll `RunState.start_run()` just made from the seed, so a
## trailer shot shows the parent its shot list names. Called straight after each of this file's
## two `start_run()` calls, before anything reads the choice — `_hold_every_page_a_day_draws()`
## holds that parent's atlas page and `_make_player()` binds the rig to it.
func _apply_the_parent_flag() -> void:
	var parent := config.parent_override()
	if parent != "":
		_run.header().set_parent_is_father(parent == "father")

## `--hard`, `--nerves N` and `--tasks N` over the fresh run `RunState.start_run()` just made, so a
## rig can reach what running out of nerves does in either mode without spending four nerves first,
## and look at a late day with any count of the resistance's tasks. The tasks are set before the
## first dawn, which photographs them (`RunCalendar.begin_day()`), so a retried day gives back the
## same count.
## `--hard` is also what the title's checkbox opens on (`TitleScreen.open()` reads the
## `hard_mode` of the run it is handed), so `--title --hard` photographs it checked. Called
## straight after each of this file's two `start_run()` calls, beside
## `_apply_the_parent_flag()`.
func _apply_the_mode_flags() -> void:
	if config.asks_for_hard_mode():
		_run.calendar().choose_mode(true)
	var nerves := config.nerves_override()
	if nerves > 0:
		_run.header().set_nerves(nerves)
	var tasks := config.tasks_override()
	if tasks >= 0:
		_run.resistance().set_progress(tasks)

## What the HUD draws of the developer's furniture: its debug header on a debug build, the release
## shape under `--player-view`, and the invincible mark under `--invincible`; whether it teaches the
## control lessons, which an authored mid-game scene has already learned (`RunFlow.lessons_learned()`);
## and the run its header and resistance line read. Set before `add_child()` runs the HUD's own
## `_ready()`.
func _configure_the_hud() -> void:
	_hud.configure(config.is_debug_build() and not config.asks_for_the_player_view(),
			config.is_invincible(), _flow.lessons_learned())
	_hud.use_run(_run)

## The trailer's two additions to a shot, on any day: `--zoom-out`'s camera move, started from
## whichever camera is current once her own has been placed, and `--caption`/`--title-card`'s text.
## Both add nothing unless their flag was given.
func _add_trailer_rigs() -> void:
	var seconds := config.zoom_out_seconds()
	var bounds := Rect2()
	if _city:
		bounds = _city.camera_bounds(Tuning.CAMERA_LOOK_AHEAD)
	elif _interior:
		bounds = _interior.camera_bounds()
	if seconds > 0.0 and bounds.has_area():
		var zoom_out := ZoomOutCamera.new()
		zoom_out.name = "ZoomOut"
		add_child(zoom_out)
		_pauses_with_the_game(zoom_out)
		zoom_out.setup(get_viewport().get_camera_2d(), bounds, get_viewport_rect().size, seconds,
				config.zoom_out_delay())
	var text := TrailerText.build(config.caption_text(), config.title_card_text())
	if text:
		add_child(text)

## All entry points bind the run's existing choice before the rig enters the tree or draws, hand
## the baby the bus she reports on (the `EventBus` autoload, which the day's clock, the HUD, the run
## log's observer and the event manager listen on) and her frame timing, and tell her when
## `--invincible` stands her excitement meter still. Her being let out of a checkpoint's hold
## (`Stroller.let_out_of_the_hold`) reaches the on-screen controls, which drop a heading they locked
## in with no finger down (`TouchControls.stand_still_after_hold()`), for each of the three places
## that make her, and nothing hears it before the controls exist.
func _make_player() -> Stroller:
	var player: Stroller = STROLLER.instantiate()
	player.use_atlas(_sitting.atlas())
	player.draw_as_father(_run.header().parent_is_father())
	player.step_at(config.step_rate())
	# A screen draws her camera eased; a run with none, or one asked for it, looks from the tick's own place.
	player.use_a_steady_camera(config.forces_steady_camera() or config.is_headless())
	player.use_lead_growth(config.lead_growth())
	var baby := player.get_node("Baby") as Baby
	baby.use_bus(EventBus)
	baby.use_frame_timing(_sitting.kept_frame_timing())
	if config.is_invincible():
		baby.freeze_excitement()
	player.let_out_of_the_hold.connect(func() -> void:
		if _touch_controls:
			_touch_controls.stand_still_after_hold())
	return player

## **The city, built, with its simulation standing in it**: a day's city and the escape's are both
## built through here. The city scene draws the map (`City.build()`), and the builder stands what
## moves and happens on it (`SimulationBuilder.in_the_city()`), handed the city's parts each part
## reads. `dark_from_the_start` is the escape's city (`DaySpec.is_dark_from_the_start()`).
func _build_the_city(dark_from_the_start := false) -> void:
	_city = _new_city()
	var map := _the_run_city()
	# The tutorial's walks, each read once as a route from the ground the generator laid on the run's
	# city and handed down in the city, which hands each day its own.
	_city.use_tutorial_walks(TutorialWalks.on(map))
	# The city takes the one page it holds for itself alone, what moves behind its windows, as it is built.
	_sitting.atlas().open_loading_window(AtlasLibrary.MOMENT_ESCAPE if dark_from_the_start else AtlasLibrary.MOMENT_STARTUP)
	_city.build(_rows, map)
	_sitting.atlas().close_loading_window()
	_city_simulation = _simulation_builder().in_the_city(_city, _city.map(), _city.navigator(),
			_city.streets(), _city.traffic_signals(), _city.buildings(), _run, dark_from_the_start)

## Where today's chalk mark stands while it is on offer, or `Vector2.INF` for none, with no
## resistance (the escape's boot): the reader the thought bubble about the mark is handed
## (`ResistanceDirector.mark_on_offer()`).
func _todays_mark() -> Vector2:
	return _resistance.mark_on_offer() if _resistance else Vector2.INF

## Whether the baby she carries is asleep, false before there is one.
func _the_babys_sleep() -> bool:
	return is_instance_valid(_baby) and _baby.is_asleep()

## **The boot's simulation builder**, made the first time a world needs one: equipped with this
## boot's trace, atlas and frame timing, the bus, the torn posters' textures, the drawn view of
## the screen (one object, handed to the builder for the events and to the crowd's view), the
## crowd's timing, and what the developer's flags decide.
func _simulation_builder() -> SimulationBuilder:
	if _simulations:
		return _simulations
	_simulations = SimulationBuilder.new(_rows)
	_simulations.equip(_the_trace(), _sitting.atlas(), _sitting.kept_frame_timing())
	_simulations.use_bus(EventBus)
	# The thought bubble that hints at the chalk mark asks the resistance where today's mark is, and
	# the resistance stands after the city's simulation: a narrow reader, read when it is asked.
	_simulations.use_the_mark(_todays_mark)
	# The thought about the walk home asks whether the baby sleeps, of whichever one she carries then.
	_simulations.use_the_babys_sleep(_the_babys_sleep)
	var drawn := _the_drawn_view()
	_simulations.use_the_drawn_view(drawn)
	_simulations.use_the_crowds_screen(ScreenCrowdView.new(self, drawn),
			FrameRecordTiming.new(_sitting.kept_frame_timing()))
	_simulations.leave_out(config.leaves_out_the_events(), config.leaves_out_the_crowd(),
			config.leaves_out_the_motion())
	if config.draws_cyclists_as_the_pelican():
		_simulations.make_every_cyclist_a_pelican()
	_simulations.force_a_row(config.forced_row(), config.forced_interval())
	if config.asks_for_the_blackout():
		_simulations.force_the_blackout()
	return _simulations

## The one drawn view of this boot's screen (`DrawnView`), made the first time something is handed it: the
## events, the crowd and the city's own moving scenery ask the same object.
func _the_drawn_view() -> DrawnView:
	if _drawn_view == null:
		_drawn_view = DrawnView.on(self)
	return _drawn_view

## A city node in the tree, handed what decides how it draws and schedules its own ground and
## scenery before `build()` reads it.
func _new_city() -> City:
	var city: City = CITY.instantiate()
	city.equip(_the_trace(), _sitting.atlas(), _sitting.kept_frame_timing())
	city.use_ground_recipe(_sitting.ground_recipe())
	city.use_run(_run)
	city.use_the_drawn_view(_the_drawn_view())
	city.schedule_scenery(config.ground_mode() as SceneryGround.Mode,
			config.plays_the_recipe_scripted())
	city.leave_out(config.leaves_out_the_shadows())
	city.let_windows_shine(config.window_shine())
	add_child(city)
	_pauses_with_the_game(city)
	return city

## **The city the run plays**: an authored scene's own map (`RunFlow.authored_map()`) as it is, else
## the city of the run's seed from this boot's map source (`use_city_maps()`). The city is a
## function of the run's seed alone, so a run resumed from a save is built on the city it played,
## and the fenced park and the alley tiles its save carries are blocks and tiles of that city.
func _the_run_city() -> CityMap:
	var authored := _flow.authored_map()
	if authored:
		return authored
	return _city_maps.call(_run.header().run_seed(), _lattice)

## **The world `spec` is walked in, standing** (`DayWorldSource.stand()`, which `Worlds` answers
## through this): built the first time a section asks for it, and the world already standing on
## every later ask, so a retried day or section walks the world it already has.
##
## - **The building** (`DaySpec.World.BUILDING`): built once (`_build_the_escape_building()`), its
##   night started again on every entry from the same seed, so a retry is the same building. She
##   starts at her own flat's door, or on the boot's first walk at the part `--start-escape` names.
## - **The city**: the day's, built at boot round her doorstep, or the escape's, built here the first
##   time the city section begins — out of the building's service exit, or straight onto the street
##   on a boot that opens there (`_build_the_escape_city()`).
##
## **Walking out of the building, its wall blockers and its pictures go; its fade stays.** The
## building and the city share one physics space and one canvas, both laid out from the world
## origin, so its blockers would stand across the city's top rows as a wall nobody draws (inbox
## #777 in minty-lemur) — `InteriorScene.take_the_walls_out()` — and its walls and doors would be
## drawn on the city's top streets — `InteriorScene.put_the_pictures_away()`, once the city stands
## and she has been moved into it. The fade is not reversed here:
## `InteriorScene` holds the black at full opacity from the moment she reaches the door, and
## `_start()` clears it once she has been put down on the street, so nothing of the city is seen
## being assembled. The building's own events stop rather than playing on to an empty map — the
## vents, the window flashes and the masked man on the stairs would
## otherwise run for the rest of the sequence, unseen and in the log.
##
## The world answers what its walk is won at — on a walk home the map her front door is on, on a walk
## out of the city its two ways out — and the day director hands both on (`DayWorld.home_map()`,
## `exits()`).
func _stand_the_world(spec: DaySpec) -> DayWorld:
	var world := _the_world_of(spec)
	_watch_the_walk()
	return world

## The world of `_stand_the_world()`, built where it is not yet and standing.
func _the_world_of(spec: DaySpec) -> DayWorld:
	if spec.world_kind() == DaySpec.World.BUILDING:
		if not _interior:
			_build_the_escape_building()
		_interior.start_the_night(_building_seed)
		_add_the_building_walker()
		var start_at := _interior.part_world_position(_escape_start_part()) if _first_day \
				else _interior.start_world_position()
		# The same seed on every entry, so a retry is the same building.
		var building_rng := RandomNumberGenerator.new()
		building_rng.seed = _building_seed
		return DayWorld.in_the_building(_interior.map(), _building_simulation.events(), _player,
				_baby, start_at,
				Vector2.UP, building_rng)
	if not _city:
		if _interior:
			_interior.take_the_walls_out()
		_build_the_escape_city(spec)
		if _interior:
			_interior.put_the_pictures_away()
			_sitting.atlas().stop_holding(BuildingRooms.GROUP)
		_add_the_route_rig_in_the_city()
	if _building_simulation:
		_building_simulation.events().stand_down()
	if _interior:
		_interior.stop_the_night()
	if _blast_light:
		# The same seed on every start of the city's walk, so a retry is the same night.
		_blast_light.start_the_night(
				_run.calendar().day_rng(_run.header().day(), "finale-city-night").randi())
	var home_map: CityMap = _city.map() if spec.goal_kind() == DaySpec.Goal.HOME else null
	var exits: Dictionary = _the_city_exits() if spec.goal_kind() == DaySpec.Goal.CITY_EDGE else {}
	var start_at := _city.map().stepping_out_position()
	if spec.start_point() == DaySpec.Start.SERVICE_EXIT:
		start_at = _finale_start_position()
	# The city's parts, each on its own: a walk and an authored scene are handed the same world.
	var world := DayWorld.in_the_city(_city, _city.map(), _city.streets(), _city_simulation.crowd(),
			_city_simulation.poster_walls(), _city_simulation.events(), _player, _baby, start_at,
			home_map, exits)
	world.use_hints(_city_simulation.hints())
	return world

## The first world a boot stands is where the run log's session is handed what it watches every
## walk with besides the walk's world — the day's clock, the resistance (none in the escape) and the
## badges, which all exist from here on, the escape's badges built with its first world. Once a boot,
## before the walk is announced.
func _watch_the_walk() -> void:
	if not _walk_watched and _session:
		_walk_watched = true
		_session.watch(_day, _resistance, _edge.badges() if _edge else null)

## Whether the run log's session has been handed what it watches every walk with — once a boot.
var _walk_watched := false

## Hands her and the baby the map of the world she now walks (`WorldMap`) and the world that draws
## it (`WorldContext`): the stroller asks the map how the ground under her turns a press
## (`Stroller.set_map()`), and the baby asks the world how loud it is and what the ground does to
## her (`Baby.set_world()`); and a city's events are handed her
## (`EventManager.use_player()`, `use_view_focus()`), and each world's events are handed what the controls cover
## (`_hand_the_controls_cover_to_the_events()`). Called whenever she is put into
## a world, so neither ever asks a world she has left.
func _put_her_in(map: WorldMap, world: WorldContext) -> void:
	_player.set_map(map)
	_baby.set_world(world)
	if _city_simulation:
		_city_simulation.events().use_player(_player)
		_city_simulation.events().use_view_focus(StrollerViewFocus.new(_player))
	_hand_the_controls_cover_to_the_events()
	if _readout:
		_readout.watch(_player, _baby, _day)

## Hands her to what meets her on the city's streets (`WorldSimulation.meet_her()`: the crowd, the
## poster walls and the blackout), **from the moment the world is live and she walks it**: not
## behind the title, where she stands aside (`Stroller.stand_aside()`), so a crowd handed her then
## would step round and bump a pram nobody sees and a crew would paste for nobody, but at
## `_engage_the_day()`, and where a day or an escape scene is walked with no title in front of it.
## Never taken back. The crowd's bus is handed at build (`SimulationBuilder`), and every one of its
## reports is about her, so the crowd says nothing before it has her.
func _hand_the_streets_her() -> void:
	_the_first_start_is_over()
	if _city_simulation and _player:
		_city_simulation.meet_her(_player)

## Hands each world's events what the on-screen controls cover of the screen, for their view of what
## she can see (`VisibleView`, `EventManager.use_controls()`). Idempotent, and called wherever either
## side comes to exist: the controls are built after a boot's first world (`_add_touch_controls()`),
## and the building's events after the controls. Nothing to hand before the controls exist, which is
## the tap scheme's whole view.
func _hand_the_controls_cover_to_the_events() -> void:
	if not _touch_controls:
		return
	if _city_simulation:
		_city_simulation.events().use_controls(_touch_controls.covering())
	if _building_simulation:
		_building_simulation.events().use_controls(_touch_controls.covering())

## Whether the current spec is walked in the escape's building (its first section) rather than the
## city: the one answer `_world_map()` and `_world_drawn()` both read.
func _walks_the_building() -> bool:
	return _flow.spec().world_kind() == DaySpec.World.BUILDING and _interior != null

## The map of the world the current spec is walked in — the building's in the escape's first
## section, the city's otherwise — the one the run flow hands down to her.
func _world_map() -> WorldMap:
	if _walks_the_building():
		return _interior.map()
	return _city.map() if _city else null

## The world the current spec is walked in, as the scene that draws it (`WorldContext`): the
## building's in the escape's first section, the city's otherwise. The run flow asks it what its
## ground does to her each walking frame.
func _world_drawn() -> WorldContext:
	if _walks_the_building():
		return _interior
	return _city

## Section one's world: the building, her in it, and the events inside it. Reaching its service
## exit is the section's goal, so the exit's own moment — once its fade has covered the screen —
## reaches the day's clock (`DayController.reach_the_exit()`).
func _build_the_escape_building() -> void:
	_interior = InteriorScene.new()
	_interior.use_atlas(_sitting.atlas())
	_interior.use_flash_gap(config.building_flash_gap())
	_interior.name = "Interior"
	add_child(_interior)
	_pauses_with_the_game(_interior)
	_interior.build()
	_interior.map().use_ground_rule(config.ground_rule())
	_interior.exit_requested.connect(_day.reach_the_exit)

	_player = _make_player()
	_interior.arrived_through_a_door.connect(_player.come_out_of_a_door)
	_player.use_carrying_rig()
	_interior.add_entity(_player)
	_player.set_camera_limits(_interior.camera_bounds())
	_baby = _player.get_node("Baby")
	_put_her_in(_interior.map(), _interior)

	# The building's events are the day's own manager, handed the building's map: no city, and the
	# whole plan in the world at once, since the building is walked part by part through doors.
	_building_simulation = _simulation_builder().in_the_building(_interior, _interior.map(),
			_interior.navigator(), _run)
	_building_simulation.events().use_player(_player)
	_interior.let_her_turn_back_while(_building_simulation.events().is_chased)
	_building_simulation.events().use_view_focus(StrollerViewFocus.new(_player))
	_hand_the_controls_cover_to_the_events()
	_building_seed = _run.calendar().day_rng(_run.header().day(), "finale-interior").randi()
	# The building shows what the city shows: the same badge, halo and debug view, reading its
	# events as a day reads the city's — see `_event_source()`. The city's own build calls the same
	# three again when she walks out, which points them at the street.
	_add_danger_edge()
	_add_excitement_halo()
	_add_debug_layers()

## Section two's world: the city she knows, built for the escape, and her moved into it.
##
## The city is generated from the run seed exactly as an ordinary run's is, so the streets, the
## parks and the two exits are the ones she has walked for fourteen days. What is different is
## everything laid *on* it, and every difference is the section's `DaySpec`, which the day director
## dresses and plans it by: `City.start_day()` dresses the blocks and grows no route tree, closures
## or region wall, since the walk is handed in once it is planned (`DaySpec.closes_the_streets()`), and the
## posters only show (`pastes_posters`); the crowd is nobody (`crowd_density`, *"no regular cars or
## regular people on the street"*); the plan is the escape's own (`DaySpec.walk_bag()`).
## It is dark from its first frame (`is_dark_from_the_start()`, which the city is built with) and
## stays at night (`runs_the_daylight_down()`).
func _build_the_escape_city(spec: DaySpec) -> void:
	_build_the_city(spec.is_dark_from_the_start())
	if not _player:
		_player = _make_player()
		_player.use_carrying_rig()
		_city.add_entity(_player)
		_baby = _player.get_node("Baby")
	else:
		# Out of the building and onto the street: the same rig, reparented.
		_player.get_parent().remove_child(_player)
		_city.add_entity(_player)
	# Told, not discovered: she now walks the street's map and the baby asks the street, not the
	# building behind her.
	_put_her_in(_city.map(), _city)
	_player.clear_camera_limits()
	# Built here for a boot straight onto the street, and pointed at the street here when she has
	# walked out of the building, which built them first — see `_add_danger_edge()`.
	_add_danger_edge()
	_add_blast_light()
	_add_excitement_halo()
	_add_debug_layers()
	_add_route_lines()
	# Some of the layers above may be `CanvasLayer`s built after the boot's own orientation pass,
	# so the rotation is applied again rather than left for the next time the window changes shape
	# — see `_apply_orientation()`, which is idempotent and is asked the same question every frame.
	_apply_orientation()

## **The light of the bombs over the escape city** (`BlastLight`): handed the city whose sky it
## lights and her, told of every event that goes off, and paused with the game. Once, with the
## escape's city.
func _add_blast_light() -> void:
	if _blast_light:
		return
	_blast_light = BlastLight.new()
	_blast_light.name = "BlastLight"
	_blast_light.use_the_sky(_city)
	_blast_light.use_player(_player)
	EventBus.event_activated.connect(_blast_light.see_it_go_off)
	_pauses_with_the_game(_blast_light)
	add_child(_blast_light)

## The city's two ways out, for a `DaySpec.Goal.CITY_EDGE` day: the thresholds, the middle of the
## carriageway on the spine's last row (`FinalePlanner.exit_tile()`'s row, the spine's centre line)
## rather than the points `CityEdge` draws its pictures at. The portal's own face is anchored on the
## map edge, past the last ground she can stand on, so the last row is where her control ends and
## the game walks her in (`EscapeWalkIn`).
func _the_city_exits() -> Dictionary:
	return {
		CityExit.Kind.TUNNEL: _exit_point(CityExit.Kind.TUNNEL),
		CityExit.Kind.BRIDGE: _exit_point(CityExit.Kind.BRIDGE),
	}

## One way out's threshold: the spine's centre line at that end (the tunnel's or the bridge's own
## column) on the centre of the last walkable row.
func _exit_point(exit_kind: int) -> Vector2:
	var row := _city.map().tile_to_world(FinalePlanner.exit_tile(_city.map(), exit_kind))
	var spine := _city.tunnel_world_position() if exit_kind == CityExit.Kind.TUNNEL \
			else _city.bridge_world_position()
	return Vector2(spine.x, row.y)

## `--start-escape`'s raw word (`config.start_escape_at()`), mapped onto a building part's waypoint to
## teleport to before the first frame — `"hallway_second"`, her own door, for every word this does
## not recognise, which covers both "not given" and a typo alike; `InteriorScene.part_world_
## position()` falls back the same way for a part name it does not recognise, so the two defaults
## agree without one calling the other. Kept here rather than in `DevFlags`, since mapping a word
## onto a part name only this file's own `InteriorScene` understands is not the parser's job.
##
## `"city"` is the one answer that is not a part of the building: it boots section two on its own,
## with no building built at all, so a rig or a person can look at the finale's streets without
## walking down the building first. `_the_first_day()` is what reads it that way.
func _escape_start_part() -> String:
	return _escape_part_for(config.start_escape_at())

## The mapping itself, with the configuration taken out of it.
static func _escape_part_for(raw: String) -> String:
	match raw:
		"city":
			return "city"
		"stairwell:left":
			return "stairwell_left"
		"stairwell:right":
			return "stairwell_right"
		"lobby":
			return "lobby"
		"basement":
			return "basement"
		"floor:1":
			return "hallway_first"
		_:
			return "hallway_second"

## `--route`'s walker (`RouteRig`, `src/dev/route_rig.gd`) on the city as it stands, started afresh
## by every `day_planned` from here on. `resistance` is null in the escape, which has no subquest.
func _add_the_route_rig(resistance: ResistanceDirector) -> void:
	_route_rig = RouteRig.new()
	_route_rig.name = "RouteRig"
	add_child(_route_rig)
	_pauses_with_the_game(_route_rig)
	_route_rig.use_trace(_the_trace())
	_route_rig.use_frame_timing(_sitting.kept_frame_timing())
	_route_rig.setup(_city.map(), _city_simulation.events(), _spawn_start, _player, _baby,
			resistance, _day,
			config.route_targets(), _run)
	_flow.day_planned.connect(_route_rig.start_day.unbind(1))
	_route_rig.use_continue(_on_summary_continued)
	_flow.brief_opened.connect(_route_rig.press_the_brief)

## `--route` in the escape's building: the game's own walker, built once, with the building (the
## city's rig, which needs the city, is built when the building is won). It presses the building's
## brief and walks her out (`BuildingWalker`, `src/dev/building_walker.gd`).
func _add_the_building_walker() -> void:
	if config.route_targets().is_empty() or _building_walker:
		return
	_building_walker = BuildingWalker.new()
	_building_walker.name = "BuildingWalker"
	add_child(_building_walker)
	_pauses_with_the_game(_building_walker)
	_building_walker.use_trace(_the_trace())
	_building_walker.setup(_interior.map(), _player, _day)
	_building_walker.use_continue(_on_summary_continued)
	_flow.day_planned.connect(_building_walker.start_section.unbind(1))
	_flow.brief_opened.connect(_building_walker.press_the_brief)

## `--route` in the escape's city: the game's own walker, built once the city stands — the first
## time a city section starts — and started on every attempt, with no `ResistanceDirector`. Its
## targets are the city's two ways out (`tunnel`, `bridge`) as much as anything a day offers. A rig
## the building section was booted with is built here, when the building has been won, and presses
## the city's brief's continue itself (`RouteRig.press_the_brief()`).
func _add_the_route_rig_in_the_city() -> void:
	if config.route_targets().is_empty() or not _city or _route_rig:
		return
	_add_the_route_rig(null)

## The screen a section opens on, over the world she is already standing in — *"each the apartment
## and escape city are treated as their own 'days' with brief and restart checkpoint"*: the day
## brief (`SummaryModel.brief_for()`), with the section's own words where "Day N of 14" stands.
## Its continue engages the section the way a resumed day's brief does (`_on_summary_continued()`).
##
## **It is also where the save is written.** A section's brief is the escape's only checkpoint, so
## it is the moment a closed game has to come back to, and the run's own record of which section
## that is (`run.facts().escape_section()`) was set as the section began. `false` because a section is
## never saved as under way (`DaySpec.is_saved_as_under_way()`): a resumed escape is not charged a nerve
## for it.
func _show_the_section_brief() -> void:
	_hud.visible = false
	_flow.open_brief()
	_save_now(false)
	_summary.show_summary(SummaryModel.brief_for(_run, "", _flow.spec().title()), _flow.mode())

## Where section two starts and restarts: the service exit, on the street beside the home block.
func _finale_start_position() -> Vector2:
	return FinalePlanner.service_exit_world_position(_city.map())

## Both screens' own restart reaches the one thing that means it, and both screens' own way out
## reaches the same quit — pulled into its own function, called once `_summary` and `_pause` both
## exist, rather than left as four lines split across each screen's own instantiation.
##
## **This is the fix for the day summary's own restart button holding, filling its bar, firing its
## signal, and being heard by nobody** — `_summary.restart_requested` had no connection at all next
## to `_pause.restart_requested.connect(_restart_run)`, which is the shape
## `tests/test_main.gd`'s restart-signals test now holds so a screen added
## later cannot repeat it silently: a green `check.sh` and a green suite both passed with the day
## summary's restart doing nothing, because nothing before this ever asked whether the signal was
## connected rather than only whether pressing the button emitted it.
func _connect_summary_and_pause_signals() -> void:
	_summary.continued.connect(_on_summary_continued)
	_summary.restart_requested.connect(_restart_run)
	_summary.screen_changed.connect(_keep_the_world_grey_behind_a_loss)
	_pause.quit_requested.connect(_quit)
	_pause.restart_requested.connect(_restart_run)

## Dev flag: `-- --ending bad|neutral|good` puts the last screen of a run on screen at boot.
##
## It exists for the same reason `--press` does: nothing in the suite or in a screenshot reaches
## this screen on its own. An ending is at the far end of fourteen days or five spent nerves, so
## looking at one otherwise means playing a run out — which is the `verify` skill's *"where a cue
## cannot be triggered on demand, relax its condition, look, and put it back"*, except that a flag
## is the honest version of relaxing it and does not have to be put back.
##
## It shows the screen and stops there: the day behind it is running, exactly as it would be under
## a real ending, and `space` restarts the run like any other finished one. `config.ending_override()`
## is "" on a release page nobody asked `?debug=1` of, so this cannot fire for a player.
func _show_an_ending_for_a_rig() -> bool:
	var wanted_arg := config.ending_override()
	if wanted_arg == "":
		return false
	var wanted := {
		"bad": GameEnums.Ending.BAD,
		"neutral": GameEnums.Ending.NEUTRAL,
		"good": GameEnums.Ending.GOOD,
	}
	if not wanted.has(wanted_arg):
		push_warning("unknown --ending '%s'" % wanted_arg)
		return false
	if config.asks_for_a_reloaded_run():
		_run.facts().note_a_reload_mid_day()
	_flow.show_ending()
	_summary.show_summary(SummaryModel.ending(_run, wanted[wanted_arg] as GameEnums.Ending),
			_flow.mode())
	return true

# --------------------------------------------------------------- the title ---

## Puts the game behind the title screen and keeps the *city* running while it is there, so the
## screen is the home and the street in front of it with the act I events playing out on it.
##
## The day is planned and built either way, so what is behind the screen is a real first morning
## rather than a menu with nothing under it — and `space` then starts a day that already exists.
## What has to be split apart is **the city and the day**, which the pause deliberately does not
## distinguish:
##
## - `get_tree().paused` stops everything `_pauses_with_the_game()` reaches — the clock, the
##   resistance deadline, the telemetry observer. Nothing about the run may advance behind a screen
##   the player has not dismissed.
## - `_city` is put back to `ALWAYS`, so the traffic drives and the events play out. It is the one
##   thing on the pausable list that is scenery as well as gameplay.
## - `_player` is pinned back to `PAUSABLE` — she is a child of the city and would otherwise inherit
##   the exemption, and walk on behind the screen — and then **stands aside**, which takes
##   her out of the `player` group and with it every way the world can touch her. See
##   `Stroller.stand_aside()`.
##
## The HUD, the screen-edge badge, the developer readout and the frame graph all come off, because
## every one of them is a statement about a player who is not there
## (`DebugReadout.open_the_title()`, which keeps the graph's ring).
##
## **Re-asks `_apply_orientation()` right here, as a safeguard.** In the running game it finds
## nothing to change: `_ready()` asked a moment earlier in the same uninterrupted stretch, with no
## frame between the two calls, and the web build re-reads the window's size only between frames.
## It keeps the title from depending on that: whatever reaches this screen, the title is turned to
## the window's current answer before it is drawn, rather than a frame later through `_process()`'s
## poll. Idempotent and cheap (see `_apply_orientation()`'s own doc).
##
## **Behind the escape's title nothing runs**: a resumed escape opens here over a section already
## built, and the section's world stays paused with her standing in it until its brief is
## dismissed — the city playing on with nobody in it is a day's front door, not a section's.
func _open_the_title() -> void:
	# The title says "again" over a run that ended on this boot.
	var again := _flow.mode() == RunFlow.Mode.ENDING or _flow.mode() == RunFlow.Mode.EPILOGUE
	_flow.open_title()
	# Guarded the same shape `_on_title_start()`'s own final line already is, and for the same
	# reason: a test may drive this function on a script-only `main` with no tree behind it. Never
	# false in the running game, where this only ever fires on a real `main` already in the tree.
	if is_inside_tree():
		get_tree().paused = true
	_apply_orientation()
	if _flow.spec().section_kind() == DaySpec.Section.NONE:
		_city.process_mode = Node.PROCESS_MODE_ALWAYS
		_player.process_mode = Node.PROCESS_MODE_PAUSABLE
		_player.stand_aside()
	_hold_the_hud_back()
	if _readout:
		_readout.open_the_title()
		_readout.stand_ready()
	_title.open(again, _resume.is_empty(), not _resume.is_empty())

## The title screen has been pressed, which is also the start: hand the city back to the day it
## belongs to.
##
## `mode` is the player's own answer to the controls question — a press on one of `TitleScreen`'s
## two `Symbol.JOYSTICK` buttons or its `Symbol.TAP` one, or `Mode.TAP` when a key began the run
## instead — and `side` is which half a joystick button chose to steer from. Both are handed
## straight to `_touch_controls.set_mode()`, which overrides whatever `_add_touch_controls()` set
## from `config.controls_word()` at boot — see that function's own doc for why a rig that never
## reaches this screen keeps that earlier answer instead. `by_key` says a key began the run, which
## reaches the counter alone: the controls a key player gets are still `mode`'s.
##
## Guarded with `is_inside_tree()` the same way `_process()` already guards `get_window()`: false
## for a script-only instance a test drives straight through this function with no tree behind it
## at all — `get_tree()` itself logs an engine-level error when called off-tree,
## which `is_inside_tree()` never does, so this is the check to make rather than a null check on
## `get_tree()`'s own return. Never false in the running game, where this only ever fires on a real
## `main` already in the tree.
##
## **With no resume, this is also the moment she starts playing** — `_begin_the_day()` runs
## at once, or, on a day that opens on a shot, under the morning fade's black
## (`_fade_from_the_title_to_the_park()`): day 1 opens on the opening shot (`_play_the_opening_shot()`) and it is the shot's end
## that engages the day. **With a resume, it is not**: `_show_the_resume_gate()` opens instead, and
## it is *that* screen's own continue that reaches `_begin_the_day()`, through
## `_on_summary_continued()` with the flow in `RunFlow.Mode.BRIEF`, so a resumed day 1 plays the
## shot behind its brief.
func _on_title_start(mode: ControlsMode.Mode, by_key := false,
		side := ControlsMode.Side.LEFT) -> void:
	# The title stays up, going to black, for the fade's first phase: a second press in it is no
	# second start.
	if is_instance_valid(_morning_fade):
		return
	# Which control scheme was picked, or that a key began the run: the HUD rewords its walking
	# lesson by it and the page counts it.
	EventBus.controls_chosen.emit(mode == ControlsMode.Mode.JOYSTICK, by_key)
	_touch_controls.set_mode(mode, side)
	_sitting.keep_controls_word(ControlsMode.word_for(mode, side))
	if _readout:
		_readout.close_the_title()
	# A new game's mode is the title's Hard Mode checkbox, read as the title is dismissed — the
	# checkbox shows only for a new game (`_open_the_title()`), and a resumed run keeps the mode
	# its save carries.
	if _resume.is_empty():
		_run.calendar().choose_mode(_title.hard_mode_checked())
		EventBus.run_mode_chosen.emit(_run.calendar().in_hard_mode(), _run.header().day())
	if not _resume.is_empty():
		_title.close()
		_show_the_resume_gate()
		return
	if _the_opening_shot_route() != null:
		_fade_from_the_title_to_the_park()
		return
	_title.close()
	_begin_the_day()

## **The morning fade from the title to day 1's opening shot** (`MorningFade`): the title goes to
## black, and under the black the title is closed and the shot put up (`_begin_the_day()`), so the
## park's first frame is whole before it shows, and then the park comes up from black through
## morning colours to its normal colours as the pan begins. A skip of the shot ends the fade on the
## normal picture. **To take it out**, `_on_title_start()` closes the title and calls
## `_begin_the_day()` itself, and `MorningFade` and `MorningFadeClock` go.
func _fade_from_the_title_to_the_park() -> void:
	var fade := MorningFade.new(MorningFadeClock.new())
	_morning_fade = fade
	add_child(fade)
	fade.went_black.connect(_on_the_title_has_faded.bind(fade))

## The title has gone to black: it is closed, and the shot begins behind the cover, which the fade
## then lifts.
func _on_the_title_has_faded(fade: MorningFade) -> void:
	_title.close()
	_begin_the_day()
	if _opening_shot:
		fade.watch(_opening_shot)
	_morning_fade = null

## Hands her the day the title or the resumed day's brief let through: day 1 opens on its opening
## shot, whose end engages the day (`_on_opening_shot_finished()`), any other day that starts at her
## door opens it first (`_open_her_door_for_the_day()`), and the rest (an escape section, a city with
## no door) engages at once. Asked after a gate: the title's press, or a brief's continue (an escape
## section's, and its retry's, reach it too). Only day 1 opens on a shot (`DaySpec.opens_on_a_shot()`),
## so the shot is never a section's, nor day 2's; the next day after a day's end goes on through
## `RunFlow.Step.NEXT_DAY`, which opens her door the same way, and a checkpoint's boot opens it itself.
func _begin_the_day() -> void:
	_the_first_start_is_over()
	var shot_route := _the_opening_shot_route()
	if shot_route != null:
		_play_the_opening_shot(shot_route)
	elif not _open_her_door_for_the_day():
		_engage_the_day()

## **The one place the start's line goes** (`StartTimes`), for every way the page's first start can
## end: play asked for (`_begin_the_day()`, ahead of the shot or her door), her walk begun with no
## press before it (`_hand_the_streets_her()`), any leaving by a scene reload (`_reload_the_scene()`:
## the held restart, the ending's continue and every other) and the walking trial's taking of the game
## (`_hand_over_to_the_walking_trial()`). A later boot of the page takes no figures, so it has no line
## to put away.
func _the_first_start_is_over() -> void:
	if _start_times:
		_start_times.the_first_start_is_over()

## The tutorial route day 1's opening shot follows, or null when there is no shot: a day that does
## not open on one, a city with no route, a start the developer's `--spawn` has put away from her door, which the
## shot ends at. The title's press asks it before the choice of
## controls is announced, and it holds on a resumed
## day 1 too, since a resumed day starts at her door at dawn as a fresh one does.
func _the_opening_shot_route() -> TutorialRoute:
	if not _flow.spec().opens_on_a_shot() or not _stands_at_her_door():
		return null
	return _city.streets().tutorial_route() if _city and _city.streets() else null

## **Day 1's opening shot** (`OpeningShot`): the
## view cuts to the tutorial park and comes back along `route` to her door, which opens for her to
## step out as she is handed to the day and shuts behind her. The crowd's box follows its camera, the streets it
## comes to get their people before they are in view (`Crowd.seat_walkers_for_the_shot()`), cars
## are seated to be in view all along the pan (`Crowd.seat_cars_for_the_shot()`), and
## the picture the shot ends on, with the ground a car could drive to it from before the hand-over, is held for new cars
## from the first frame, in that order (the box measures what is out of sight from where it stands,
## so held before it moves the cars at her door would still be in sight), so none is near her door
## when the view comes back and none stands in it from when it comes into view
## (`Crowd.hold_new_cars_in()`); the whole city's hold takes over at the hand-over
## (`_on_opening_shot_finished()`, then the car-free start's own). What the day has on the way stands in the
## picture as the camera passes, for show, and the day is not touched by it (`EventManager.show_along()`). A
## fresh run's shot is put up under the morning fade (`_fade_from_the_title_to_the_park()`). The walking line
## said at the title's choice waits whole behind the shot: no HUD line's clock runs while the tree is paused.
## The door's sequence is not the shot's own (`DoorOpening`, `City.home_door()`, the swing and its pictures):
## every day's door is opened through it, and the shot only ends in it.
## **A resumed shot differs from a fresh one in one way**: the flow is already `WALKING` while it
## runs, so the events around her door are not restocked until she steps in.
func _play_the_opening_shot(route: TutorialRoute) -> void:
	# The day waits for the shot's end: the title leaves the tree paused, and a resumed day's brief
	# unpauses it as it is dismissed (`SummaryScreen.dismiss()`), so it is stopped again here.
	get_tree().paused = true
	print("[Main] opening shot begun")
	var line := OpeningShot.line_for(route, _lattice)
	var crowd := _crowd_now()
	var shot := OpeningShot.new()
	shot.name = "OpeningShot"
	_opening_shot = shot
	add_child(shot)
	shot.cut_short.connect(_on_the_shot_is_cut_to_her_door)
	shot.finished.connect(_on_opening_shot_finished.bind(shot))
	shot.finished.connect(shot.queue_free)
	# Her camera rests where play begins and she waits inside (`DoorStepOut.wait_behind()`), so the shot ends on the
	# picture she walks out into, and nothing in it moves but her.
	_have_her_wait_inside()
	# The rest is counted from the picture's being whole, so a shot put up under the fade's black waits for it.
	shot.begin(_player.camera(), line, _the_door_opening(),
			MorningFadeClock.IN_SECONDS if is_instance_valid(_morning_fade) else 0.0)
	# The park's ground and buildings are prepared before its first frame draws, over what the
	# shot's camera shows (turned and clamped as it is), as the day's start does round her.
	_city.prepare_scenery_in(CameraView.shown_by(shot.camera(), get_viewport_rect().size))
	# What the day has on the way stands there as the camera passes, the park's squirrels from the first
	# frame, until the hand-over (`_on_opening_shot_finished()`): her own distance leaves it out of the world.
	# Before the crowd's people and cars are put down, so that none is put on the ground it takes.
	var events := _event_source()
	if events:
		events.show_along(line, shot.camera_point_in)
	if crowd:
		# The box is on the park first, so the cars left at her door are out of sight, and the hold of
		# her view's patch parks them at once rather than leaving them to drive on, unseen, in a box
		# that has left them. Every other car drives the pan.
		crowd.use_focus(shot.focus())
		_keep_the_crowd_off_her_doorstep()
		var walkers := RandomNumberGenerator.new()
		walkers.seed = hash("opening_shot_walkers:%d" % _city.map().city_seed())
		crowd.seat_walkers_for_the_shot(walkers)
		var picture := CameraView.shown_by(_player.camera(), get_viewport_rect().size)
		var pan_cars := RandomNumberGenerator.new()
		pan_cars.seed = hash("opening_shot_cars:%d" % _city.map().city_seed())
		crowd.seat_cars_for_the_shot(shot.way_past_the_cars(picture), pan_cars)
		shot.car_patch_changed.connect(crowd.hold_new_cars_in)
		shot.keep_cars_off(picture)

## A press cut the shot to her door from somewhere on the way: everything that picture needs is put there with
## the cut, which hides it. The cars in it go, the crowd's box, which goes with the shot's camera, has its
## people on her street, and her ground and buildings are prepared before it is drawn: the way back had left the
## scenery to the view it moved through, which a frame drawn first would show black.
func _on_the_shot_is_cut_to_her_door() -> void:
	var events := _event_source()
	if events:
		events.show_no_more()
	var picture := CameraView.shown_by(_opening_shot.camera(), get_viewport_rect().size)
	var crowd := _crowd_now()
	if crowd:
		crowd.park_cars_in(picture)
		crowd.place_the_walkers_anew()
	_city.prepare_scenery_in(picture)

## The shot ran out or was skipped: her own camera has the view back, showing what the shot's last frame
## showed, and play begins, which hands her to the crowd (`StrollerFocus` replaces the shot's focus). The shot is
## then done and freed.
func _on_opening_shot_finished(shot: OpeningShot) -> void:
	if _opening_shot == shot:
		_opening_shot = null
	var events := _event_source()
	if events:
		# What stood for the shot alone goes, all of it out of the view that is hers again; what stands
		# round her door is the day's own and stays.
		events.show_no_more()
	_player.camera().reset_smoothing()
	# The whole city's hold takes over the patch's before play begins: the cars out of sight are
	# parked, the ones in view drive on and leave, and none comes in, as the car-free start holds
	# them from here (`CarFreeStart`).
	var crowd := _crowd_now()
	if crowd:
		# The pan's own cars go with the shot, the ones just off her screen too: left in sight (the
		# crowd's radius reaches past the screen) they would drive into her first picture.
		crowd.let_go_of_the_shot_cars()
		crowd.hold_new_cars()
		crowd.let_go_of_the_shot_walkers()
	_engage_the_day()
	_pause_if_the_window_was_left_while_waiting()

## Whether day 1's opening shot is running.
func _in_the_opening_shot() -> bool:
	return is_instance_valid(_opening_shot) and _opening_shot.is_running()

## The window lost focus while the shot ran or her door held the start of the day: the pause it would
## have opened opens now that play has begun, as it does for a day whose window is left.
func _pause_if_the_window_was_left_while_waiting() -> void:
	if _focus_lost_in_the_shot:
		_focus_lost_in_the_shot = false
		_pause_on_focus_lost()

## What pressing start on the title leads to when a save was resumed — the day brief showing what
## the load already paid for, or the ending directly when the load itself spent the run's last
## nerve, the same screen and the same `_on_summary_continued()` path any other run-ending reaches.
## Split out of `_on_title_start()` so a test can drive the outcome directly against a bare
## `_summary`, without paying for the whole boot this is normally reached from.
##
## Writes nothing itself: `_ready()`'s own write right after `_start()` — `false`, made before
## the title was ever shown — already has the load's own charge on disk, for a resumed run, so a
## kill at any instant between here and the day brief's own continue finds exactly what this
## screen is showing, never a second charge and never a free one.
func _show_the_resume_gate() -> void:
	if _run.header().ending() != GameEnums.Ending.NONE:
		# The last nerve the load itself spent, in hard mode — same ending, same screen, as a hard
		# run that reaches zero nerves any other way. `RunCalendar.finish_day()` set the
		# ending in `_ready()`, so nothing downstream can write a save naming this run again.
		_flow.show_ending()
		_summary.show_summary(SummaryModel.ending(_run, _run.header().ending()), _flow.mode())
		return
	_flow.open_brief()
	# The second of the two moments a page may load in, open for as long as the brief is up and
	# shut again by the continue that dismisses it (`_on_summary_continued()`): the boot holds every
	# group an ordinary day draws, and a page only this day draws loads behind this screen.
	_sitting.atlas().open_loading_window(AtlasLibrary.MOMENT_DAY_BRIEF)
	_hold_the_days_own_pages()
	_summary.show_summary(SummaryModel.brief_for(_run, _resume_gate_note(), _flow.spec().title()),
			_flow.mode())

## The day brief's one line about what opening the save cost: nothing, a nerve and the same dawn,
## or — a normal run's last nerve — the checkpoint `RunCalendar.finish_day()` already
## went back to, whose day `run.header().day()` now holds.
func _resume_gate_note() -> String:
	if not _resume.get("day_under_way", false):
		return ""
	if _resume_went_back:
		return Texts.RESUMED_LAST_NERVE % _run.header().day()
	return Texts.RESUMED_DAY_LOST

## Hands the day already built and paused behind a gate — the title, on a fresh or a resumed run
## the load left with nothing charged, or the day brief the load put on top of it — over to the
## player: the moment she is actually playing it, which is also the moment the save has to say so,
## immediately rather than leaving the next write to whichever of the day's own two other moments
## (a resumed run's own dawn write in `_ready()`, or the day's own end) happens to come next.
## Called from `_begin_the_day()`, which the title's press (no resume) and the continue of a brief
## (`RunFlow.Mode.BRIEF`, the day brief's, a section's included) reach, and from
## `_on_opening_shot_finished()`, the way in when day 1's shot stood in front of the day; the
## checkpoint's boot calls it directly. Those are the places a gate she has not yet dismissed stands
## between a built day and the day she is actually walking.
##
## **A section of the escape is said by name every time it is engaged**, a first entry, a retry and
## a resumed entry alike — the line its brief carries where "Day N" stands (`DaySpec.title()`), said
## as she begins to walk it: the title is the walk's first line. *(2026-09-20, the player, on the escape generally: "the escape shouldn't
## behave any different than the rest of the game".)* And it is not saved as under way
## (`DaySpec.is_saved_as_under_way()`): its brief is its checkpoint. Starting its walk still writes the
## save, with `section_under_way` and no nerve charged, so that a reload in the middle of the walk is
## known to have lost its stretch of the run's total time (`RunFacts.total_time_is_short()`).
func _engage_the_day() -> void:
	_flow.engage()
	_everybody_pauses_with_the_game_again()
	_player.step_back_in()
	# Where she stands above her doorstep the ground is given back here, before anything of the day asks for a way
	# to her home, which leads over it.
	if _doorstep_hold:
		_doorstep_hold.watch_her(_player.global_position)
	_hand_the_streets_her()
	if _city:
		_pauses_with_the_game(_city)
	_hud.visible = true
	_edge_layer.visible = true
	_arrival.come_in()
	if _readout:
		_readout.show_for_the_walk()
	if is_inside_tree():
		get_tree().paused = false
	# The pause button shows with the HUD, in the same frame, wherever in the frame the tree was
	# unpaused: a press that ends the opening shot can land after the controls' own step has run.
	if _touch_controls:
		_touch_controls.match_the_pause()
		_touch_controls.walk_with_the_held_finger()
	if _flow.spec().title() != "":
		_hud.say_once(_flow.spec().title())
	if _flow.spec().is_saved_as_under_way():
		_save_now(true)
	elif _flow.spec().section_kind() != DaySpec.Section.NONE:
		_save_now(false, true)

## The day has not begun: the HUD, the pause button and the readout stand transparent until it does
## (`SoftArrival`). The HUD and the readout are drawn all the same, so that the day's first frame draws no text for
## the first time (the pause button is hidden while the tree is paused and is first drawn as play begins); the
## badges at the screen's edge are off.
func _hold_the_hud_back() -> void:
	_hud.visible = true
	_arrival.hold_back()
	_edge_layer.visible = false

## **Her door opens as a day that starts at it begins, and she steps out of it** (`DoorOpening`;
## inbox #2153 in misty-llama: "no, the door opening should happen every day."): she waits inside
## with the view on the spot play begins on, the game waits, the door opens and stands open for
## `DoorOpening.OPEN_SECONDS`, she walks out of it, it shuts once nothing of her is drawn over it, and once she is where
## play begins the day begins
## (`_on_she_steps_out_of_her_door()`). Day 1's opening shot ends in the
## same sequence (`OpeningShot`), so this is every other start at her door: the next day after a
## day's end, a resumed day's brief continued, a checkpoint carried on. **True when it took the start**,
## and the day is engaged when she steps out; false leaves it to the caller, for a start that is not
## at her door (the escape's two sections, an authored scene, the developer's `--spawn`).
func _open_her_door_for_the_day() -> bool:
	if not is_inside_tree() or _flow.plays_an_authored_scene() \
			or _flow.spec().start_point() != DaySpec.Start.DOORSTEP or not _stands_at_her_door():
		return false
	var opening := _the_door_opening()
	# The day waits behind the door as it waits behind day 1's shot: the day's clock and the resistance
	# are paused with the tree, and the city runs on (cars, walkers, pigeons) as it does behind the
	# title. She is out of the world and out of the picture (`Stroller.stand_aside()`).
	# `_engage_the_day()` makes the city pause with the game again.
	_city.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_hold_the_hud_back()
	_have_her_wait_inside()
	_keep_the_crowd_off_her_doorstep()
	if not opening.stepped_out.is_connected(_on_she_steps_out_of_her_door):
		opening.stepped_out.connect(_on_she_steps_out_of_her_door, CONNECT_ONE_SHOT)
	opening.begin()
	return true

## Her street door's sequence, made when first needed from the city's own door, and kept running
## while the tree is paused: its open beat runs behind the day's pause, and a pause that opens as she
## steps out does not hold the door open behind her. Null when the city has no door to open.
func _the_door_opening() -> DoorOpening:
	if _door_opening == null:
		_door_opening = DoorOpening.new()
		_door_opening.name = "DoorOpening"
		add_child(_door_opening)
		_door_opening.use_the_door(_city.home_door())
		_door_opening.use_the_walk(_step_out)
		_door_opening.use_her(_player)
		_door_opening.process_mode = Node.PROCESS_MODE_ALWAYS
	return _door_opening

## **She waits inside her home for her door to open** (`DoorStepOut.wait_behind()`), out of the world, her view at
## rest on the spot she will walk to: on a day that walks a tutorial route (days 1 and 2,
## `DaySpec.walks_the_tutorial()`) the sidewalk, facing the way the route goes, and on every other day the
## spot before her door the day was planned from, facing south. She and her walk run while the tree is
## paused, and the baby, who is a child of hers, does not, so that no meter moves before the day does.
func _have_her_wait_inside() -> void:
	var map := _city.map()
	var to := map.stepping_out_position()
	var facing := Vector2.DOWN
	var route: TutorialRoute = _city.streets().tutorial_route() \
			if _flow.spec().walks_the_tutorial() and _city.streets() else null
	if route != null:
		to.y = map.doorstep_world_position().y
		facing = route.facing_from(map.doorstep_world_position())
	_the_door_opening()
	if _touch_controls:
		_touch_controls.wait_at_her_door()
	_player.stand_aside()
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_baby.process_mode = Node.PROCESS_MODE_PAUSABLE
	_step_out.process_mode = Node.PROCESS_MODE_ALWAYS
	_city_simulation.get_ready_for_her()
	_step_out.wait_behind(_player, _city.home_door().doorway(), to, facing)

## The day begins: a real pause stops her, her baby and a walk out of her door again.
func _everybody_pauses_with_the_game_again() -> void:
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_baby.process_mode = Node.PROCESS_MODE_INHERIT
	if _step_out:
		_step_out.process_mode = Node.PROCESS_MODE_PAUSABLE

## Nobody walks where she comes out, nor into her while she stands there: the crowd goes round the sidewalk below
## her door until she has walked off it (`DoorstepHold`, told of her as play begins and by every tick of it).
func _keep_the_crowd_off_her_doorstep() -> void:
	if _doorstep_hold:
		_doorstep_hold.give_back()
	_doorstep_hold = DoorstepHold.new(_city.map(), _city.map().doorstep_tiles())

## She has walked out of her door and stands where play begins: the day begins.
func _on_she_steps_out_of_her_door() -> void:
	_engage_the_day()
	_pause_if_the_window_was_left_while_waiting()

## Whether she stands where her door puts her at the start of a day (`CityMap.stepping_out_position()`),
## and not elsewhere, where the developer's `--spawn` has started her. What the walk out of her door
## and the door's opening are both asked for.
func _stands_at_her_door() -> bool:
	return _city != null and _city.home_door() != null \
			and _player.global_position.distance_to(_city.map().stepping_out_position()) <= 1.0

## **The game walks her down from her door in the running day, for a start that has no door sequence** (a rig's), on a day that walks a tutorial route (days 1 and 2,
## `DaySpec.walks_the_tutorial()`) when she stands where her door puts her
## (`CityMap.stepping_out_position()`; the developer's `--spawn` starts her elsewhere and she is
## left there): down onto the sidewalk, turned to the way the route goes, before the first press is
## hers (`DoorStepOut`). **Asked at `RunFlow.day_planned`, the one point every start of such a day
## passes** (the title's press, a brief's continue, the opening shot, a summary's continue into day 2, a
## lost day's retry, a rig's boot): the walk is led under whatever gate has the tree paused and goes on
## when the tree is let go. Every other day she stands facing south, as she appeared.
func _step_her_out_of_the_door() -> void:
	if not _flow.spec().walks_the_tutorial() or _city == null or _step_out == null:
		return
	var route: TutorialRoute = _city.streets().tutorial_route() if _city.streets() else null
	if route == null:
		return
	if not _stands_at_her_door():
		return
	var map := _city.map()
	var doorstep := map.doorstep_world_position()
	_step_out.begin(_player, doorstep.y, route.facing_from(doorstep))

## The screen-edge half of the danger vocabulary, in its own layer.
##
## Built here rather than inside the HUD scene because it has to ask the world where things are
## every frame, and the HUD's rule is that it listens to `EventBus` and holds no reference to
## the world. Bending that for one indicator would cost more than the node does.
##
## **One badge for every world.** It reads `_event_source()`, which is the building's events in the
## escape's first section and a `City`'s everywhere else, so
## a second call — the escape walking out of the service door — points the same badge at the city
## rather than building a second layer over the first.
func _add_danger_edge() -> void:
	if _edge:
		_edge.setup(_event_source(), _player)
		return
	var layer := CanvasLayer.new()
	layer.name = "DangerEdge"
	_edge_layer = layer
	_edge = DangerEdge.new()
	_edge.use_frame_timing(_sitting.kept_frame_timing())
	_edge.use_atlas(_sitting.atlas())
	_edge.name = "Edge"
	# Pinned to the fixed design box rather than full-rect, so this layer's own rotation (applied
	# in `_apply_orientation()`) has a stationary 1280x720 footprint to rotate — see
	# `ScreenOrientation.pin_to_design_box()`.
	ScreenOrientation.pin_to_design_box(_edge)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.setup(_event_source(), _player)
	layer.add_child(_edge)
	add_child(layer)

## What is charging the meter right now, drawn in world space rather than in a `CanvasLayer` —
## unlike `DangerEdge`, this cue is a picture of the ground itself, not screen furniture laid over
## it, so it has to sit where the ground does and move with the same camera.
##
## It draws on the halo layer (`DrawLayer.Layer.HALO`): over the ground and under the entities, the
## y-sorted layer the player, the crowd and every event live on — under everything the cue is
## required to be under, none of which can ever read as lit from beneath. It is under the
## buildings as well, which stand among the entities: a wall hides the part of a glow behind it, as
## it hides the part of the thing that casts it.
## `_pauses_with_the_game()` is the same reasoning `_city` gets: while the tree is paused nothing
## it reads is moving either, so freezing alongside the world it draws needs no case of its own.
##
## Called once per world the same way `_add_danger_edge()` is: in the escape's building it reads
## the building's events and no crowd, and walking out of the service door points it at the city.
func _add_excitement_halo() -> void:
	if _halo:
		_halo.setup(_excitement_now(), _player, _baby)
		return
	_halo = ExcitementHalo.new()
	_halo.use_frame_timing(_sitting.kept_frame_timing())
	_halo.name = "ExcitementHalo"
	DrawLayer.draw_on(_halo, DrawLayer.Layer.HALO)
	_halo.setup(_excitement_now(), _player, _baby)
	add_child(_halo)
	_pauses_with_the_game(_halo)

## What the badge, the halo, the debug view, the readout and the loss's cause read the world's events
## from: the building's while the escape's first section is the only world there is, and a `City`'s
## once there is a city — a day's, or the escape's second section, which the building never comes
## back after. Each is an `EventManager`.
func _event_source() -> EventManager:
	if _city_simulation:
		return _city_simulation.events()
	return _building_simulation.events() if _building_simulation else null

## The crowd, or null in the escape's building, which has nobody in it but its events.
func _crowd_now() -> Crowd:
	return _city_simulation.crowd() if _city_simulation else null

## What the halo reads the world's charges from (`WorldSimulation.excitement_sources()`, the sets
## the world answers the baby from): the city's events and crowd once there is a city, and the
## building's events alone before.
func _excitement_now() -> Array[ExcitementSources]:
	if _city_simulation:
		return _city_simulation.excitement_sources()
	if _building_simulation:
		return _building_simulation.excitement_sources()
	var none: Array[ExcitementSources] = []
	return none

## The world whose subtree holds the bodies the debug view's bounding boxes trace.
func _world_now() -> Node2D:
	if _city:
		return _city
	return _interior

## A plain camera made current before the boot's own player exists, so the two frames
## `_warm_the_canvas_shaders()` awaits below draw `ground` — where she is put down, just below her door, in `_ready()`'s case —
## rather than the world's default identity transform, whose origin sits at the top-left of
## whatever is in the tree under it.
##
## **Turned the way the window wants before it enters the tree**, through the same
## `_apply_orientation()` her own camera is later turned by, because the frames it shows are the
## ones a phone sees first. *(PLAYTEST-140: "when you lose with game over the title screen is
## sideways"; PLAYTEST-144's still after a held restart, "This is the screen when resetting".)*
## The root window outlives a scene reload, and with it the `content_scale_size` the previous
## boot left: after a restart on a portrait phone the new boot already presents in the rotated
## 720x1280 box, so an unturned camera here draws the city upright in it, filling the screen the
## wrong way up — and that frame stays on screen through the rest of `_ready()`, `_start()`
## included, until the title is drawn. On a first boot the window still has the project's
## 1280x720 box, which the same call swaps before the first frame.
##
## **Retiring it is what hands the viewport's current camera to the player's own**
## (`CameraHandover.retire()`): the stroller's own `Camera2D` (`scenes/player/stroller.tscn`),
## sitting dormant since it entered the tree while this one was already current, is the only other
## camera the boot ever has in the tree by then. `_retire_the_boot_camera()` is that hand-over, and
## forgets this one for `_apply_orientation()` too.
func _new_boot_camera(ground: Vector2) -> Camera2D:
	var camera := Camera2D.new()
	camera.name = "BootCamera"
	camera.global_position = ground
	# The stroller's own play zoom (`scenes/player/stroller.tscn`), so the warm-up frames read at
	# the scale the title screen and the day itself will.
	camera.zoom = Vector2(2, 2)
	# Matches the stroller's own `Camera2D` (`process_callback = 0` in the scene) rather than the
	# default idle callback — see the **godot** skill's "A paused `Camera2D` with smoothing on
	# never arrives": with physics interpolation on project-wide, the default leaves the engine to
	# override this itself and warn about it once a run.
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_boot_camera = camera
	_apply_orientation()
	add_child(camera)
	_pauses_with_the_game(camera)
	camera.make_current()
	return camera

## Retires the boot camera once her own stands where it stood, handing her camera the view
## (`CameraHandover`, and `_new_boot_camera()` for why hers is the one), and forgets it, so
## `_apply_orientation()` stops turning a camera that is gone.
func _retire_the_boot_camera() -> void:
	CameraHandover.retire(_boot_camera)
	_boot_camera = null
	if _player:
		var camera: Camera2D = _player.get_node("Camera2D")
		# A dormant camera has no current target in movie mode. Read the placed transform
		# before resetting smoothing, then publish that center before the first drawn frame.
		camera.force_update_scroll()
		camera.reset_smoothing()
		camera.force_update_scroll()

## Holds the pages that only the run's day draws (`ResistanceHappenings.pages_of()`) and lets go of those of
## another day, and the garbage's (`TrashKit.is_out_on()`), inside the loading window that is open: the boot's, a resumed day's brief's, or the one at the
## end of the day before. The table of the officers' hands is read with their page and handed to the resistance,
## so the touch that sends for them reads nothing.
func _hold_the_days_own_pages() -> void:
	var atlas := _sitting.atlas()
	var today := ResistanceHappenings.pages_of(_run.header().day())
	for group in ResistanceHappenings.every_days_pages():
		if group in today:
			atlas.hold_for_the_process(group)
		else:
			atlas.stop_holding(group)
	if TrashKit.is_out_on(_run.header().day()):
		atlas.hold_for_the_process(TrashKit.ATLAS_GROUP)
	else:
		atlas.stop_holding(TrashKit.ATLAS_GROUP)
	if CarriedPoles.ATLAS_GROUP in today and _hand_places == null:
		_hand_places = HandPlaces.new()
	if _resistance:
		_resistance.use_hand_places(_hand_places)

## Takes every baked page this boot will ever need, inside a named loading window, and holds it
## for the life of the process. *(PLAYTEST-109: "we cannot start loading something in the frame we
## need it. UI elements should always be there.")*
##
## **A page loads here or in a day brief and nowhere else.** `AtlasLibrary.acquire()` is a
## blocking `load()` in whatever frame calls it, so the window is what turns "before the player
## can see a frame" from a convention into a rule: everything the consumers do afterwards is a
## reference count on a page that is already resident, and an `acquire()` that still has to read
## from disk names itself `OUTSIDE` in the run log and raises an engine error the test gate is red
## for.
##
## **The parent is known by now on every path**, which is why it is taken here rather than in a
## first day brief: `RunState.start_run()` rolls it (`_ready()`, a few lines above the call) and
## a resumed run reads it off the save in the same place, both before the city is built. They have
## one page pushing the stroller and one `carrying` the baby, which the escape alone draws, and the boot holds the one it
## draws. The three other pages a parent has are dropped rather than left held, because the held restart
## (`_restart_run()`) and the escape reload the scene into the same process, and without this it would hold two.
func _hold_every_page_a_day_draws(moment: StringName, also: Array[StringName], carrying: bool) -> void:
	var elapsed := Time.get_ticks_msec()
	var atlas := _sitting.atlas()
	atlas.claim_the_loading_moments(moment)
	for group in RESIDENT_GROUPS:
		atlas.hold_for_the_process(group)
	for group in also:
		atlas.hold_for_the_process(group)
	var parent := Stroller.parent_atlas(_run.header().parent_is_father(), carrying)
	for page in Stroller.every_parent_atlas():
		if page != parent:
			atlas.stop_holding(page)
	atlas.hold_for_the_process(parent)
	_hold_the_days_own_pages()
	atlas.close_loading_window()
	# Beside "city generated in N ms" for the same reason that one is printed: a reader working
	# out where a boot went belongs next to the other numbers.
	# The resident pages, what this boot takes on top, the run's parent and the day's own.
	var pages := RESIDENT_GROUPS.size() + also.size() + 1 \
			+ ResistanceHappenings.pages_of(_run.header().day()).size() \
			+ int(TrashKit.is_out_on(_run.header().day()))
	print("[Main] %d atlas pages held from %s in %d ms"
			% [pages, moment, Time.get_ticks_msec() - elapsed])

## Hands the loading moments back, so a scene reload — the held restart — boots into a fresh
## claim rather than into this instance's closed window. The residency itself is deliberately not
## given back: the library is the sitting's, which outlives the reload, and the reloaded boot wants
## exactly the same pages, so giving them up here would be a reload of every one of them, which is
## the thing the residency exists to prevent.
func _exit_tree() -> void:
	if _sitting:
		_sitting.atlas().release_the_loading_moments()

## Gets the Compatibility renderer to compile the halo, harbor and lost-day grey shader programs
## before their first real drawings. **Godot 4.7 has no precompile call for this renderer** — `RenderingServer`'s own
## pipeline cache is a Forward+/Mobile (RenderingDevice) feature, and the engine's own proposal
## tracker still carries "Add shader precompilation to the Compatibility rendering method" as an
## open request — so the only lever left is a real draw call. Throwaway `Node2D`s draw the
## halo material, the lost-day grey, the doorway she comes out through, the colors of a picture held by number
## (`AtlasLibrary.warm_material()`, the burst water main's) and a lit street lamp's two (`LampShine.warm_materials()`, which every lamp shares), then
## are freed after the frame reaches the renderer. Their shader outputs are
## transparent (all but the halo's and the grey's draw a transparent colour), so the boot
## cannot flash any probe even though all sit inside the visible canvas. The harbor's water's shaders and the blend
## it is laid with (`HarborWater.warm_materials()`) write their own opacity whatever they are drawn in, so they draw into a
## small viewport of their own, which nothing shows.
##
## **At `ground`, not off in the distance.** A canvas item outside the camera's visible rect is
## culled before it reaches the renderer — see M139, "one atlas for the crowd", on why an
## off-screen `CrowdAgent` costs nothing per frame — and a culled draw would compile nothing,
## defeating the whole pass. `ground` is the boot camera's own `global_position` (see
## `_new_boot_camera()`, made current by both boot paths before this is ever called), so probes
## placed there sit exactly at that camera's own screen centre — on screen
## regardless of zoom or viewport size. Fully transparent (`halo_colour`'s instance uniform
## default, never set here) makes it imperceptible regardless: the GLSL program compiles from the
## material and the draw call alone, never from the pixels it happens to write.
##
## **Two awaits, not one.** `SceneTree.process_frame` fires *before* the frame it names is drawn —
## `DaySummary._acknowledge_and_continue()` confirms this directly against `RenderingServer`'s own
## `frame_pre_draw`/`frame_post_draw` — so a single await would free the probe before its queued
## draw ever reached the renderer, and the shader would still compile late, on the first real halo.
func _warm_the_canvas_shaders(ground: Vector2) -> void:
	var halo_probe := Node2D.new()
	halo_probe.name = "HaloWarm"
	halo_probe.global_position = ground
	halo_probe.material = EntityHalo.shared_material()
	halo_probe.draw.connect(func() -> void:
		halo_probe.draw_rect(Rect2(Vector2.ZERO, Vector2.ONE), Color.WHITE))
	add_child(halo_probe)
	_pauses_with_the_game(halo_probe)
	halo_probe.queue_redraw()

	var water_probe := SubViewport.new()
	water_probe.name = "WaterWarm"
	water_probe.size = Vector2i(2, 2)
	water_probe.gui_disable_input = true
	water_probe.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for drawing in HarborWater.warm_materials():
		var cover := ColorRect.new()
		cover.size = Vector2(water_probe.size)
		cover.material = drawing
		water_probe.add_child(cover)
	add_child(water_probe)
	_pauses_with_the_game(water_probe)

	# The grey a lost day's beat reads the screen with: it draws the pixel under it as it is.
	var grey_probe := Node2D.new()
	grey_probe.name = "GreyWarm"
	grey_probe.global_position = ground
	grey_probe.material = LossDrain.warm_material()
	grey_probe.draw.connect(func() -> void:
		grey_probe.draw_rect(Rect2(Vector2.ZERO, Vector2.ONE), Color.WHITE))
	add_child(grey_probe)
	_pauses_with_the_game(grey_probe)
	grey_probe.queue_redraw()

	var lamp_probes: Array[Node2D] = []
	# The lamps' lights, the doorway she comes out of her home through, and the colors of a picture held by number.
	var shone: Array[Material] = [Stroller.doorway_material(), AtlasLibrary.warm_material()]
	shone.append_array(LampShine.warm_materials())
	for shining in shone:
		var lamp_probe := Node2D.new()
		lamp_probe.name = "LampWarm%d" % lamp_probes.size()
		lamp_probe.global_position = ground
		lamp_probe.material = shining
		lamp_probe.draw.connect(func() -> void:
			lamp_probe.draw_rect(Rect2(Vector2.ZERO, Vector2.ONE), Color.TRANSPARENT))
		add_child(lamp_probe)
		_pauses_with_the_game(lamp_probe)
		lamp_probe.queue_redraw()
		lamp_probes.append(lamp_probe)
	await get_tree().process_frame
	await get_tree().process_frame
	halo_probe.queue_free()
	water_probe.queue_free()
	grey_probe.queue_free()
	for lamp_probe in lamp_probes:
		lamp_probe.queue_free()

## The developer's furniture over the run — see `DebugReadout`, which is handed the run's
## configuration, the readout's label and layer from this scene, the run, the session its snapshots
## go to and what screen is up. A child of this node, so it keeps running through a pause. It hears
## the day being walked and its plan from the flow (`RunFlow.day_started`, `day_planned`).
func _add_the_readout() -> void:
	_readout = DebugReadout.new()
	_readout.name = "DebugReadout"
	add_child(_readout)
	_readout.setup(config, _status, _status_layer, _run.header(), _session, _screen_name)
	_flow.day_started.connect(_readout.use_the_day)
	_flow.day_planned.connect(_readout.use_the_plan.unbind(1))

## What screen is up, for a snapshot's line.
func _screen_name() -> String:
	if _title and _title.is_open():
		return "title"
	if _pause and _pause.is_open():
		return "paused"
	return "playing"

## Shows the debug furniture the world she is walking: its overlays are built the first time and
## pointed at the city when the escape walks out of the building, with whatever `1`–`3` had on
## still on. Called once per world, the way `_add_danger_edge()` is.
func _add_debug_layers() -> void:
	if not _readout:
		return
	var props: Callable = _city.props if _city else Callable()
	_readout.show_the_world(_event_source(), _crowd_now(), _world_now(), props, _world_map(),
			_city.streets() if _city else null)

## The day's planned routes over the city — see `DebugReadout.draw_routes()`.
func _add_route_lines() -> void:
	if _readout:
		_readout.draw_routes(_city.map())

## A rig's lock-out — see `RigLock` — as early as this scene's script can act.
func _add_the_rig_lock() -> void:
	_rig_lock = RigLock.new()
	_rig_lock.name = "RigLock"
	add_child(_rig_lock)
	_rig_lock.setup(config)

## The half second of ignored input after the game gets focus back — see `ReturnWindow`. Its
## departures open the pause (`_pause_on_focus_lost()`); a rig and `--no-focus-pause` are never
## slowed by it.
func _add_the_return_window(viewport: Viewport) -> void:
	_return_window = ReturnWindow.new()
	_return_window.name = "ReturnWindow"
	add_child(_return_window)
	_return_window.left_the_game.connect(_pause_on_focus_lost)
	_return_window.setup(viewport, _no_focus_pause,
			_rig_lock != null and _rig_lock.shuts_out_real_input())

## The one control scheme, in its own layer for the same reason the danger edge gets one: it has to
## sit above the world it overlays. One node goes into the tree rather than a choice between two —
## `TouchControls` answers whether it is *shown* itself, off `TouchInput.available()` and
## `get_tree().paused`, which is what a title screen, the pause and the between-days summary all
## set. That is one fact main already produces for other reasons rather than a second wire main
## would have to remember to pull on every one of those screens.
##
## `set_mode()` with `config.controls_word()`'s mode and steering side gives it what a rig gets if
## the title screen is never reached at all (`--no-title`, a screenshot rig) — `--controls`, then
## the page's own `?controls=` in the open bundle, then `TAP`. This is only ever the **pre-title**
## answer: `_title` does not exist yet at this point in `_ready()`, and `main._on_title_start()` overrides
## it the moment a player actually presses one of the title screen's own buttons.
##
## **Except on the two boots that open no title of their own** while the title's answer is still in
## this process: the day-14 hand-over to the escape (`RunFlow.escape_from_a_run()`) and a normal run
## carried on from its checkpoint (`RunFlow.Opening.CARRIED_FROM_CHECKPOINT`). Each keeps the mode and steering side the
## player chose on the run's title (`Sitting.controls_word()`) rather than falling back to the rig's
## default — the side is "permanently for the sitting" (2026-10-10). A game closed inside a section
## and opened again has no answer in memory, and its title asks.
func _add_touch_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TouchControls"
	_touch_layer = layer
	add_child(layer)
	_touch_controls = TOUCH_CONTROLS.instantiate()
	_touch_controls.use_atlas(_sitting.atlas())
	_touch_controls.use_touch(_touch_available)
	_touch_layer.add_child(_touch_controls)
	_touch_controls.use_rotated(_rotated)
	var word := config.controls_word()
	if (_flow.escape_from_a_run() or _flow.opening() == RunFlow.Opening.CARRIED_FROM_CHECKPOINT) \
			and _sitting.controls_word() != "":
		word = _sitting.controls_word()
	_touch_controls.set_mode(ControlsMode.from_word(word), ControlsMode.side_from_word(word))
	_hand_the_controls_cover_to_the_events()

## Adds the final pass before raising the root render target. The engine's final root blit is a
## nearest sample, so a larger target alone would discard three quarters of its pixels. The shader
## writes one 2x2 average into each pixel in its block, which keeps the selected final sample from
## depending on the driver's decimation phase.
## Presents the game rotated 90° when the real window is a portrait touch screen, so a phone
## with auto-rotate off shows a full-size landscape game rather than a thin letterboxed strip of
## one — see `ScreenOrientation` for the mechanism and why it needs no CSS and no orientation API.
## Nothing here asks the device itself to rotate.
##
## Every `CanvasLayer` of screen furniture gets the same rotation (`ScreenOrientation.apply_to_layer()`),
## so the HUD, the pause screen, the day summary, the title screen, the debug status line, the
## danger edge and the touch controls all turn together; the world is the one thing not drawn
## through a `CanvasLayer`, so it rotates separately, through whichever camera is current —
## `ScreenOrientation.apply_to_camera()`, on hers or on the boot camera standing in for hers.
##
## Called from `_new_boot_camera()`, again from `_ready()` once every layer exists, and from
## `_process()` whenever the answer changes — never only from a `size_changed` signal, which can
## arrive with a stale `get_window().size`, or not arrive at all if a phone is turned back to a
## shape that already reads as landscape without the browser ever resizing the canvas, latching
## the wrong `content_scale_size` until a reload. Asking the same question every frame instead
## means the decision cannot go stale between calls.
##
## **The window half is applied before anything else exists, because the window outlives a
## reload.** `content_scale_size` lives on the root window, not on this scene, so a held restart's
## `reload_current_scene()` boots into whatever box the previous boot left. The box, the boot
## camera and every layer already built are turned the moment the boot camera is made, ahead of
## the first frame `_warm_the_canvas_shaders()` draws; `_player`, `_touch_controls` and `_hud`,
## which are not built until after that await, are turned once they exist. `_rotated` is set only
## then, so `_process()` keeps asking until the whole presentation has been turned once. A
## script-only `main` in a test has none of them and gets the window half alone.
##
## Reads the window through `Engine.get_main_loop()` rather than `get_window()`, the same
## substitution `_tree_is_paused()` makes and for the same reason: `get_window()` needs `main`
## itself inside a tree, which is true for the running game but not for the script-only `main`
## a test drives straight through `_open_the_title()`. There is exactly one
## `SceneTree` for the whole process either way, so asking the engine for its root window answers
## the same question a parented `main`'s own `get_window()` would.
##
## **Both inputs are the current frame's on the Web export (Godot 4.7's own source).**
## `_touch_available` (`TouchInput.available()` → `DisplayServer.is_touchscreen_available()`)
## compiles on Web to `'ontouchstart' in window`, a static browser capability check rather than one
## learned from a touch, cached nowhere in this project. `window.size` is the canvas element's own
## `width`/`height`, which the page's `requestAnimationFrame` callback resyncs against the real
## viewport (`DisplayServerWeb::check_size_force_redraw()`) before each frame's processing runs. So
## `_process()`'s poll cannot stay wrong for more than a frame once this node is processing; what it
## cannot reach is a frame drawn before anything here has been asked, which is why the boot camera
## asks first.
func _apply_orientation() -> void:
	var loop := Engine.get_main_loop()
	if not loop is SceneTree:
		return
	var window := (loop as SceneTree).root
	var rotate := ScreenOrientation.wants_rotation(window.size, _touch_available)
	window.content_scale_size = ScreenOrientation.content_scale_size(rotate)
	if _boot_camera:
		ScreenOrientation.apply_to_camera(_boot_camera, rotate)
	# Every layer of screen furniture carries the same rotation, so the world (rotated by the
	# camera) and everything drawn over it agree — see `ScreenOrientation`'s class doc for why a
	# `CanvasLayer` transform is the mechanism and `apply_to_layer()` the one place that reads
	# `if rotate: ... else: IDENTITY`. A layer not built yet — the escape builds its world's
	# layers as each section begins — is skipped rather than assumed.
	for layer in _screen_furniture_layers():
		if layer:
			ScreenOrientation.apply_to_layer(layer, rotate)
	if not _player or not _touch_controls or not _hud:
		return
	_rotated = rotate
	ScreenOrientation.apply_to_camera(_player.camera(), rotate)
	if _loss_hold:
		# The beat's own camera draws the world, through the beat and behind the screen after it:
		# turned and framed for the new shape.
		_loss_hold.turn(_player.camera(), Vector2(ScreenOrientation.content_scale_size(rotate)))
	_touch_controls.use_rotated(rotate)
	# `_edge` (the screen-edge badge) is built with the first world the boot builds — see
	# `_add_danger_edge()` — so it is null only for a script-only `main` a test drives by hand.
	if _edge:
		_edge.use_rotated(rotate)
	_hud.set_rotated(rotate)

func _screen_furniture_layers() -> Array[CanvasLayer]:
	var layers: Array[CanvasLayer] = [
		_hud, _edge_layer, _touch_layer, _summary, _pause, _title, _status_layer, _save_indicator,
		_loss_reason]
	return layers

## Marks a node as part of the game rather than part of the frame around it, so the summary
## screen actually stops it.
##
## Needed only because `main` itself has to keep running through a pause for Esc, and process
## mode is inherited: without this every child of a node that must survive a pause survives it
## too. The frame — the HUD, the summary, the screenshot helper — is what is left on ALWAYS.
func _pauses_with_the_game(node: Node) -> void:
	node.process_mode = Node.PROCESS_MODE_PAUSABLE

# --------------------------------------------------------------- the day loop ---

## **Starts the walk `spec` describes**, the first time or again after a loss (`restarted`) — one of
## the fourteen days, an authored scene's day, or a section of the escape — through the flow
## (`RunFlow.start()`), which has the day director start it (`DayDirector.start()`, the one start
## every walk goes through), standing its world through `_stand_the_world()`; writes nothing to the
## save itself. Each caller decides what, if anything, the save should say about the walk this just
## started — see `_ready()`'s own call (nothing for a fresh run, `false` for a resumed one),
## `_on_summary_continued()`'s (`true`, since nothing gates an ordinary continue into the next day
## at all) and a section's brief (`_show_the_section_brief()`), which is the escape's checkpoint.
## False, with the game quitting, when an authored scene's setup did not stand.
##
## The run's own record of which walk it is in (`run.facts().escape_section()`), which is what the save
## carries and what the next boot reads, is written here, the one place every walk of every boot
## passes through. **The clock runs from here**: every screen that can stand in front of the walk
## pauses the tree, and the day's clock pauses with it. Whatever screen comes next is the caller's.
##
## **A day is built with a loading window open.** Its streets are shut as it is built, and what only today's streets draw (the
## crane) reads its page then, at the boot or between two days, before a frame of the day is walked.
func _start(spec: DaySpec, restarted := false) -> bool:
	# Before she is put down, so it is her camera that the start sets on her.
	_hand_back_the_loss_view()
	_facts.set_escape_section(spec.section_kind())
	if spec.section_kind() == DaySpec.Section.NONE:
		_sitting.atlas().open_loading_window(AtlasLibrary.MOMENT_STARTUP if _first_day else AtlasLibrary.MOMENT_DAY_BRIEF)
	var errors := _flow.start(_new_director(), spec, restarted)
	_sitting.atlas().close_loading_window()
	_first_day = false
	if not errors.is_empty():
		_scene_failed(errors)
		return false
	# She has been put down on the street behind the black the building's service exit left: lifted
	# now, so nothing of the city is seen being assembled.
	if _interior:
		_interior.clear_fade()
	return true

## The director for the world as it stands now: the world the flow last announced standing
## (`RunFlow.world()`, none before the boot's first walk, which stands its own), and the parts every day shares, with where each walk's world comes
## from (`_worlds`), the authored scene this boot plays, if any, and the trace. Cheap and stateless,
## so built when a walk starts or ends rather than kept in step with a world that is rebuilt between
## sections.
func _new_director() -> DayDirector:
	var director := DayDirector.new(_run.calendar(), _run.facts(), _run.attempt_spend())
	director.use_the_world(_flow.world(), _resistance, _day)
	director.use_worlds(_worlds)
	director.use_the_scene(_flow.scene())
	director.use_trace(_the_trace())
	director.use_the_flags(_spawn_start.bind(config.spawn_target()),
			DevRig.apply_meter_override.bind(config.meters_override()))
	director.use_first_day(_first_day)
	director.use_a_title_in_front(_a_title_stands_in_front())
	director.use_escape_follows(_flow.escape_follows())
	director.use_the_spec(_flow.spec())
	return director

## Whether a title stands in front of the walk being started: the boot's first, unless the boot
## carries a run on from its checkpoint or a rig skips the title (`_ready()`'s own two answers).
func _a_title_stands_in_front() -> bool:
	return _first_day and _flow.opening() != RunFlow.Opening.CARRIED_FROM_CHECKPOINT \
			and not config.skips_the_title()

## Where the `--spawn` `target` starts her (`DevRig.for_spawn_target()`), asked by the day director
## on the boot's first walk from her doorstep and by the route rig for a `spawn:<name>` word.
func _spawn_start(target: String) -> Vector2:
	return DevRig.for_spawn_target(target, _city.map(), _city_simulation.events(), _city.streets(),
			_resistance, _run.header(), _the_trace())

## `--recipe`: loads the scene recipe, lays its seed, day, escape part and parent on the run's
## configuration (`RunConfig.with_recipe()`), builds its playback (`SceneRecipeRuntime`) and
## configures the flow with it (`RunFlow.author()`), which every place an authored scene differs
## then asks. False, with the game quitting, when the recipe does not load.
func _author_the_scene() -> bool:
	var result := SceneRecipeRuntime.load_recipe(_rows, config.recipe_path(),
			config.dev_flag_words())
	var errors: Array = result["errors"]
	if not errors.is_empty():
		_scene_failed(errors)
		return false
	configure(config.with_recipe(result["data"]))
	var scene := SceneRecipeRuntime.new()
	scene.configure(_rows, result, config, _run, _end_with)
	scene.use_trace(_the_trace())
	add_child(scene)
	_flow.author(scene)
	return true

## The authored scene starts playing, once the boot's world stands, its setup is installed
## (`DayDirector.start()`) and her own camera is current. **An escape scene plays from its first
## frame, with no brief in front of it**: she walks the section the boot started
## (`_the_first_day()`, the spec its clock runs) at once.
func _begin_the_scene(walks_a_day: bool) -> void:
	if not walks_a_day:
		get_tree().paused = false
		_hud.visible = true
	_flow.scene().begin()
	if not walks_a_day:
		_flow.engage()
		_hand_the_streets_her()

## The authored scene could not be set up: its problems are printed and the game quits non-zero.
func _scene_failed(errors: Array) -> void:
	for problem: Variant in errors:
		print("[SceneRecipe] " + str(problem))
	_end_with(1)

## Whatever `_start()`'s own dawn should say about the day it just built, said right after
## that call returns — pulled out of `_ready()` on its own so a test can drive the decision
## directly without paying for the world `_start()` builds around it.
##
## **A resumed run whose save had a day under way writes `false` here**, before the title — and, on
## the way to the day brief, that screen too — is ever shown, so the nerve `_ready()` just charged
## through `RunCalendar.finish_day()` is on disk, with no day under way, the instant
## either gate appears rather than only once she presses past one. *(cozy-pelican, 2026-10-02,
## on what opening a saved game writes: "either it saves with one less nerve and a cleared
## "during active game" flag. or you defer saving to the actual day start".)* This is what the
## kill-at-any-instant argument in docs/MECHANICS.md, "Saving and resuming", rests on: nothing
## between this write and `_engage_the_day()`'s own `true` ever depends on a notification
## catching anything. When the charge ended the run, the `run_ended` subscriber
## (`GameSave.clear_when_a_run_ends()`) has already deleted the save and `GameSave.write()`
## refuses an ended run, so nothing is written there.
##
## **A resumed run whose save was written between days writes nothing**: it charged nothing, and
## the file on disk already says `day_under_way: false`, so a rewrite would change no fact it holds
## — only draw the symbol over a title nobody has played past. The next write is
## `_engage_the_day()`'s `true`, the instant she starts the day.
##
## **A fresh run (`_resume.is_empty()`) writes nothing at all.** Merely opening the game to look at
## the title is not playing it, and there is no earlier save to protect a charge on — the first
## write for a fresh run is `_engage_the_day()`'s own `true`, the instant she actually starts. The
## held restart reaches the same case: `GameSave.clear()` (`_restart_run()`) leaves
## `GameSave.try_resume()` nothing to find on the reload that follows, so `_resume` is empty there
## too and the reloaded boot writes nothing until its own title is dismissed.
func _write_dawn_for_a_resumed_run() -> void:
	if _resume.get("day_under_way", false):
		_save_now(false)

## **The one place a day ends, the escape's sections included**: `DayDirector.finish_day()` ends it
## — what ended it, the charges still running closed, `day_ended` with its cause, which the run log
## and the page's counter both hear — and this writes the save and raises the screen the day ends on,
## after what the day's `DaySpec` says the outcome costs and leads to.
## *(minty-lemur #785: "losing an escape should still state the reason like the rest of the game.
## nothing should be different.")*
func _on_day_finished(result: GameEnums.DayResult) -> void:
	if _step_out:
		_step_out.cancel()
	var end := _new_director().finish_day(result)
	# Said for the browser check, which holds her walk until the day ends instead of timing it.
	print("[Main] day ended: %s" % GameEnums.DayResult.keys()[result])
	_facts.set_last_day_seconds(end.lasted_seconds())
	if end.ends_a_section():
		_finish_the_section(end)
		return
	_flow.day_ended(end)
	if end.continues_into_the_escape():
		_facts.set_escape_section(DaySpec.Section.BUILDING)
		_save_now(false)
		_summary.show_summary(SummaryModel.day_over(_run, end), _flow.mode())
		return
	# The end-of-day write — one of the two moments a run is saved. Skipped when the run just
	# ended: the `run_ended` subscriber (`GameSave.clear_when_a_run_ends()`, fired from inside
	# `finish_day()` above) already cleared the save, and writing here would resurrect a file
	# naming a run that is over. A normal run sent back to its checkpoint is written here like any
	# other loss, already standing at that dawn.
	if not end.ends_the_run():
		_save_now(false)
	_show_the_day_over(end)

## **Raises a day's outcome screen**, after the beat a loss holds on what caused it when it has one
## (`DayEnd.shows_its_cause()`): the world stops on the frame of the loss, the camera frames her and
## the one thing that caused it (`LossHold`), and the screen comes up when the beat ends. Written
## and saved before it (the caller's), so closing the game inside the beat takes nothing back.
## `section_title` is a section's own words where the day's number stands.
func _show_the_day_over(end: DayEnd, section_title := "") -> void:
	# Worked out once: the beat's sentence and the screen are the same model's.
	var model := SummaryModel.day_over(_run, end, section_title)
	# A day ended again under its own screen, as only a suite ends one, would otherwise leave the
	# earlier beat's camera holding the view.
	_hand_back_the_loss_view()
	if end.shows_its_cause() and is_inside_tree() and _player:
		var hold := LossHold.new()
		hold.name = "LossHold"
		_loss_hold = hold
		add_child(hold)
		var focus := _focus_on_the_cause(end)
		var reason := _summary.echo_the_title(model)
		# Turned with the other screens' layers, so the words stand where the screen's title does.
		ScreenOrientation.apply_to_layer(reason, _rotated)
		_loss_reason = reason
		if end.has_a_cause_in_view():
			hold.begin(_player.camera(), _player.global_position, end.cause_stands_at(),
					get_viewport_rect().size, focus, reason)
		else:
			hold.hold_on_her(_player.camera(), _player.global_position, get_viewport_rect().size,
					focus, reason, reason.bottom())
		await hold.finished
		_loss_reason = null
	_summary.show_summary(model, _flow.mode())

## **A lost day's framing stays behind its screen** (`LossHold`'s camera holds the view), and goes
## here, when the next walk starts on this boot: her camera takes the view back and follows her. A
## screen that ends in a scene reload needs none of this, the beat being freed with this node.
func _hand_back_the_loss_view() -> void:
	if _loss_hold:
		_loss_hold.hand_the_view_back()
		_loss_hold.queue_free()
		_loss_hold = null

## **The world is grey for as long as a loss's screen is up** (`DaySummary.shows_a_loss()`: a lost
## day, a lost section of the escape, `GAME OVER`), with a `LossDrain` of its own that goes up as the
## screen does, in the same call the beat ends in, so no frame in colour comes between them. It
## follows the screen rather than the beat, so every way to another screen or to the walk gives the
## colour back, the ending that follows a last nerve keeps it, and a `GAME OVER` reached with no beat
## has it too. A scene reload (the restart, a normal run back at its checkpoint) frees it with this
## node. The screen's panel and the HUD are on layers above it and keep their colour; the cause's own
## picture and the corners' vignette are the beat's and end with it. The screen-edge badges, which are
## a layer above the grey and are down through the beat, stay down as long as it does.
func _keep_the_world_grey_behind_a_loss() -> void:
	var wanted := _summary.shows_a_loss()
	if wanted == (_loss_screen_grey != null):
		return
	if wanted:
		_loss_screen_grey = LossDrain.new()
		_loss_screen_grey.drain_to(1.0)
		add_child(_loss_screen_grey)
		if _edge_layer:
			_edge_was_up_before_the_loss = _edge_layer.visible
			_edge_layer.visible = false
	else:
		_loss_screen_grey.free()
		_loss_screen_grey = null
		if _edge_layer:
			_edge_layer.visible = _edge_was_up_before_the_loss

## What the beat on a lost day marks and takes away: every source in the world, and the one behind
## `end`'s cause among them (none when no one thing caused it).
func _focus_on_the_cause(end: DayEnd) -> LossFocus:
	var found: Array = []
	for set in _excitement_now():
		set.every_source(found)
	var sources: Array[ExcitementSource] = []
	var cause: ExcitementSource = null
	for source: ExcitementSource in found:
		sources.append(source)
		if end.has_a_cause_in_view() and end.cause_body() != null and source.body() == end.cause_body():
			cause = source
	return LossFocus.new(sources, cause, _player, _edge_layer)

## What a section of the escape ending leads to, once `_on_day_finished()` has ended it as it ends
## any day — the section's `DaySpec` says the rest.
##
## - **Lost:** the run spends what the section's rules say (`RunCalendar.finish_day()`:  
## nothing in a
##   normal run, a Nerve in a hard one, whose last is the bad ending), the save is written, and the
##   day's outcome screen comes up with its reason and the section's own words where "Day N" stands.
##   Its continue is the retry, the same section from its own start behind its brief
##   (`_on_summary_continued()`), and a hard run's last nerve shows the ending after it, as a lost
##   day's does.
## - **Won, into the next section** — out of the building's service exit: the city is built behind
##   the black the exit left, and its brief comes up over it.
## - **Won, out of the city** — the tunnel mouth or the bridge deck: for a run, the run itself ends
## here (`RunCalendar.finish_day()` on the last day picks the ending, writes the  
## `ending` entry and
##   clears the save, which is also what keeps the save alive for every attempt before this one).
##   The sequence ends on a summary screen with the way out behind her and nothing triumphant on
##   it (`SummaryModel.epilogue()`), and its continue goes back to the title.
##
## What the page counts of the escape under its own names (`nappy-escape-lost`, `-city`, `-out`)
## goes out here too, beside the day's own `day_ended`.
func _finish_the_section(end: DayEnd) -> void:
	var spec := _flow.spec()
	var result := end.outcome()
	var won := result == GameEnums.DayResult.WON
	if not won:
		EventBus.escape_lost.emit(spec.section_kind(), result)
	elif spec.a_win_leads_into() != DaySpec.Section.NONE:
		EventBus.escape_city_entered.emit()
	else:
		# Before `finish_day()`, whose `ending` line closes the run: the way out is part of how it
		# ended. `EventBus.run_ended` fires a moment later, from
		# `RunCalendar.finish_day()` below.
		EventBus.escape_out.emit(end.exit_taken())
	# The flag's escape is a day-1 run that only jumped here, so getting out of it settles nothing;
	# a lost section costs what it costs either way.
	var run_over := false
	if not won or _flow.escape_from_a_run():
		run_over = not _run.calendar().finish_day(result, spec)
	if not won and _flow.section_lost(run_over) == RunFlow.Step.RETRY_AUTHORED:
		# A scripted recipe fails on a lost attempt; a free one reloads every authored actor and
		# progression field rather than taking the ordinary retry.
		if not _flow.scene().lose_the_attempt():
			_reload_the_scene()
		return
	if won and spec.a_win_leads_into() != DaySpec.Section.NONE:
		_start(_escape_section_spec(spec.a_win_leads_into(), config.escape_section_length(),
				config.escape_bag()))
		_show_the_section_brief()
		return
	if won:
		# The run is over either way: for a run, `finish_day()` has just ended it, and the flag's
		# walk has nothing after its epilogue but walking it again.
		_flow.escape_won()
		_hud.visible = false
		_walk_out_of_the_city(end)
		return
	# The end-of-section write, as a lost day's is, so closing the game on this screen cannot take a
	# hard run's spent nerve back. Skipped when the run just ended, whose save
	# the `run_ended` subscriber (`GameSave.clear_when_a_run_ends()`) has already cleared.
	if not run_over:
		_save_now(false)
	_show_the_day_over(end, spec.title())

## **The game walks her in** once the section is won at the threshold of the tunnel or the bridge:
## her own control ends there and she walks on by herself into the tunnel's dark or across the
## whole deck (`EscapeWalkIn`), the camera following her past the map's edge, and the epilogue comes
## up when she is in. **Nothing can catch her on the way**: the day is already won (no loss path is
## listening), and the tree is paused with only her (and her camera) and the walk-in left running,
## so no car, walker or event moves, and **the baby stays with the paused world**: she is a child
## of hers and would inherit her exemption, so her meters would climb at a run's rate on the deck
## and wake her after the win, which the epilogue then denies. The map's walkable set is untouched; she is led through the
## boundary wall over what `CityEdge` draws. Esc and a lost focus open nothing meanwhile
## (`_unhandled_input()`, `_pause_on_focus_lost()`).
func _walk_out_of_the_city(end: DayEnd) -> void:
	if not is_inside_tree() or end.exit_taken() < 0:
		_summary.show_summary(SummaryModel.epilogue(_run, end), _flow.mode())
		return
	_edge_layer.visible = false
	get_tree().paused = true
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_baby.process_mode = Node.PROCESS_MODE_PAUSABLE
	var threshold: Vector2 = _day.spec().exit_points()[end.exit_taken()]
	_walk_in.arrived.connect(_on_walked_in.bind(end), CONNECT_ONE_SHOT)
	_walk_in.begin(_player, end.exit_taken(), threshold, _day.spec().exit_row_px())

## She is in the tunnel or across the bridge: the world is handed back to the pause and the
## epilogue comes up over it.
func _on_walked_in(end: DayEnd) -> void:
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_baby.process_mode = Node.PROCESS_MODE_INHERIT
	_summary.show_summary(SummaryModel.epilogue(_run, end), _flow.mode())

## The continue of every screen `_summary` shows, carried out as the flow's `RunFlow.continued()`
## says: the screen decides it by the mode it was raised in (`raised_in`, a `RunFlow.Mode` sent with
## the continue), not a flag read here. A tap and a key that reach one screen send one continue
## between them (`DaySummary._acknowledge_and_continue()`).
func _on_summary_continued(raised_in: int) -> void:
	match _flow.continued(raised_in as RunFlow.Mode):
		RunFlow.Step.RELOAD_SCENE:
			# An authored scene played again, or the last thing the fourteen days do: a scene reload
			# rather than tearing this boot's city, day, resistance and observer down by hand and
			# building a building over them — the same reasoning `_restart_run()` gives for the same
			# call. The next boot reads `run.facts().escape_section()` off the run its sitting
			# carried across the reload and opens on the building. Day 14's own save, written as
			# its summary appeared, may still be waiting for the browser: `_reload_the_scene()`
			# carries its symbol over, so the escape's boot adopts it and the answer settles it
			# there.
			_summary.dismiss()
			_reload_the_scene()
		RunFlow.Step.ENGAGE:
			# The brief's own loading window shuts with the brief: from here she is walking, and a
			# page read from disk in a walked frame is the stutter the window exists to refuse.
			_sitting.atlas().close_loading_window()
			_summary.dismiss()
			_begin_the_day()
		RunFlow.Step.CARRY_TO_CHECKPOINT:
			_summary.dismiss()
			_carry_the_run_into_the_next_boot()
		RunFlow.Step.RETRY_SECTION:
			# A lost section is tried again from its own start, behind its brief, as a lost day's
			# continue leads to the day's morning: the outcome screen states why it was lost
			# (minty-lemur #785), and the brief comes up before the retry for the building and the
			# city alike (PLAYTEST-94 10). The brief's continue is the walk.
			_summary.dismiss()
			_start(_flow.spec(), true)
			_show_the_section_brief()
		RunFlow.Step.NEXT_DAY:
			# The end of a day is a loading moment too, its screen still up: what the next day alone draws is
			# read here and the last day's let go, since no brief stands between the two.
			var atlas := _sitting.atlas()
			atlas.open_loading_window(AtlasLibrary.MOMENT_DAY_BRIEF)
			_hold_the_days_own_pages()
			atlas.close_loading_window()
			_summary.dismiss()
			_start(_day_spec(config, _run.header().day()))
			# No gate stands between one day's own end-of-day message and the next day's dawn, so
			# this is already the moment she is playing the next day and the write says so at once,
			# unless her door opens first: the day is then engaged, and written, as she steps out.
			if not _open_her_door_for_the_day():
				_save_now(true)
		RunFlow.Step.SHOW_ENDING:
			_summary.show_summary(SummaryModel.ending(_run, _run.header().ending()), _flow.mode())
		RunFlow.Step.RESTART_RUN:
			# A run that is over goes back to where a run begins, which is the title screen: an
			# ending is not a dead end the player has to quit out of.
			_restart_run()

## A normal run back at its checkpoint goes on in a freshly booted scene, never on this one.
## *(gentle-osprey, the player: "store the exact state at the checkpoint -- continuing should not
## have anything that happened after the checkpoint".)* The run was put back at the checkpoint's
## dawn by `RunCalendar.finish_day()`, but the world built on it remembers things the
## run's state does not — day 11's boarded window over the neighbor's flat is drawn by her own
## building "for the rest of the run" — and a world rebuilt from scratch remembers nothing. So
## the continue on the lost-day screen reloads the scene, as the held restart and the escape's
## handover do, and the next boot (`RunFlow.Opening.CARRIED_FROM_CHECKPOINT`) builds the
## checkpoint's day on the run exactly as a load would give it, then starts it. The save already
## says that dawn: `_on_day_finished()` wrote it as the lost-day screen came up.
func _carry_the_run_into_the_next_boot() -> void:
	_sitting.mark_the_run_carried_over()
	_reload_the_scene()

## Back to the title, with everything about the run thrown away.
##
## A fresh run handed to the sitting and a scene reload, rather than a fresh run and a rebuild on
## this boot, because the run is not the only thing that would have to be reset: the city, the
## crowd, the streamed events, the resistance deadline, the telemetry observer and every scar are
## all state hanging off nodes built in `_ready`. Re-entering `_ready` resets all of it by
## construction, and *"a fresh run gets a fresh city"* is what the player expects from a restart
## anyway.
##
## Deferred because it is called from inside input handling on a screen that is about to be freed,
## and the tree is unpaused first: `reload_current_scene` builds the new scene into the same tree,
## and a paused one would open the title screen over a game that could never start.
##
## `Sitting.note_restart_requested()` is called here, before the deferred reload, so the fresh
## title screen the reload builds knows the frame or two after its own `_ready()` is exactly the
## window a stray press crossing the reload could land in — see that function's own doc, and
## `TitleScreen._unhandled_input()`'s for what it guards against. *(2026-09-07: "tapping on the
## game over screen often goes directly back to the game skipping the title screen".)*
func _restart_run() -> void:
	# `VisitCounter`'s own "a held restart, and on which day" — only for a run abandoned mid-play.
	# `_on_summary_continued()` also reaches this function from the ending screen's own continue,
	# once `run.header().ending()` is already set; that run already reported itself through
	# `EventBus.run_ended` and is not a held restart of anything.
	if _run.header().ending() == GameEnums.Ending.NONE:
		EventBus.run_restarted.emit(_run.header().day())
	# The held restart clears the save — the pause screen's and the day summary's own button both
	# reach this one function, so no new control is drawn for it. A deletion is a change in the save
	# state, which the symbol shows (`GameSave.clear()` announces it on `EventBus`); a restart after
	# the `run_ended` subscriber (`GameSave.clear_when_a_run_ends()`) already deleted the save
	# finds none and changes nothing, so it shows nothing. **Before the session closes the run
	# log**: the "deleted the save" line, and the "deletion was not kept" line when a deletion
	# fails at once, belong to this run's log. A web deletion's later answer is logged only if a
	# log is open when it arrives, so it may land in the next run's log after the reload.
	_save.clear()
	if _session:
		_session.close()
	# The run is thrown away: the sitting is handed a fresh one, which the boot after the reload
	# starts (`RunState.start_run()`, the seed chosen there), so nothing of this run reaches that
	# boot, its record of being in the escape (`run.facts().escape_section()`) included, which would
	# open the escape again over a run that was just thrown away. Only the run goes: what else the
	# sitting keeps (the title's answer, the restart stamp below, the save symbol's home) outlives
	# the restart. This boot plays on its own `_run` until the reload frees it.
	_sitting.use_run(RunState.new())
	_sitting.note_restart_requested()
	_reload_the_scene()

## **Every scene reload goes through here**: the held restart (`_restart_run()`), the day-14
## hand-over to the escape (`_on_summary_continued()`), a normal run carried on from its checkpoint
## (`_carry_the_run_into_the_next_boot()`) and a free recipe's lost escape section played again
## (`_finish_the_section()`). A reload frees this node and the symbol under it, and a change in
## the save state may still be waiting for the browser — the restart's deletion, the lost day's
## write a checkpoint reload follows, or day 14's own save at the hand-over — so the symbol is
## carried over first (`_carry_the_save_symbol_over()`), under the sitting this node parks in its
## home, the tree's root (`_park_the_sitting()`), and the next boot adopts both. One place, so a reload added
## later cannot forget the symbol or the sitting, nor leave the flow in any mode but RELOADING.
##
## The tree is unpaused first: `reload_current_scene` builds the new scene into the same tree, and
## a paused one would open the next screen over a game that could never start. Read through
## `Engine.get_main_loop()` rather than `get_tree()`, so a test can drive the paths that reach this
## with a `main` that is not parented, and the reload itself goes to what `use_reload()` was handed
## when a test has handed one: a real reload would throw away the test runner's own scene.
func _reload_the_scene() -> void:
	_flow.reload()
	_the_first_start_is_over()
	_carry_the_save_symbol_over()
	_park_the_sitting()
	var tree := Engine.get_main_loop() as SceneTree
	tree.paused = false
	if _reload_override.is_valid():
		_reload_override.call()
		return
	tree.call_deferred("reload_current_scene")

## Takes the sitting this boot keeps across a reload: the one the boot before parked in the
## sitting's home (`_park_the_sitting()`), else a new one as this node's own child, which this
## sitting's first boot builds. Looked up here, in the composition
## root, and handed down from it; nothing below fetches it. So are the observers it keeps under it,
## each found there or made on the sitting's first boot: the save, the run log and the page counter.
func _take_the_sitting() -> void:
	_sitting = _the_sittings_home().get_node_or_null(NodePath(Sitting.NODE_NAME)) as Sitting
	if not _sitting:
		_sitting = Sitting.new()
		_sitting.name = Sitting.NODE_NAME
		add_child(_sitting)
	_take_the_run()
	if not _save:
		_save = _sitting.get_node_or_null(NodePath(GameSave.NODE_NAME)) as GameSave
	if not _save:
		_save = GameSave.new(GameSave.player_path(BuildInfo.exported_channel()))
		_save.name = GameSave.NODE_NAME
		_sitting.add_child(_save)
	if not _run_log:
		_run_log = _sitting.get_node_or_null(NodePath(Telemetry.NODE_NAME)) as Telemetry
	if not _run_log:
		_run_log = _new_run_log()
	_visit_counter = _sitting.get_node_or_null(NodePath(VisitCounter.NODE_NAME)) as VisitCounter
	if not _visit_counter:
		_visit_counter = _new_visit_counter()

## The sitting's run log, made on its first boot: the player's own folder, photographing the game's
## viewport, with the recorder of the bursts a person asks for over the same screen; under the
## sitting, so the next boot finds it there with the run it is writing still open.
func _new_run_log() -> Telemetry:
	var run_log := Telemetry.new()
	run_log.name = Telemetry.NODE_NAME
	_sitting.add_child(run_log)
	var screen := TelemetryViewportScreen.new(run_log)
	run_log.use_screen(screen)
	run_log.use_bursts(BurstRecorder.new(screen, BurstRecorder.Clock.new(run_log), run_log.note))
	return run_log

## The sitting's page counter, made on its first boot and handed the game's bus, the page's
## outbox and the engine's platform answers, under the sitting so its count of the run outlives
## every reload.
func _new_visit_counter() -> VisitCounter:
	var counter := VisitCounter.new()
	counter.name = VisitCounter.NODE_NAME
	_sitting.add_child(counter)
	counter.listen(EventBus)
	counter.send_through(GoatCounterOutbox.new(
			func(script: String) -> void: JavaScriptBridge.eval(script)),
			GoatCounterPlatform.of_the_engine())
	return counter

## Takes the run this boot plays off its sitting (`Sitting.take_the_run()`): the one a held
## restart, the day-14 hand-over or a carried run reloaded with, the one a test handed the
## sitting, or, on a sitting's first boot, a run of the sitting's own. Taken once a boot, with
## the sitting.
func _take_the_run() -> void:
	_run = _sitting.take_the_run()
	_spend = _run.attempt_spend()
	_facts = _run.facts()

## Hands the sitting to its home just before every reload, the one a test stands in for included,
## so the next boot takes it back (`_take_the_sitting()`) with everything it keeps, the save symbol
## carried under it included. Only a sitting under this node needs moving, since the reload frees
## this node: one already in its home stays there.
func _park_the_sitting() -> void:
	if is_ancestor_of(_sitting):
		_sitting.reparent(_the_sittings_home(), false)

## The node the sitting is parked in and looked for in: `use_sitting_home()`'s, else the tree's
## root, read through `Engine.get_main_loop()` for the same reason `_reload_the_scene()` reads it.
func _the_sittings_home() -> Node:
	if _sitting_home:
		return _sitting_home
	return (Engine.get_main_loop() as SceneTree).root

## The scene tree's own pause flag, read through `Engine.get_main_loop()` rather than `get_tree()`
## so this can be asked whether or not `main` itself is parented. `get_tree()` logs an
## engine-level error off-tree — the same reason `_on_title_start()` guards it with
## `is_inside_tree()` — and a test may drive `_process()` on a script-only instance with no tree
## behind it at all. There is exactly one `SceneTree` for the whole process, whether a
## person is playing or the suite is driving this frame by hand, so asking the engine for it
## answers the same question either way.
func _tree_is_paused() -> bool:
	var loop := Engine.get_main_loop()
	return loop is SceneTree and (loop as SceneTree).paused

## **The walk's tick**: the run's play time (`RunHeader.play_ticks()`), the day's countdown
## (`DayController.tick()`) and the resistance's clocks (`ResistanceDirector.tick()`), one physics
## tick at a time — the one tick source all three count. **Frame
## locked** (inbox #866 in minty-dolphin): it counts the ticks the engine stepped, never a drawn frame's length, so a
## frame drawn late adds only the ticks that ran in it, a lag spike past the engine's steps per frame
## slows the game instead of adding time, and a faster machine reads no lower time. **A tick counts
## only when the walk stepped on it** (inbox #866 in minty-dolphin): the flow says she is walking (`RunFlow.Mode.
## WALKING`, so nothing counts behind the title, a brief, a summary, the ending or a scene reload on
## its way), the day is `WALKING` or `RETURNING` (a day that has just ended has already left `phase`
## at `OVER`, since `DayController._end()` sets it before emitting the signal that shows the summary),
## and the tree is not paused (the pause screen, and every screen that stands in front of the walk).
## The catch-up ticks after a hitch did step the walk, and count. This node runs through a pause
## (Esc), so the pause is asked rather than inherited. `delta` is the tick's fixed length.
func _physics_process(delta: float) -> void:
	if not _player or not _baby or not _day:
		return
	if _flow.mode() == RunFlow.Mode.WALKING \
			and _day.is_running() \
			and not _tree_is_paused():
		_run.header().count_a_play_tick()
		if _doorstep_hold:
			_doorstep_hold.watch_her(_player.global_position)
		# The resistance first, as the tree order always had it (`Resistance` is added before `Day`):
		# the tick a day ends on does not tick the resistance once more after the end.
		if _resistance:
			_resistance.tick(delta)
		_day.tick(delta)

func _process(delta: float) -> void:
	_dev_rig.update_follow_camera(_city_simulation.events() if _city_simulation else null)
	# Re-asked every frame rather than only on `size_changed` — see `_apply_orientation()`'s own
	# doc for why a signal alone can latch the wrong answer. The cost is one vector comparison.
	# `get_window()` is null for a script-only instance a test drives straight through `_process()`
	# with no window behind it at all.
	var window := get_window()
	if window and ScreenOrientation.wants_rotation(window.size, _touch_available) != _rotated:
		_apply_orientation()
	if not _player or not _baby:
		return
	if _flow.in_the_title():
		# `EventManager` streams around the player and there is no player, so the street outside the
		# home would play out whatever was standing on it at dawn and then quietly empty. One call a
		# frame keeps it stocked. Only the *streaming* is stood in for: what the director owes ahead
		# of her is not placed, because it is placed in front of somebody walking somewhere. Only a
		# city left running behind the title needs it: an escape's stays paused there.
		if _city and _city.process_mode == Node.PROCESS_MODE_ALWAYS:
			_city_simulation.events().stream_around(_player.global_position)
		return
	# The world's ground is asked what it does to her while she is walking it — the building's doors
	# and its service exit; nothing in the city. Nothing of the walk is asked while a screen stands
	# in front of it: this node runs through a pause (it has to, or Esc would not answer), so without
	# this the door under her feet would keep being tested against a section that has not begun.
	var drawn := _world_drawn()
	if drawn and _player and not _tree_is_paused():
		drawn.process_player(_player, delta)
	if _city and _flow.spec().runs_the_daylight_down():
		_city.set_daylight(_day.fraction_remaining())
	_hud.set_home_guidance(_flow.spec().goal_kind() == DaySpec.Goal.HOME
			and _day.phase() == GameEnums.DayPhase.RETURNING,
			_city.map().home_world_position() if _city else Vector2.ZERO)
	# The red arrow: `ResistanceDirector.red_arrow_target()` is the one place that decides
	# whether today's task is on offer with its mark already touched, and which of the places
	# that answer it the arrow points at, so this is only ever a read of it, never a placement
	# or a move of its own — and asking it is a read too: the director chooses in its own
	# `tick()`. `_resistance` can be null here: a test may drive
	# `_process()` with a script-only `main` that never builds one.
	var task_at := _resistance.red_arrow_target() if _resistance else Vector2.INF
	_hud.set_task_guidance(task_at != Vector2.INF, task_at)

## Whether a **person** is at the controls, which is what decides if this run's log is a playtest.
##
## Two ways it is not, and they are different in kind rather than in degree:
##
## - **There is no window.** `check.sh` and the test suite boot the game headless; nobody could be
##   playing whatever else is true.
## - **Something else is holding the keys.** `--screenshot` exists to take a picture and quit,
##   `--walk`, `--flee` and `--press` are rigs that supply the input themselves, and `--route`
##   (`src/dev/route_rig.gd`) walks a whole day's worth of it on its own. A run driven by one of
##   them can be long, busy and completely unplayed, which is exactly the case the size heuristic
##   in `tools/telemetry.sh` could never catch.
## - **Godot's movie writer is recording it**, frame-locked and several times slower than real
##   time, which nobody could play.
##
## **`--seed`, `--day`, `--spawn`, `--overview` and the rest are *not* here**, and that is the line:
## they change what she is looking at, not who is steering. A playtest of act III started with
## `--day 9` is a playtest.
##
## The second and third are `config.runs_as_a_rig()`, the one rig list (`DevFlags`' `RIG_FLAGS`), whose
## flags answer nothing on a release build, so an ordinary player is never misread for a rig.
func _somebody_is_playing() -> bool:
	return DisplayServer.get_name() != "headless" and not config.runs_as_a_rig()

## `Esc` opens the pause. Quitting is a key one step further in: the pause screen owns `Q`.
##
## **Never guard this on a `CanvasLayer`'s `visible`.** `_summary` is a `CanvasLayer`, and its
## `visible` is `true` from the moment it is added to the tree — what the summary hides and shows is
## the `Control` *inside* it, which is what `is_showing()` answers. A guard on the layer is true on
## every frame of every day, so the pause screen never opens at all, and both a green suite and a
## screenshot pass it: nothing in either presses a key. `--press` is how a rig can.
##
## **It does nothing over a loss's screen**: a lost day's, a lost section of the escape's, which
## is the same screen, and `GAME OVER`, the ending of a run lost. The key is taken and opens
## nothing (tall-goose #2484), and the restart is on the screen itself. Which screens those are
## is asked of the screen (`DaySummary.shows_a_loss()`). It opens **over** a won day's summary
## and over a won run's ending; `PauseScreen` puts back the paused state it found rather than
## setting `false`, so the two pauses compose. It does **not** open over the title screen, which
## is the one screen with nothing behind it to pause: the game has not started, `Esc` would stop
## a stopped tree, and the way out of the title is the two keys it already offers. See
## `TitleScreen`.
##
## **Nor does it open over the escape's brief or its epilogue.**
## Each stands between her and something that has not started yet — a section's walk, or the title
## behind the epilogue's own continue — so a second screen stacked over either reads as answering a
## question nobody asked, the same reason focus loss never opens over any `_summary` at all. Asked
## of the day being walked (`_flow.spec()`), so this guard never reaches a day's own summary.
##
## A rig's run never reaches this with a real key: `RigLock` marks every real event handled in the
## `_input` phase, ahead of this one. The debug keys are `DebugReadout`'s own.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	# Defensive rather than load-bearing: every real boot builds one, but a bare script-only `main`
	# a test drives straight through this function without also calling `_ready()` may not have.
	if not _pause:
		return
	if _pause.is_open() or _title.is_open() or _walk_in.is_walking():
		return
	# Over a loss's screen Esc is taken and does nothing.
	if _summary and _summary.shows_a_loss():
		get_viewport().set_input_as_handled()
		return
	# The escape's own guard — see this function's own doc: a section's brief up, whichever way it
	# came, or the epilogue.
	if _flow.escape_screen_waits() and _summary and _summary.is_showing():
		return
	# Nor over the beat a lost day holds, which nothing skips and nothing pauses: Esc is taken and
	# does nothing, as a press in it does.
	if _loss_hold and _loss_hold.is_running():
		get_viewport().set_input_as_handled()
		return
	# Nor over the time her door holds the start of a day for, its open beat and her walk out: Esc is taken.
	if _door_opening and _door_opening.is_holding():
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	_pause.open()

## The window losing focus — Alt-Tabbing or clicking away from it, a browser tab going to the
## background — or a phone sending the app away opens the same screen `_pause.open()` above does,
## through the same call: one pause rather than a second kind of it. `ReturnWindow` is the caller:
## its `left_the_game`, on `NOTIFICATION_APPLICATION_FOCUS_OUT` and `NOTIFICATION_APPLICATION_PAUSED`,
## is connected here in `_add_the_return_window()`.
##
## **This does not open over any screen `_summary` shows**, the ones Esc does open over included
## (a won day's summary and a won run's ending): Esc is a choice the player made to open a
## second screen over the one already up, and focus loss is not a choice at all, so opening over
## a screen already asking for the player's attention would read as the game answering a
## question nobody asked. The title screen and an already-open pause are excluded for the same
## reason `_unhandled_input()` excludes them. **Nor does it open over the beat a lost day holds
## on its cause** (`LossHold`), which asks for the same attention as the summary it leads to;
## Esc in the beat does nothing either (`_unhandled_input()` takes it), since nothing skips the
## beat.
##
## **Getting focus back does not resume the day.** The pause screen stays up until the player
## continues, the way it does after Esc: somebody coming back to the window has not yet looked at
## the street, and a day that restarts the instant the window is clicked spends their first second
## for them.
##
## `_no_focus_pause` (`--no-focus-pause`, which `--screenshot` implies) is the override, so a rig's
## window, which usually opens with no focus to lose in the first place, is never handed a picture
## of this screen instead of the day it was sent to look at.
func _pause_on_focus_lost() -> void:
	if _no_focus_pause:
		return
	# Defensive rather than load-bearing — see the same guard in `_unhandled_input()`'s own Esc
	# handler for why a real boot never leaves this null.
	if not _pause:
		return
	# `_summary.is_showing()` already excludes every screen the escape raises (a section's brief,
	# a lost section's outcome screen and the epilogue) on exactly the same terms it excludes a
	# day's own summary and ending — nothing escape-specific to add here.
	# The title stays up, going to black, for the morning fade's first phase and the shot is put up
	# only under the black: a loss in that gap is remembered as one in the shot is.
	if is_instance_valid(_morning_fade):
		_focus_lost_in_the_shot = true
		return
	if _pause.is_open() or _title.is_open() or _walk_in.is_walking() \
			or (_summary and _summary.is_showing()):
		return
	# The beat a lost day holds on its cause asks for her attention as the summary after it does,
	# and runs on its own clock under `Main`: a pause opened over it would hide the beat while it
	# ran out behind the pause, and the beat, the newest child, would take the first press meant
	# for the pause.
	if _loss_hold and _loss_hold.is_running():
		return
	# Nor over the opening shot, which takes any key as its skip: the loss is remembered, and the
	# pause opens when the shot ends and play begins (`_on_opening_shot_finished()`). **A choice
	# beyond what was asked, open to the player's overturn.**
	if _in_the_opening_shot():
		_focus_lost_in_the_shot = true
		return
	# Nor over the beat her door holds the start of a day for: the pause opens when she steps out.
	if _door_opening and _door_opening.is_holding():
		_focus_lost_in_the_shot = true
		return
	_pause.open()

## A reload (`_reload_the_scene()`) frees this node and its children, including any symbol still
## parented here. A save change may still be waiting for IndexedDB: the held restart's deletion,
## or day 14's own save at the hand-over to the escape. Handed to the sitting (`_sitting`), which
## outlives the reload at the tree's root, the symbol shows across the reload and settles on
## whatever the reload builds, the title or the escape, with its minimums running the whole time —
## see `SaveIndicator`'s own doc. Only a symbol that is up needs moving; an idle child is freed with
## this node. A symbol already under the sitting stays there, even when idle, and the next boot
## adopts it again.
func _carry_the_save_symbol_over() -> void:
	if _save_indicator:
		_save_indicator.outlive_the_scene(_sitting)

## Takes the symbol the reloading `main` handed to the sitting, or builds one as this node's own
## child. Above every screen this boot goes on to build — see `SaveIndicator`'s own doc
## for why it is its own layer rather than a node on the pause screen, the day summary or the HUD.
func _raise_save_indicator() -> void:
	_save_indicator = SaveIndicator.carried(_sitting)
	if _save_indicator:
		return
	_save_indicator = SaveIndicator.new()
	_save_indicator.use_atlas(_sitting.atlas())
	add_child(_save_indicator)

## Every write goes through here. **It tells the symbol nothing**: `GameSave.write()` announces the
## save on `EventBus` and the `SaveIndicator` listens, so the symbol shows for exactly the saves that
## were meant to be kept (see `GameSave.write()`'s own doc for the runs and moments that draw
## nothing), and the browser's later answer reaches it even when a scene reload has freed this node
## first — a callback bound here would be dropped and leave the symbol shown for good.
func _save_now(day_under_way: bool, section_under_way := false) -> void:
	_save.write(_run, day_under_way, Callable(), section_under_way)

## Ends the game with exit status `code`: a failed authored scene's, and the scene's own ending of
## the game (`SceneRecipeRuntime`, handed this in `_author_the_scene()`). Goes to what `use_quit()` was
## handed when a test handed one, which is told only that the game ended.
func _end_with(code: int) -> void:
	if _quit_override.is_valid():
		_quit_override.call()
		return
	get_tree().quit(code)

## Says in one line why the run is not started on the settings asked for, before anything is built, and ends the game,
## which it answers. Where the game cannot end itself (a page) it says so and goes on with the game's own, which the
## readout names as such.
func _refuse_the_settings() -> bool:
	print("[Main] settings refused: %s" % config.settings_refusal())
	if not QuitOption.available(config):
		return false
	_end_with(1)
	return true

func _quit() -> void:
	if _session:
		_session.close()
	if _quit_override.is_valid():
		_quit_override.call()
		return
	get_tree().quit()
