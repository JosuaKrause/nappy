class_name ResistanceDirector
extends Node
## Places the day's resistance contact, and enforces the two things that make the subquest
## cost something: every contact is paid for in danger — a mark and a roadblock are guarded where
## they wait, and every other task but the neighbor's sets someone on her the moment she has done
## it — and a timed step expires.
##
## Deterministic from the run seed and the day, like everything else, so an alley that was
## safe on day 9 of this run is safe on day 9 of this run every time you replay it. The
## pattern is learnable; that is the difference between risk and a coin flip.
##
## **A task is one day.** `start_day()` only ever offers a chalk mark (or the finale) —
## `ResistanceSteps.for_day()` never hands back a perform step — and the perform half is
## activated the instant the mark is touched, by `_begin_step()` again, from
## `_on_contact_completed()`. So a mark placed at dawn and the task it unlocks a few seconds
## later share one `start_day()`'s worth of RNG and guard bookkeeping; nothing here waits for
## tomorrow.
##
## **The mark itself needs no physics-interpolation opt-out.** `ContactPoint` follows a rider on
## the physics tick (correctly interpolated, like the player), and this director's own `tick()`
## only ever relocates an unseen mark (`_move_the_mark()`) while it is beyond `NOTICE_RADIUS` —
## which exceeds the screen's own half-diagonal, so the jump is never on screen to be drawn
## sliding in the first place.

## How long the neighbor's walk home takes on day 10, from the moment her mark is touched: the
## director starts them this far from her door along the walk (`ResistanceDirector.
## _send_the_neighbor_home()`), and reaching the door is the deadline — walked home into the
## vans. Chosen, not measured, and open to overturn once the late days are timed: at
## `EventCatalogue.NEIGHBOR_WALK_SPEED` (46px/s) it is about eighty tiles of walk, which puts
## them several blocks out in the city on every city, while she, at twice that pace, can
## still meet them on their way in from anywhere she found the mark. A curfew day is 180s.
const NEIGHBOR_WALK_HOME_SECONDS := 55.0

## The day the first chalk mark can appear, and so the first day anything is guarded or any
## robber is set on her — nothing is offered before it.
const TRAP_FIRST_DAY := 6

## A mark is "seen" once she has actually noticed it — see `SEEN_DISTANCE` and
## `SEEN_DWELL_SECONDS` for what that takes — and only then does it stop following the player.
## Below that, moving it only when she is this far from it is what turns *"placed but never
## on screen"* into *"placed just off screen"* rather than *"placed wherever is convenient
## right now"*.
##
## The camera sits on her at zoom 2 over a 1280x720 viewport, so the visible world is
## 640x360: 320px to the edge sideways, 180px vertically (docs/EVENTS.md, "Everything
## arrives from off screen"). The half-diagonal — the worst case, a corner of the screen —
## is `sqrt(320² + 180²)` ≈ 367px. 400px sits just past that, so a mark placed or re-placed
## at this distance walks into view rather than appearing in it, the same reasoning M77 uses
## to site every arrival off screen (docs/DECISIONS.md, M77). Smallest reading of the
## player's own sentence, open to overturn: a single constant here is one edit to move it.
const NOTICE_RADIUS := 400.0

## How close she has to stand to a mark — on top of it being on screen — before it counts as
## noticed (M177, playtest 116: a mark whose tile merely swept across the camera fifteen tiles
## from where she stood used to freeze on that one frame, which is not the same claim as having
## seen it). The distance half of "near enough, for long enough, that walking away from it is a
## choice", and also of the player's own second pass on this milestone: *"they should only get
## pinned whenever you see them (and not at the edge of the screen really)"*.
##
## **Chosen below 180, the visible world's own vertical half-extent** (`NOTICE_RADIUS`'s own doc:
## the camera at zoom 2 over a 1280x720 viewport shows 320px sideways and 180px vertically from
## her). A circle of this radius is the shape the euclidean check actually draws, so the binding
## constraint is the *shorter* axis: at 150, any point inside the circle is on screen on **every**
## bearing, not merely a favourable one — the corner case a distance under the wider, 320px
## sideways half-extent would still have let through, sitting right at the top or bottom edge with
## little sideways offset. That makes "well inside the camera's view" a geometric guarantee rather
## than a typical case. It is not a guarantee of being in sight: in the joystick scheme a mark down
## and to one side within 150px can be under a corner its controls cover, which is what
## `_sight.call(at)` below (the visible area) answers, so the dwell does not run there.
## Felt, open to overturn against a played day.
const SEEN_DISTANCE := 150.0

## How long she has to hold `SEEN_DISTANCE` and on screen, continuously, before the mark is
## noticed — the time half of the same rule. A single frame is a tile sweeping past at the edge of
## a running stride; a second is long enough that walking past would not trigger it by accident
## while stopping to read a wall would. Felt, open to overturn.
const SEEN_DWELL_SECONDS := 1.0

## How many draws a guard's or a pursuer's placement tries before giving up: the points a
## courtyard mark's guard is drawn at in from the inner end (`_draw_guard_position_near_far_mouth()`)
## and the bearings a sent robber's arrival is drawn on (`_draw_arrival_position()`). Generous rather
## than tight; what bounds it at all is that a draw has to stop somewhere, and each caller says
## what happens when it does.
const TRAP_DRAW_LIMIT := 24

## How many times `_pick_reachable` redraws from its own pool when the draw itself lands on a
## solid body — checked after the draw rather than filtered out of the pool beforehand, so a pool
## with nothing obstructed in it draws exactly the index it always did; see `_pick_reachable`'s own
## doc for why. The same shape of budget as `TRAP_DRAW_LIMIT`.
const PICK_REACHABLE_REDRAW_LIMIT := 24

## The tile `_draw_reachable()` and the neighbor's start answer for "nothing qualified" — off the
## grid, since every real tile this director ever asks about is non-negative.
const NO_TILE := Vector2i(-1, -1)

## How long the man shouting stays and keeps shouting after day 6's note is handed over, before
## `_lingering_rider` actually leaves (M205, "the note costs, and the ordinary day" — the player,
## asked whether an instant handover should still cost something: "he keeps shouting for a bit").
## His field charges her exactly as any live `homeless_yeller`'s does for the whole delay, so
## walking away from him afterward costs rather than being free the instant the note changes hands.
##
## **Chosen so the total plateaus near an ordinary pass, not so it is timed to hit one.** Walking
## away from his core (`EventDef.core_within()`) at `Tuning.WALK_SPEED` clears his `outer radius`
## (210px, past which his source's `ExcitementSource.contribution_at()` answers zero) in a little
## over two seconds; this sits past that clearing point with a margin, so the total lands wherever
## the field's own falloff already plateaus rather than depending on catching an exact frame.
## `tests/probes/m205_note_handover.gd` measures the plateau at ~11.1 points awake and ~-3.2 asleep
## against an ordinary pass's own ~11.1/~-3.2 (`M174Pass.pass_net_averaged()` at 0px) — felt, open
## to overturn against a played day rather than against that printout.
const NOTE_HANDOVER_LINGER_SECONDS := 2.5

var _map: CityMap
## The day's events (`EventManager`), handed in by `setup()`: what every row the director puts in the
## street is spawned, moved and retired through, and what a placement asks of the day's plan. Null
## for none, the bare-map rigs that place on a map alone.
var _events: EventManager
## Today's streets as dawn left them (`DayStreets`), handed in by `setup()`: the day's region wall and
## doors. Null for none.
var _streets: DayStreets
## The fronts the story changes (`CityFronts`), handed in by `setup()`: day 8's burnt building and its
## door, and what the happenings change. Null for none.
var _fronts: CityFronts
## The world the marks and the happenings' cordon are drawn in (`WorldContext`), handed in by
## `setup()`.
var _world: WorldContext
## The art's pages the marks and the cordon draw from (`AtlasLibrary`), handed in by `use_atlas()`
## before `setup()` passes it on; null, a mark makes its own (`ContactPoint`).
var _atlas: AtlasLibrary
## Where a pursuer the director sends at her may start (`SpawnSiting`), handed in by `setup()`: the
## rules a start is held to and the searches that answer one (`_draw_arrival_position()`).
var _spawn_siting: SpawnSiting
## The walk's events (`WalkEvents`), the day's events' own (`EventManager.walk_events()`), from `setup()`.
var _walk: WalkEvents
## Builds a plan at a tile (`PlanBuilder`), the day's events' own (`EventManager.plan_builder()`),
## from `setup()`; null for a rig with no events.
var _builder: PlanBuilder
var _contact: ContactPoint
## The mark's own touched `ContactPoint`, once she has read it — kept alive rather than freed the
## instant `_begin_step()` activates the perform it unlocks, so `chalk_mark_touched.svg` keeps
## showing where she read it for the rest of the attempt (the player, asked whether a read mark
## should vanish at once or stay: "Stays crossed, until the day ends"), even when the task it
## unlocked expires. `start_day()` frees it, so it never survives a retry or the next day, and a
## day reads one mark at most, so no second one ever stands beside it. Null before a mark has been
## read this attempt.
var _read_mark: ContactPoint
## The `EventInstance` a perform step's contact rides on. Null for a pickup, the finale, or a
## `DOOR`/`PARK_SWING` step, all of which sit on a bare tile instead.
var _rider: EventInstance
var _step: ResistanceSteps.Step
## The `MastSites.Site.id` of the mast day 11's task was sent to, "" on every other step — kept so
## the touch silences the mast the arrow pointed at rather than whichever is nearest her then.
var _mast_id := ""

## The neighbor she did not reach, standing at her own door after the task expired — taken with the
## raid once she is not looking (`_take_the_neighbor_away()`). Null on every other day.
var _taken_neighbor: EventInstance
## Set only while a man shouting is lingering after the note is handed over — the delay before
## `EventInstance.leave_for_a_completed_task()` actually runs (M205, "he keeps shouting for a
## bit"). Null the rest of the time, including for every other kind of step.
var _lingering_rider: EventInstance
var _lingering_remaining := 0.0
var _elapsed := 0.0
var _day_length := 0.0
var _expired := false
var _day := 0

## **Two questions about her view** *(olive-hedgehog, inbox #598, the player: "off screen is not
## the same as visible -- the corners get removed for visible not for off screen")*. Both come from
## the day's one view, so the director holds no camera of its own: "has she seen it" is injected by
## `main` (`set_sight()`), and "would it be drawn in front of her", for everything the director
## places or removes, is the siting's (`SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`).
##
## `_sight` answers **"has she seen it"**: the day's one `VisibleView`
## (`EventManager.visible_view()`), the camera's view less, in the joystick scheme, the two
## bottom corners its controls cover *(inbox #581, the player: "everything should follow this
## (and treat it depending on the input mode)")*. It is asked twice: of a point for a chalk
## mark's notice dwell (`_track_sight_and_reposition()`), so a chalk mark under a covered corner
## is not seen and its notice does not run there; and of day 13's task guard's whole warning
## picture when the done task sets him on her (`_set_the_task_guard_on_her()`), so he never
## raises his hand under a covered corner or half past the view's edge. A rig may leave it unset
## — with no view, nothing is ever seen: the re-placement rule simply keeps running, which is
## also correct, since a mark nobody is watching for should never stop moving because of it, and
## the task guard is sent under a badge.
var _sight: VisibleView = null
## **"Would it be drawn in front of her"** is the siting's, over the camera's whole view, corners
## included in either scheme (`SpawnSiting.on_the_view()`): where a relocated mark, a waiting robber,
## a task target, a pursuer sent after her and day 10's raid may appear, and when a waiting robber or
## the taken neighbor may vanish. A thing under a covered corner is still drawn there, under the
## controls, so appearing or vanishing there is pop-in *(the same note: "I don't want any pop in")*.
## A rig whose siting has no view is never refused for being on screen.
## Whether the current pickup's mark has been seen this world-day. Sticky once true — see
## `_track_sight_and_reposition()`.
var _seen := false
## Seconds she has held `SEEN_DISTANCE` and on screen, continuously, toward `SEEN_DWELL_SECONDS`.
## Reset to zero the instant either condition breaks — see `_track_sight_and_reposition()`.
var _seen_dwell := 0.0
## The `alley_robbery` standing by the current mark, from `TRAP_FIRST_DAY`. Tracked so a
## relocation can retire it and `_maybe_set_a_trap` a fresh one near wherever the mark goes —
## never retired for any other reason: he stands until the day ends, whether or not the mark he
## guards has since been read, chased her or is merely standing there still asleep.
var _guard: EventInstance
## The guard day 13's roadblock task sets over its own contact (`_keeps_a_waiting_guard()`, the one
## task that does) — tracked apart from `_guard` so activating it, right behind the mark in the
## same `_on_contact_completed()` call, never retires the mark's own guard by mistake. Set as the
## task is placed, and re-placed off screen at the roadblock she approaches whenever she changes
## target (`_move_the_task_guard_to_her_target()`).
var _task_guard: EventInstance
## The roadblock `_task_guard` stands over, by the instance id the red arrow names a roadblock by
## (`_arrow_key`), or null when no guard stands over one.
var _task_guard_over: Variant = null
## Whether `_task_guard` stands in the band of the roadblock he is over, with a clear line to it
## (`_guards_the_roadblock()`), rather than on the ring past it a move takes when the band is in her
## view — one on the ring is moved again into the band once he can be.
var _task_guard_in_band := false
## The arrow's choice `_move_the_task_guard_to_her_target()` last answered, so a new one is answered
## the frame the arrow makes it rather than on the arrow's next clock.
var _task_guard_asked_for: Variant = null
## Whether the done task's order on `_task_guard` is held (`_set_the_task_guard_on_her()`): she has
## done the roadblock task while some of him is on the camera's view but not all of his warning is
## in her sight, so the order waits, asked again each tick (`tick()`), until he is wholly in sight
## or wholly off the view.
var _task_guard_order_held := false
## What the last search of `_move_the_task_guard_to_her_target()` that found him nowhere better read
## — the arrow's target, her tile and the way she faces, his tile and the day's blocking versions —
## so it is not run again, twice a second, until one of them changes **or `TASK_GUARD_RETRY_SECONDS`
## pass**: her view moves without any of those changing (the camera's look-ahead and smoothing ease
## on after she stops, and the joystick scheme's covered corners come and go), and the director
## holds no camera to key on. Empty when none has failed.
var _task_guard_found_nothing_for: Array = []
## Seconds since that search failed.
var _task_guard_found_nothing_age := 0.0
## How long a failed search stands before it is made again: longer than the camera takes to settle.
const TASK_GUARD_RETRY_SECONDS := 3.0
## **The way she came to each roadblock from, decided once** (inbox #1185 in gentle-owl): the roadblock's place
## (`_approach_key()`, the tile its body stands on) to the line from its body to her, as she stood
## the first frame it was drawn on screen while it was the roadblock she approached
## (`_note_her_approach()`). Keyed by the place its plan put it rather than by the instance, since a
## roadblock that streams out and back in is a new instance of the same plan. Which side of it the
## guard stands on reads it (`_approach_to()`), so the side does not change while she walks.
## Emptied with the day.
var _approaches := {}
## The stream the task guard's moves are drawn from — its own, seeded from the day's, so how often
## she changes target and how long a move waits on her view move nothing the day's own stream
## decides.
var _task_guard_moves: RandomNumberGenerator
## The RNG `start_day()` was handed, kept rather than re-drawn so a guard spawned later —
## when the mark moves, or when the mark's own touch activates today's perform step — still
## comes from the same day's stream a replay would reproduce.
var _rng: RandomNumberGenerator
## The player, handed in by `use_player()`, or null for none in the world — a rig's bare director.
var _player: Stroller
## The run this director belongs to (`RunState`): the resistance's progress and steps, the scars,
## the alleys of completed tasks. Handed in by `setup()`.
var _run: RunState
## What the story puts in the street besides the task — see `ResistanceHappenings`.
var _happenings := ResistanceHappenings.new()
## The run's catalogue (`setup()`).
var _rows: EventCatalogue = null
## The calendar the steps are offered from (`ResistanceSteps.Step`, chained mark to task by index):
## the run's own (`ResistanceSteps.all()`) unless a caller hands another (`use_steps()`).
var _steps: Array[ResistanceSteps.Step] = ResistanceSteps.all()

## Where this director writes its own account of what it placed and why, for the run log — handed
## in by `use_trace()` before `setup()`, which passes it on to the happenings; silent until then.
var _trace := RunTrace.new()

## Hands the director the trace its account is written to, before `setup()`: `main` hands the
## boot's run trace.
func use_trace(sink: RunTrace) -> void:
	_trace = sink

## Where this charges its time to the frame record, handed in by `main` (`use_frame_timing()`);
## the null sink until then.
var _timing := FrameTiming.new()

## Where the director charges its time to the frame record from now on (`_timing`): `main` hands
## it the sitting's, which is the null sink without a record.
func use_frame_timing(frame_timing: FrameTiming) -> void:
	_timing = frame_timing

## The signals the resistance reports on (`EventBus`'s script), so the bus it is handed has a class.
const _BUS := preload("res://src/autoload/event_bus.gd")
## The bus a contact on offer and a chalk mark noticed are said on, handed in by `use_bus()`; none,
## and the director tells nobody.
var _bus: _BUS

## Hands the director the bus it reports on, and on to its happenings, whose park cordon says she
## is shut in on it: `main` hands the `EventBus` autoload, before `setup()`. A bus is handed
## before the park is taken, since a cordon already standing is not handed one.
func use_bus(bus: _BUS) -> void:
	_bus = bus
	_happenings.use_bus(bus)

## Where she can get to from home today, for a walk the events started with none (`_reach()`): a
## rig's, which places on a map no walk was started over. Built the first time it is asked, and
## cleared in `start_day()`.
var _own_reach: DayReach = null
## The starts day 10's neighbor may be drawn from (`_send_the_neighbor_home()`), made by `setup()`.
var _neighbor_starts: NeighborStarts
## The two walk fields day 10's neighbor's walk is laid over (`_send_the_neighbor_home()`), kept as the
## day's draws shut more ground: over the sidewalks and crossings alone (the carriageways shut as
## well) and over every walkable tile. Made at the dawn that asks ahead for the neighbor's ground, or
## by the first walk laid, and let go in `start_day()`.
var _neighbor_walks: Array[KeptWalkField] = []
## **The ground she is sent to for the place being fixed**: the tile she stands on to touch the
## contact, named by whichever search fixed the place (the tile a pick was made on, the tile
## beside a mast's foot, the tile a roadblock is touched from, the frontage below a door, the
## neighbor's start), and asked at the one point a step's contact is stood (`_begin_step()`,
## `_she_can_be_sent_to()`). `NO_TILE` until a search names one, and a place no search named
## ground for is refused there.
var _ground := NO_TILE
## The ground she can be sent to, as asked so far today (`tile -> true`,
## `_she_can_be_sent_to()`): a place that passed keeps its way, since nothing drawn later reaches
## it, so the point that stands a contact does not ask again what the search before it asked.
## Emptied with the day.
var _cleared := {}
## Every alley mouth of `_mouths_of` (`_alley_mouths()`), built the first time a mark asks.
var _mouths: Array[Vector2i] = []
var _mouths_of: CityMap
## The tile each of those mouths puts its mark on, one step in (`_mark_tile_of()`), in the same
## order and built with them.
var _mark_tiles_of_mouths: Array[Vector2i] = []

## Hands the director the art's pages its marks and its happenings' cordon draw from — the city's
## own (`City.atlas()`), handed by `main` before `setup()`, which hands it on to the happenings. A
## director handed none draws each mark from a library of the mark's own.
func use_atlas(atlas: AtlasLibrary) -> void:
	_atlas = atlas

## Hands the director the map it places on, the run it belongs to, the day's events, today's
## streets, the fronts its tasks and happenings change and the world its marks are drawn in — the
## city's own, from `main`, or null for each but the map and the run for a rig that places on a map
## alone — the navigator its happenings move by — the city's own (`City.navigator()`), or one over the
## map (`Navigator.new(map)`) for a rig that hands none — and where a pursuer it sends may start:
## `spawn_siting`, the city's own, or, for a rig that hands none, one over `map` that sees the
## events' view and the streets' region where there are events and streets and neither where not.
## The walk's events and the plan builder are the events' own, or none for a rig with no events.
## `rows` is the run's catalogue, every row it sends, guards a mark with or reads a reach off.
func setup(rows: EventCatalogue, map: CityMap, run: RunState, events: EventManager,
		streets: DayStreets, fronts: CityFronts, world: WorldContext,
		navigator: Navigator = null, spawn_siting: SpawnSiting = null) -> void:
	_rows = rows
	_map = map
	_mast_door_points = PackedVector2Array()
	_run = run
	_events = events
	_streets = streets
	_fronts = fronts
	_world = world
	_walk = events.walk_events() if events else WalkEvents.new()
	_builder = events.plan_builder() if events else null
	var moves_by := navigator if navigator else Navigator.new(map)
	if spawn_siting:
		_spawn_siting = spawn_siting
	else:
		_spawn_siting = SpawnSiting.new(map, moves_by,
				events.visible_view if events else Callable(),
				streets.siting_region if streets else Callable())
	if events and not events.door_crossed.is_connected(_on_door_crossed):
		events.door_crossed.connect(_on_door_crossed)
	# A protest's placards point where this director's red arrow does (`_pointable_objective()`):
	# the day's events are handed the question rather than looking the director up.
	if events:
		events.use_protest_target(_pointable_objective)
	_neighbor_starts = NeighborStarts.new(map, _spawn_siting, NEIGHBOR_WALK_BAND_TILES,
			NEIGHBOR_CLEAR_OF_HER)
	_mark_drawn = _spawn_siting.ask_of_drawing(MARK_BOX)
	_guard_drawn = _spawn_siting.ask_of_drawing(GUARD_BOX)
	_task_drawn = _spawn_siting.ask_of_drawing(TASK_BOX)
	_happenings.use_trace(_trace)
	_happenings.setup(rows, map, _run, events, streets, fronts, world, _atlas, moves_by,
			_spawn_siting)

# -------------------------------------------------------------------- telling ---
# What the director says on its bus, one place a signal: with no bus handed (`use_bus()`) it tells
# nobody.

## That today's step has a contact on offer somewhere in the city.
func _tell_a_contact_is_on_offer() -> void:
	if _bus:
		_bus.resistance_contact_available.emit(_step.index)

## That she has noticed today's chalk mark.
func _tell_the_mark_was_seen() -> void:
	if _bus:
		_bus.resistance_mark_seen.emit(_step.index)

## Hands the director the player, and the contact she touches: whose position a mark is read from,
## a neighbor placed out of sight of and a task's arrow pointed from.
func use_player(player: Stroller) -> void:
	_player = player
	if _contact and is_instance_valid(_contact):
		_contact.use_player(player)

## Hands the director the day's answer about her view that is its own: `view`, what she can see
## (the notice dwell's, and the task guard's warning). Whether anything is anywhere in the camera's
## whole view (placing and removing's) is the siting's. See the docs on `_sight`.
func set_sight(view: VisibleView) -> void:
	_sight = view

## Hands the director the calendar it offers steps from, in place of the run's own
## (`ResistanceSteps.all()`): a step a later slice will build, such as one with a deadline, offered
## through the same `start_day()` and touch as every built step. The game never hands one.
## Every read of the calendar on the director goes through it, the placement pools included
## (`_step_of_kind()`); the day's planning does not, since the static `target_ground()` reads the
## run's own through `ResistanceSteps.narrow_target_on()`, so a handed step's route is not protected
## by the planning. An empty calendar is refused (an error, and the director keeps the calendar
## it had): nothing quietly falls back to the run's own, and a director that offers nothing is one
## that is never handed a step.
func use_steps(steps: Array[ResistanceSteps.Step]) -> void:
	if steps.is_empty():
		push_error("ResistanceDirector.use_steps() was handed an empty calendar; refused")
		return
	_steps = steps

func start_day(day: int, rng: RandomNumberGenerator, day_length: float) -> void:
	if _timing.is_on():
		var outer := _timing.enter(FrameTiming.RESISTANCE)
		_start_the_day(day, rng, day_length)
		_timing.leave(outer)
	else:
		_start_the_day(day, rng, day_length)

## The day's start, timed under `FrameTiming.RESISTANCE`.
func _start_the_day(day: int, rng: RandomNumberGenerator, day_length: float) -> void:
	_clear()
	# The mark she read, if any, stands crossed through until the day ends (`_read_mark`) — here,
	# and not in `_clear()`, which a task expiring mid-day also runs.
	if _read_mark and is_instance_valid(_read_mark):
		_read_mark.queue_free()
	_read_mark = null
	_elapsed = 0.0
	_day_length = day_length
	_expired = false
	_day = day
	_rng = rng
	_seen = false
	_seen_dwell = 0.0
	_guard = null
	_task_guard = null
	_task_guard_over = null
	_task_guard_in_band = false
	_task_guard_asked_for = null
	_task_guard_order_held = false
	_task_guard_found_nothing_for = []
	_task_guard_found_nothing_age = 0.0
	_task_guard_moves = null
	_approaches = {}
	_taken_neighbor = null
	_own_reach = null
	if _neighbor_starts:
		_neighbor_starts.forget()
	_neighbor_walks = []
	_cleared = {}
	# A fresh attempt at the day starts without the package, whether this is the first try
	# or a retry after a nerve — see _run.resistance().is_carrying_package().
	_run.resistance().put_down_package()
	_happenings.start_day(day, not _scene_task)

	var step := ResistanceSteps.for_day(day, _run.resistance().completed_steps(),
			_run.resistance().failed_steps(), _run.sabotage_available(), _steps)
	_begin_step(step, true)
	_ask_ahead_for_the_task_ground(step)

## **Asks at the dawn what the task behind the day's mark will ask of the whole city when she reads
## it** (and has the walk's reach flooded ahead where the draws shut more ground, which every
## task's placement asks of it): day 8's task, on a run that recorded no scar, is placed on a front day 3's fire could have
## caught on (`_fronts_a_fire_catches_on()`), the day's ground scanning every sidewalk tile of the
## city the first time that is asked, a hitch in the tick that reads the mark. The day's ground
## keeps its answer for the rest of the day (`RowGround.tiles_for()`) and what the scan reads (the
## closures, the held streets, the trees) is fixed at the dawn, so the answer the touch then gets
## is the one it would have worked out itself. **Day 10's neighbor** is laid over the carriageways as
## well (`_send_the_neighbor_home()`), and the map lists a tile type's tiles by scanning the city the
## first time they are asked, so the dawn lists the carriageway tiles too. `mark_step` is the step
## the dawn began; the burnt-front scan is not asked of a walk with no ground handed to it (a rig
## placing on a bare map), since the ground it would be asked of is made afresh at each call.
func _ask_ahead_for_the_task_ground(mark_step: ResistanceSteps.Step) -> void:
	if not mark_step or not mark_step.is_pickup:
		return
	# The touch places the task, asking the reach where it can be got to from home; the units drawn
	# as she walks shut more ground, so the reach is flooded ahead of the touch (`DayReach`).
	var reach := _walk.reach()
	if reach:
		reach.keep_flooded_ahead()
	var task := ResistanceSteps.by_index(mark_step.index + 1, _steps)
	# The neighbor's walk is laid over the carriageways as well (`_send_the_neighbor_home()`), and
	# the map lists a tile type's tiles by scanning the city the first time one is asked.
	if task and task.target_kind == ResistanceSteps.TargetKind.NEIGHBOR:
		_map.tiles_of_type(GameEnums.TileType.ROAD)
		_ask_ahead_for_the_neighbors_ground()
	if task and _walk.ground() and _stands_on_a_front(task):
		_fronts_a_fire_catches_on()
	# The row the touch rigs onto her route is asked for its ground now (`_rig_her_route_for()`).
	if task and _events and _rigged_row_of(task) != "":
		var ids: Array[String] = [_rigged_row_of(task)]
		_events.prepare_her_route_for(ids)
	# A mast put up near the mark (`_add_a_mast_near()`) asks where a region door could stand.
	if task and task.target_kind == ResistanceSteps.TargetKind.MAST:
		_doors_a_mast_keeps_clear_of()
	# A task with one place to be sent to, known at the dawn (a narrow target whose pool is one tile),
	# has a way from home to it confirmed in the touch's tick (`_she_can_be_sent_to()`), the units
	# along it drawn there: the work ahead draws them out first.
	if task and reach:
		var places := NarrowTargetPool.tiles(task, _map, null)
		if places.size() == 1:
			reach.keep_a_way_ahead_to(places[0])

## Whether `step`'s contact is placed on a front day 3's fire could have caught on
## (`_fronts_a_fire_catches_on()`): a scar-riding step of a run that recorded no scar for it.
## `_begin_step()` and the dawn's early ask (`_ask_ahead_for_the_task_ground()`) both read it, so
## the ask cannot warm a question `_begin_step()` stops asking (`_place_contact()` decides on its
## own SCAR branch).
func _stands_on_a_front(step: ResistanceSteps.Step) -> bool:
	return step.target_kind == ResistanceSteps.TargetKind.SCAR \
			and _recorded_scar(step.task_event_id) == Vector2.INF

## **A scene recipe's task** (`SceneRecipeRuntime`, `setup.task`; `docs/SCENE_RECIPES.md`): the
## day's own step, offered the way `start_day()` offers it, except that the chalk mark stands at
## `mark` rather than where the day's draw would put it. The mark stands **unread**: a scene starts
## her a short walk from it, and her touch reads it, so the task it unlocks is placed by the same
## `_begin_step()` a played day runs, from where she stands, with every refusal and every guard a
## played day has, and its arrow is drawn from that moment. *(The player, inbox #513, asked how a
## scene is built: "Recipes with live tasks"; inbox #555: "make them not start *on* the mark",
## answered "Unread, walk to it".)*
##
## `mark` is `Vector2.INF` on the last night, whose finale has no mark and is offered from dawn.
## `neighbor_start` pins day 10's neighbor's start to a tile the day's own draw
## (`_a_neighbor_start()`) could have made: the one target whose place is a draw over the whole city
## rather than a place near the mark or a fixed one, so a scene could not otherwise put it at the
## distance it means to test. `Vector2.INF` leaves the draw to the day.
##
## **What the day brings besides the task is not brought** (`ResistanceHappenings.start_day()`'s
## `with_its_events`): a recipe installs only what it selects, and the task is what this selects —
## the mark, its target, whatever the target rides on, the guards and the trap the task sets. The
## neighbor walking to work, the raid, the market and the column stay out; the park day 12's swing
## closes is the task's own answer and still closes.
##
## Answers every reason the request was refused, empty when the mark (or, on the last night, the
## task) is on offer.
func start_recipe_task(day: int, rng: RandomNumberGenerator, day_length: float, mark: Vector2,
		neighbor_start := Vector2.INF) -> Array[String]:
	_scene_task = true
	_scene_task_errors = []
	_pinned_mark = mark
	_pinned_neighbor = neighbor_start
	start_day(day, rng, day_length)
	_pinned_mark = Vector2.INF
	# The mark stands unread: reading it is her touch, which `_on_contact_completed()` answers by
	# placing the task exactly as a played day does. What that placement refuses is answered by
	# `scene_task_errors()`, since it happens after this returns.
	var errors := _scene_task_errors.duplicate()
	if errors.is_empty() and current_step() == null:
		errors.append("setup.task: day %d's task has nowhere to go in this scene" % day)
	return errors

## What a scene's task refused after `start_recipe_task()` returned: the placement of the task a read
## mark unlocks, which happens when she touches the mark. Empty while nothing is refused.
func scene_task_errors() -> Array[String]:
	return _scene_task_errors

## Set for the length of `start_recipe_task()`'s own `start_day()`, and kept for the day it starts:
## a scene's day is the authored one, never the day's own happenings.
var _scene_task := false
## What a scene's task refused: filled while `start_recipe_task()` runs, and again when she reads
## the mark and the task it unlocks is placed (`scene_task_errors()`).
var _scene_task_errors: Array[String] = []
## The mark `start_recipe_task()` pins, `Vector2.INF` once the mark is placed, and the neighbor's
## start it pins, which is never cleared: every neighbor draw for the rest of the scene takes that
## start or none (`_a_neighbor_start()`), so a second draw in one scene is refused against it.
var _pinned_mark := Vector2.INF
var _pinned_neighbor := Vector2.INF

## A scene's mark at `_pinned_mark`, on the same ground the day's own draw keeps a mark to
## (`_pick_reachable()` over `_marks()`): the centre of the tile one step in from an alley's
## mouth that is legal, unobstructed ground reachable from home. `Vector2.INF`, with the reason recorded, otherwise —
## a recipe's pin is refused rather than moved.
func _the_pinned_mark() -> Vector2:
	var tile := _map.world_to_tile(_pinned_mark)
	var refusal := ""
	if not _map.tile_to_world(tile).is_equal_approx(_pinned_mark):
		refusal = "is not a tile centre"
	elif not _is_mark_tile(_map, tile):
		refusal = "is not one tile in from an alley mouth"
	elif not _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, _spawn_siting.ask_of_ground(),
			_pinned_mark) or not _reachable_from_home(tile):
		refusal = "is not open ground reachable from home today"
	if refusal != "":
		_scene_task_errors.append("setup.task.mark %s %s" % [_pinned_mark, refusal])
		return Vector2.INF
	_ground = tile
	return _pinned_mark

## Places `step`'s own contact and offers it — a mark at dawn, or the perform half it unlocks a
## moment after being touched (`_on_contact_completed()`), which is what makes a task one day
## instead of two. `ResistanceSteps.TargetKind` decides how a non-pickup, non-finale step finds
## its own place: a fresh rider (`EVENT`), the run's own recorded scar (`SCAR`, falling back to
## a front day 3's fire could have caught on, burnt for it, when the run has none —
## `_burn_a_front_for_the_task()`), or a bare point this director
## computes itself (`ResistanceSteps.sits_on_a_bare_point()`).
##
## `at_dawn` is true from `start_day()` and false for the task a read mark activates, and decides
## what the guard's draw is kept clear of — see the comment above `_maybe_set_a_trap()`'s call.
func _begin_step(step: ResistanceSteps.Step, at_dawn: bool) -> void:
	_step = step
	_forget_the_arrow()
	if not _step:
		return
	_ground = NO_TILE

	var scar_instance: EventInstance = null
	var no_recorded_scar := false
	if _step.target_kind == ResistanceSteps.TargetKind.SCAR:
		# Decided from the run's own record, never from what happens to be streamed in: a scar
		# farther than `EVENT_STREAM_RADIUS` from wherever she reads the mark is not in the world
		# yet, and a dusk fire is always sited at least that far from where she finished day 3.
		no_recorded_scar = _stands_on_a_front(_step)
		scar_instance = _ride_the_recorded_scar(_step.task_event_id)
		if no_recorded_scar:
			# A run with no recorded scar still has a burnt building to go to: `_place_contact()` picks
			# a front day 3's fire could have caught on, and `_burn_a_front_for_the_task()`
			# below records the scar there and burns the building behind it — never a step with
			# nowhere to go, and never bare sidewalk.
			_trace.note("contact", ("step %d: no recorded scar for '%s' — a front the " +
					"fire could have caught on stands in for it") % [_step.index,
					_step.task_event_id])

	var neighbor: EventInstance = null
	# The mark she has just read, when this is the task it unlocks: the task is placed near it
	# (`NEAR_THE_MARK`). `Vector2.INF` at dawn, for a mark or the last night, which have none.
	var mark := Vector2.INF
	if _contact and is_instance_valid(_contact) and _contact.task_step() != null \
			and _contact.task_step().is_pickup:
		mark = _contact.global_position
	var her := _she_stands_at(mark)
	if _step.target_kind == ResistanceSteps.TargetKind.NEIGHBOR:
		if SPREAD_THE_NEIGHBOR and not at_dawn and _events and _player_position() != Vector2.INF \
				and not OS.has_environment("NJ_WHOLE"):
			_begin_the_neighbor_job(at_dawn, mark, her)
			return
		neighbor = _send_the_neighbor_home()
	_stand_the_contact(neighbor, scar_instance, no_recorded_scar, at_dawn, mark, her)

## The rest of `_begin_step()`: the contact stood where the search fixed its place.
func _stand_the_contact(neighbor: EventInstance, scar_instance: EventInstance,
		no_recorded_scar: bool, at_dawn: bool, mark: Vector2, her: Vector2) -> void:
	var at: Vector2
	# Day 13's roadblock is one the day placed, or one put across a section in place of what it held;
	# nothing is added in the walk (`_place_the_roadblock_near()`).
	var placed_row: EventInstance = null
	if _step.is_a_guarded_band:
		placed_row = _place_the_roadblock_near(mark)
	if scar_instance:
		at = scar_instance.global_position
	elif neighbor:
		at = neighbor.global_position
	elif _step.target_kind == ResistanceSteps.TargetKind.NEIGHBOR:
		at = Vector2.INF
	elif _step.is_a_guarded_band:
		at = placed_row.global_position if placed_row else Vector2.INF
	else:
		at = _place_contact(_step, _rng, mark)
	# Day 8's contact stands on the door of the burnt building, which is touched from the
	# frontage below it (`_the_door_behind()`).
	var door := Vector2.INF
	if at != Vector2.INF and _step.target_kind == ResistanceSteps.TargetKind.SCAR:
		door = _the_door_behind(at, her)
	# **The one point a step's contact is stood, whichever search fixed its place**: the ground
	# she is sent to (`_ground`) is asked by where it stands (`_she_can_be_sent_to()`), and
	# asked before the contact is stood. What a search already put in the street stays (a mast
	# near her, day 13's roadblock) or is retired on a refusal (day 10's neighbor). A place
	# whose search asked already has its answer kept; one that named no ground is refused.
	# **A refusal is a step with nowhere to go today**, as an empty pool is: no contact, no
	# arrow, the step neither done nor failed.
	if at != Vector2.INF and not _she_can_be_sent_to(_ground, her, _nothing_stands_on):
		_trace.note("contact", "step %d: no way stands to %s over ground that has drawn; it has no place"
				% [_step.index, "the place it was given" if _ground == NO_TILE
				else RunTrace.tile(_ground)])
		at = Vector2.INF
	# The task is placed (or has nowhere to go): no way is kept ahead for it any longer.
	if not _step.is_pickup and _walk.reach():
		_walk.reach().keep_no_way_ahead()
	if at == Vector2.INF:
		if neighbor:
			_events.retire(neighbor)
		# A scene's task says why in what `start_recipe_task()` answers instead.
		if not _scene_task:
			push_warning("resistance step %d has nowhere to go in this city" % _step.index)
		_step = null
		return

	# The contact this replaces is only ever the mark she has just read, activating the task right
	# behind it in this same call (`start_day()` clears everything else first). It stays standing
	# as `_read_mark`, crossed through, rather than being freed: the player, asked whether a read
	# mark should vanish at once or stay, "Stays crossed, until the day ends". Anything else is
	# freed.
	if _contact and is_instance_valid(_contact):
		if _contact.task_step() != null and _contact.task_step().is_pickup:
			_read_mark = _contact
		else:
			_contact.queue_free()
	_contact = ContactPoint.new()
	_contact.use_atlas(_atlas)
	_contact.use_player(_player)
	if neighbor:
		_rider = neighbor
		_contact.ride(_step, neighbor, Vector2.ZERO)
	elif scar_instance:
		_rider = scar_instance
		_ride_to_the_door(scar_instance, door)
		at = _contact.global_position
	elif _step.is_pickup or ResistanceSteps.sits_on_a_bare_point(_step):
		_contact.setup(_step, at)
		_shape_the_touch(_contact, _step)
	else:
		var task_def := _rows.by_id(_step.task_event_id)
		if not task_def:
			push_warning("resistance step %d rides on unknown event '%s'"
					% [_step.index, _step.task_event_id])
			_step = null
			_contact = null
			return
		_rider = placed_row if _step.is_a_guarded_band else _events.spawn_extra(task_def, at)
		if no_recorded_scar:
			_burn_a_front_for_the_task(_rider)
		if _step.target_kind == ResistanceSteps.TargetKind.SCAR:
			_ride_to_the_door(_rider, door)
		else:
			_contact.ride(_step, _rider, Vector2.ZERO)
		at = _contact.global_position
	_contact.completed.connect(_on_contact_completed)
	# A mark on the ground belongs under everything that stands on it, including her, standing on it
	# to read it.
	_world.add_entity(_contact, DrawLayer.Layer.GROUND_MARKS)
	# Where several places answer, the arrow starts on the one the contact was placed on, and
	# `tick()` moves it to the closest on foot once the first sweep has finished.
	if ResistanceSteps.answers_at_several_places(_step):
		_arrow_key = _contact_key()
	_tell_a_contact_is_on_offer()
	_trace.note("contact", "step %d on offer at %s" % [
		_step.index, RunTrace.tile(_map.world_to_tile(at))])
	if mark != Vector2.INF:
		var target := red_arrow_target()
		if target == Vector2.INF:
			target = _rider.global_position if _rider else at
		_trace.note("contact", "step %d stands %.0fpx from the mark it was read at" % [
			_step.index, mark.distance_to(target)])

	# A guard stands where a mark or a roadblock waits (`_keeps_a_waiting_guard()`). Every other task
	# but the neighbor's is not guarded where it waits at all: its trap comes to her once she has
	# done it (`_sets_a_trap_on_her()`), from wherever she did. The neighbor does not wait — they are
	# walking home — so a robber at the spot they set out from would guard nothing.
	#
	# **At dawn her position is not yet today's.** `main.gd` starts the resistance before it resets
	# her, so `_player_position()` still answers where the previous attempt left her — often right
	# beside this same mark, if its robber caught her — and the camera the siting asks is still
	# there too. A candidate refused on either still spends its draws from `_rng`, which moves the
	# guard and every later draw of the day, the task her reading the mark places included. So
	# a dawn guard — only ever a mark's, since the last night's door, the one task offered at dawn,
	# is not guarded — is kept clear of the doorstep, where the day starts her, and never asked
	# about the screen: the day's draws follow from the run seed and the day alone, a retry
	# included. And from where she steps out, `CityMap.stepping_out_position()`, by his clearance
	# (`EventScheduler.clearance_around_her()`), so no warning shows over her on her first frame.
	# A guard placed the instant she reads a mark asks her live position and the screen, which the
	# route she walked decides.
	#
	# **A roadblock is guarded from its body, not from the point beside it**: she completes it from
	# anywhere within `_body_touch_reach()` of the body's own centre
	# (`ContactPoint.touches_the_body()`), and the guard's band is worked out from that.
	if _keeps_a_waiting_guard(_step):
		var guarded_at := at
		var guarded_reach := _contact.touch_reach()
		var approach := Vector2.ZERO
		if _rider and ContactPoint.has_a_body(_rider) and _step.target_kind \
				== ResistanceSteps.TargetKind.EVENT:
			guarded_at = _rider.body_position()
			guarded_reach = _body_touch_reach(_rider)
			if _step.is_a_guarded_band:
				_note_her_approach(_rider)
				approach = _approach_to(_rider, _player_position())
		if at_dawn:
			_maybe_set_a_trap(_day, _rng, guarded_at, _step.is_pickup,
					_map.doorstep_world_position(), false, guarded_reach, Vector2.ZERO,
					_map.stepping_out_position())
		else:
			_maybe_set_a_trap(_day, _rng, guarded_at, _step.is_pickup, _player_position(), true,
					guarded_reach, approach)
		if not _step.is_pickup and _task_guard and _rider:
			_task_guard_over = _rider.get_instance_id()
			_task_guard_in_band = _step.is_a_guarded_band \
					and _guards_the_roadblock(_task_guard.global_position, _rider)
			_task_guard_moves = RandomNumberGenerator.new()
			_task_guard_moves.seed = hash("%d:%d:task-guard-moves" % [_rng.seed, _day])

## How far from a body's own centre a touch of it counts (`ContactPoint.body_reach()`): 110px for a
## roadblock (60 + 14 + 36), 72px for the van (22 + 14 + 36).
static func _body_touch_reach(instance: EventInstance) -> float:
	return ContactPoint.body_reach(instance)

## **Every task's contact stands on the thing itself, and the red arrow ends there** *(the player:
## "the red arrows should point to the actual item -- however, the radius of acceptance should be
## big enough to be possible to do" · "No! Never besides the item! Where does that come from? This
## doesn't make any sense")*, replacing M181 slice two's contacts beside the item — a mast's foot
## touched from the tile beside it, the station door from the pavement in front of it, the swing's
## tile centre, a district door's middle tile. How a bare-point task is touched, per kind:
##
## - **day 9's district door** is crossed, not touched (`ContactPoint.by_crossing`;
##   `_on_door_crossed()`): *"Should trigger on the action not on a proximity test"*;
## - **day 11's mast** within its body reach (`ContactPoint.body_reach()`'s sum for the pole: 6 + 14
##   + 36 = 56px from the foot), so she completes it from any side before she is stopped by it;
## - **day 12's swing** by her body overlapping the ellipse at its base (`Prop.swing_frame_base()`,
##   centred on `CityMap.swing_position()`, the bottom centre the frame is drawn standing on, its
##   semi-axes half the frame's picture's width and half its height, so it spans the picture):
##   *"Not the drawn swing. Place an ellipse at its base. That's the area to touch"*;
## - **the last night's station door** within `DOOR_REACH` of the door point on the facade, the rule
##   every door takes (sandy-egret: "the acceptance radius centered at the door should have a large
##   enough radius for half the sidewalk to be covered"; merry-koala).
func _shape_the_touch(contact: ContactPoint, step: ResistanceSteps.Step) -> void:
	match step.target_kind:
		ResistanceSteps.TargetKind.DOOR:
			contact.complete_by_crossing()
		ResistanceSteps.TargetKind.MAST:
			contact.complete_within(_rows.mast().solid_reach()
					+ Tuning.PLAYER_BODY_RADIUS + ContactPoint.REACH)
		ResistanceSteps.TargetKind.PARK_SWING:
			var base := Prop.swing_frame_base()
			contact.complete_on_ellipse(base)
			contact.complete_within(base.x + Tuning.PLAYER_BODY_RADIUS)
		ResistanceSteps.TargetKind.STATION_DOOR:
			contact.complete_within(DOOR_REACH)

## Where the run recorded its scar `scar_id` (`RunState.attempt_spend().scars()`), or `Vector2.INF` when it never
## recorded one — a run started at a later day (`--day 8`), or a day 3 whose fire found no site
## even at dusk.
func _recorded_scar(scar_id: String) -> Vector2:
	return _run.attempt_spend().scar_position(scar_id)

## The instance standing at the run's own recorded scar for `scar_id`, put in the world now and kept
## there for the rest of the day wherever she walks, or null when the run never recorded one
## (`_recorded_scar()`). The scheduler re-places the same def at the scar every day after
## `since_day` (`DawnScars`), and that plan is what this rides
## (`EventManager.keep_live()`): she may read the mark from anywhere in the city, far outside the
## streaming radius, and walk away from the shell again afterwards, and neither may leave the
## contact riding nothing. A scar today has no plan for (one recorded on this same day) gets an
## instance of its own at the recorded position instead.
func _ride_the_recorded_scar(scar_id: String) -> EventInstance:
	var at := _recorded_scar(scar_id)
	if at == Vector2.INF or not _events:
		return null
	var shell := _events.keep_live(scar_id, at)
	if shell:
		return shell
	var def := _rows.by_id(scar_id)
	return _events.spawn_extra(def, at) if def else null

## Day 8's task on a run with no recorded scar, once its `burnt_shell` stands at a front
## (`_fronts_a_fire_catches_on()`): records the scar there, exactly as day 3's fire would have, and
## has `CityFronts.mark_the_burnt_frontage()` burn the building behind it now, so the building she is
## sent to is burnt when she gets there. Nothing else a fire does is done: no block moves along its
## arc, since no fire burned.
##
## **Safe on a retry.** A lost day gives the scars back to their dawn copy
## (`RunState.run_parts().give_back()`), and the retry's dawn dresses every building
## again before this runs, so a lost attempt leaves neither a scar nor a burnt building behind it.
## On a won day the scar is kept, stamped with day 8 (`RunState.add_scar()`), so the scheduler
## stands the shell there again from day 9 on and every later dawn burns the same building, as it
## would after a real fire.
func _burn_a_front_for_the_task(shell: EventInstance) -> void:
	_run.add_scar(_step.task_event_id, shell.global_position)
	_fronts.mark_the_burnt_frontage()

## How far day 8's touch reaches from the burnt building's door: the whole tile of sidewalk in
## front of the door, its bottom corners included. *(sandy-egret: "or better to the door but the
## acceptance radius centered at the door should have a large enough radius for half the sidewalk
## to be covered".)* The sidewalk is two tiles (`Tuning.SIDEWALK_WIDTH`), so its near half is the
## one frontage-lane tile below the door; the door's point (`CityFronts.way_in_behind()`) is the middle
## of the ground-floor tile above it, so that tile's far corners are half a tile across and a tile
## and a half down — √(16² + 48²) ≈ 50.6px. Straight in front of the door that reaches 2.6px
## past the line between the frontage lane and the kerb lane and no further, so the kerb lane's far
## side and the street never count. A way in on a column line rather than a column's middle (a
## storefront pair, a portico on an even-width front) covers the frontage lane a tile either side
## of the line, less those two tiles' outer far corners.
const DOOR_REACH := Tuning.TILE_SIZE * sqrt(0.5 * 0.5 + 1.5 * 1.5)

## Day 8's contact: it rides the burnt shell `shell` (so `rider_alive()` keeps answering for it) but
## stands on `door`, the door of the building behind it or the facade that stands in for it
## (`_the_door_behind()`), and reaches `DOOR_REACH` from there. The shell has no body and draws
## nothing, so the door is where the task *is* — *"the building is what needs to be burnt, not an
## object next to the building"*.
func _ride_to_the_door(shell: EventInstance, door: Vector2) -> void:
	_contact.ride(_step, shell, door - shell.global_position)
	_contact.complete_within(DOOR_REACH)

## **Where day 8's contact stands for a burnt shell at `shell_at`, and the ground it is touched
## from** (`_ground`): the door of the building behind the shell (`CityFronts.way_in_behind()`),
## where some frontage within `DOOR_REACH` of it is ground she can be sent to
## (`_frontage_she_can_be_sent_to()`); otherwise the facade point straight behind the shell, one
## tile north of it, which `DOOR_REACH` covers from the shell's own frontage-lane tile the same
## way, and the frontage below that. `her` is where she stands, `Vector2.INF` for nowhere. Draws
## nothing from `_rng`, so the day's later draws are unmoved.
##
## **A burnt building none of whose frontage she can be sent to keeps its contact on the facade
## all the same** (`OUT_OF_REACH`): its place is where the fire burned, not a pick, so there is no
## next place to take, and a task that cannot be done that day is one the day survives.
func _the_door_behind(shell_at: Vector2, her: Vector2) -> Vector2:
	var door := _fronts.way_in_behind(shell_at) if _fronts else Vector2.INF
	if door != Vector2.INF:
		_ground = _frontage_she_can_be_sent_to(door, her)
		if _ground != NO_TILE:
			return door
		_trace.note("contact", ("step %d: the burnt building's door at %s has no ground " +
				"within reach today — the facade behind the shell stands in")
				% [_step.index, RunTrace.tile(_map.world_to_tile(door))])
	door = shell_at + Vector2.UP * Tuning.TILE_SIZE
	_ground = _frontage_she_can_be_sent_to(door, her)
	if _ground == NO_TILE:
		_ground = OUT_OF_REACH
	return door

## The ground named for a contact she cannot be sent to today and that stands all the same
## (`_the_door_behind()`): off the grid, like `NO_TILE`, and the one ground
## `_she_can_be_sent_to()` passes unasked.
const OUT_OF_REACH := Vector2i(-2, -2)

## **The frontage she can be sent to for the door point `door`**: the first of the frontage-lane
## tiles within `DOOR_REACH` of it she can stand on today (`_frontage_below()`) that
## `_she_can_be_sent_to()` passes from where she stands (`her`), or `NO_TILE` when none does.
func _frontage_she_can_be_sent_to(door: Vector2, her: Vector2) -> Vector2i:
	for tile in _frontage_below(door):
		if _she_can_be_sent_to(tile, her, _can_be_stood_on_even_if_held):
			return tile
	return NO_TILE

## **The frontage she can stand on within `DOOR_REACH` of the door point `door` today**: of the
## three frontage-lane tiles the reach covers — the one straight below the door and the one either
## side of it, those whose centre lies within `DOOR_REACH` (50.6px) of the door's point — the ones
## that are ground every contact here keeps (`SpawnSiting.HELD_CONTACT_GROUND`) and reachable
## from home, the one below the door first. An
## entrance door
## stands on a column's middle, so all three are 45px away; a storefront door stands on the seam
## between two tiles, where they are 35.8px, 35.8px and 57.7px away and the third is dropped.
## **A held segment is not a refusal**: a street held for the day (a region door's, the one round
## her block, one a hard seal or a region wall holds) is held so no *row* is sited on it, and it is
## ground she walks on like any other (`allow_held`, as day 9's door is placed), so a door on one
## is still the door. The shell's own tile is not what is asked, since the door can
## stand several columns from the shell along the front.
func _frontage_below(door: Vector2) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var frontage := _map.world_to_tile(door) + Vector2i.DOWN
	for across: int in [0, -1, 1]:
		var tile: Vector2i = frontage + Vector2i(across, 0)
		if door.distance_to(_map.tile_to_world(tile)) <= DOOR_REACH \
				and _can_be_stood_on_even_if_held(tile) and _reachable_from_home(tile):
			found.append(tile)
	return found

## Whether `tile` is ground a contact on a held street keeps
## (`SpawnSiting.HELD_CONTACT_GROUND`): legal ground, a street held for the day included, with no
## body standing on it.
func _can_be_stood_on_even_if_held(tile: Vector2i) -> bool:
	return _spawn_siting.allows_every(SpawnSiting.HELD_CONTACT_GROUND,
			_spawn_siting.ask_of_ground(), _map.tile_to_world(tile))

## Day 3's fire, whose own siting rules `_fronts_a_fire_catches_on()` reuses.
const FIRE_ROW := "burning_building"

## The ground day 8's task stands on when the run never recorded a scar: every front day 3's fire
## itself could be sited on (`RowGround.tiles_for()` with `burning_building`'s own
## `AT_THE_FRONT`), each with a building directly north of it to burn. Asked of the day's ground,
## which the walk's events hand on from dawn (`WalkEvents.ground()`); a rig whose walk no dawn
## planned has none, and is answered by a ground made here (`EventScheduler.row_ground()`).
func _fronts_a_fire_catches_on() -> Array[Vector2i]:
	var fire := _rows.by_id(FIRE_ROW)
	if not fire:
		return []
	var ground := _walk.ground()
	if not ground:
		ground = EventScheduler.row_ground(_map)
	return ground.tiles_for(fire)

## The guard. From `TRAP_FIRST_DAY` no chalk mark is ever placed without one, nor day 13's
## roadblock (`_keeps_a_waiting_guard()`) — a robber drawn from the band `alley_robbery`'s own
## numbers fix, so *always guarded* stays survivable instead of a guaranteed lost day. Every other
## task but the neighbor's gets `_set_the_trap_on_her()` instead, and the neighbor neither: see
## `_begin_step()`.
##
## **A chalk mark's own guard (`for_mark`) stands about two-thirds through its alley**, counted
## from the end nearer the mark (`_guard_two_thirds_through()`): *"the robber should be 2/3rds
## through the alley not pressed against the edge of it"* · *"the main reason for this is so the
## robber is not at the edge of the alley which makes him easier visible and easier to avoid"*
## (minty-hedgehog, statement 3), and, asked where he stands in an alley too short for two-thirds
## and 176px from the mark both, *"Two-thirds wins"* (quiet-yak, inbox #471). In a courtyard's passage he
## stands at the courtyard's inner end (`_draw_guard_position_near_far_mouth()`). The roadblock's
## guard keeps a band between `core_within() + reach` and `notice_within() + reach` round its own
## contact, on a spot with a clear line to it (`_roadblock_guard_spot()`). **`reach` is the
## contact's own**: a roadblock is touched
## from any side of its body, so it is guarded from the body's centre with `_body_touch_reach()`
## (`_begin_step()`). The band is worked out from the reach — nearer than
## `core_within() + reach` a touch from the edge of the reach can land her inside his catch, and
## past `notice_within() + reach` no touch can wake him — so a wider reach with a narrower one's
## band is a guard standing nearer the ground she completes from than the band means.
##
## **Retires only the guard of the same kind this replaces.** `_guard` (the mark's own) and
## `_task_guard` (the roadblock's, at its own contact) are separate, so reading the mark, which
## activates the task right behind it in the same `_on_contact_completed()` call, never takes the
## mark's guard
## out of the day: he stays, asleep, awake or chasing, until the day ends. A relocation of an unread
## mark (`_move_the_mark()`) is the one thing that retires him early, and it never runs while he is
## awake or any part of him is on her screen (`_track_sight_and_reposition()`). A task's guard is
## placed here once, as the task is, and from then on only `_move_the_task_guard_to_her_target()`
## re-places him.
##
## **`her` and `on_screen_matters` are the caller's to give**: at dawn the doorstep and `false`,
## since her own position and the camera are still the previous attempt's (`_begin_step()`); in
## the day, her live position and `true`, for the roadblock's guard placed as she reads its mark and for
## `_move_the_mark()`'s relocation.
##
## **His spot is looked for on ground whose units have drawn**, with no draw of its own. A guard
## is set for a mark or a roadblock she is sent to, and stands inside the alley of a mark and at
## most `task_guard_farthest()` from a roadblock. **A place fixed beyond the ground drawn round
## her** has the units round it drawn as it is confirmed, out to `Tuning.EVENT_DRAW_AHEAD`
## (`_she_can_be_sent_to()`), and a roadblock swapped in has its section's surroundings drawn
## (`EventManager.swap_in_a_section()`). **A place fixed inside the ground drawn round her** is a
## roadblock her paths reach where she read the mark, round which the units have drawn as far as
## it was looked for and `Tuning.EVENT_DRAW_AHEAD` beyond (`_place_the_roadblock_near()`), or a
## mark moved near her (`_move_the_mark()`), within the stream radius of her as a roadblock he
## follows her to is, where every unit has drawn.
func _maybe_set_a_trap(day: int, rng: RandomNumberGenerator, at: Vector2, for_mark: bool,
		her: Vector2, on_screen_matters: bool, reach := ContactPoint.REACH,
		approach := Vector2.ZERO, start := Vector2.INF) -> void:
	if day < TRAP_FIRST_DAY:
		return
	var robbery := _rows.mark_guard() if for_mark else _rows.task_guard()
	if not robbery:
		return
	var existing: EventInstance = _guard if for_mark else _task_guard
	if existing and is_instance_valid(existing):
		_events.retire(existing)
	if for_mark:
		_guard = null
	else:
		_task_guard = null
	var guard_at := _guard_position(rng, at, for_mark, her, on_screen_matters, reach, approach,
			true, start)
	var placement := "band"
	if for_mark:
		placement = "two-thirds in" if not _through_alley_span(at).is_empty() \
				else "courtyard's inner end"
	var kind := "chalk mark" if for_mark else "task"
	if guard_at == Vector2.INF:
		# **No trap is better than a trap in a wall.** Every spot along the alley (or the far
		# end and every draw in from it) found nowhere walkable at all — every one of them
		# a building, a held segment, the home block or in view of her — so the contact goes out
		# unguarded today rather than guarded by a robber stuck for ever where nobody can ever
		# meet him. `docs/DECISIONS.md`, M100, "The guard robber is placed inside a building,
		# where he is stuck for ever".
		_trace.note("roll", "%s unguarded: no walkable ground for the robber in %d draws"
				% [kind, TRAP_DRAW_LIMIT])
		return
	_trace.note("roll", "%s guarded (%s): robber %.0fpx away"
			% [kind, placement, at.distance_to(guard_at)])
	if for_mark:
		_guard = _events.spawn_extra(robbery, guard_at)
	else:
		_task_guard = _events.spawn_extra(robbery, guard_at)

## Where `_maybe_set_a_trap()` stands a guard for the contact at `at`, without spawning him: for a
## chalk mark, two-thirds through its alley (`_guard_two_thirds_through()`) or at a courtyard's inner
## end (`_draw_guard_position_near_far_mouth()`); for the roadblock, `_roadblock_guard_spot()`, in
## its band with a clear line to it. All measured from the contact's own `reach` (see
## `_maybe_set_a_trap()`). A mark stands only on a mark tile (`_marks()`; a recipe's pin off one is
## refused, `_the_pinned_mark()`), and every mark tile is in a through-alley or past a courtyard's
## passage, so a point on neither has no guard, as `_guard_spot()` answers off an alley. Every
## candidate is refused within his `EventDef.notice_within()` of `her`, **at dawn within his
## `EventScheduler.clearance_around_her()` of `start` too, where she steps out**
## (`CityMap.stepping_out_position()`, 261px for the robber: the doorstep tile `her` is a step off
## it, and the warning over her is raised at the clearance, not the notice), and, with
## `on_screen_matters`, where he would be drawn in her view (brisk-wombat, "a robber also
## appeared out of nowhere and instakilled me"): his spot is worked out from the contact
## alone, so those refusals are what keep him off her. `Vector2.INF` when no candidate
## qualifies. Split out so a move of the roadblock's guard
## (`_move_the_task_guard_to_her_target()`) can ask where he would stand without spawning him.
## `approach` and `near_side_too` are the roadblock's alone (`_roadblock_guard_spot()`): the
## way she comes to it, and true for the guard placed with the task, false for a move of the
## guard already there, which is how `_move_the_task_guard_to_her_target()` asks.
func _guard_position(rng: RandomNumberGenerator, at: Vector2, for_mark: bool, her: Vector2,
		on_screen_matters: bool, reach := ContactPoint.REACH, approach := Vector2.ZERO,
		near_side_too := true, start := Vector2.INF) -> Vector2:
	if not for_mark:
		return _roadblock_guard_spot(rng, at, reach, her, approach, on_screen_matters,
				near_side_too)
	var robbery := _rows.mark_guard()
	var min_distance := robbery.core_within() + reach
	var max_distance := robbery.notice_within() + reach
	var her_refuse_within := robbery.notice_within() if her != Vector2.INF else 0.0
	var start_refuse_within := EventScheduler.clearance_around_her(robbery)
	var span := _through_alley_span(at)
	if not span.is_empty():
		return _guard_two_thirds_through(at, span, min_distance, her, her_refuse_within,
				on_screen_matters, start, start_refuse_within)
	var far := _far_alley_mouth(at)
	if far != Vector2.INF:
		return _draw_guard_position_near_far_mouth(rng, at, far, min_distance, max_distance,
				her, her_refuse_within, on_screen_matters, start, start_refuse_within)
	return Vector2.INF

## **Where the roadblock's guard stands**, for a roadblock whose body is at `body`, touched from
## within `reach` of it (`_body_touch_reach()`): a tile's centre in the band round the body that
## `_maybe_set_a_trap()` describes — from `core_within() + reach`, so no touch lands her in his
## catch, to `notice_within() + reach`, past which no touch can wake him — with **a clear line to
## the body** (`CityMap.clear_line()`), since he notices her only along one *(leafy-puffin, inbox
## #648: "yes noticing needs a clear line")* and a guard behind a building from the roadblock guards
## nothing.
##
## **On the far side of the roadblock from the way she comes** (inbox #1185 in gentle-owl): `approach` points from
## the body toward where she approaches it from (`_approach_to()`), and a spot counts as the far side
## where it lies on the other side of the body from that, so she reaches ground she can touch the
## roadblock from before she comes near him. Which side she comes from decides whether he notices her
## (`docs/NARRATIVE.md`). Nothing is flooded or checked for a way past him: the side is the rule.
## Within the band an `ALLEY` tile first, as the row's own placement is, then any other, each drawn
## from `rng`.
##
## Refused, as every guard's ground is, where he may not stand (`SpawnSiting.CONTACT_GROUND`: not
## walkable, closed, held, on the home block, in a walled alley, or under a standing body) — within
## `EventDef.notice_within()` of `her`, and, when `on_screen_matters`, anywhere any part of him
## would be on screen (`SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`, over `GUARD_BOX`).
##
## **Where no spot of the band passes, the ring just past it**, a tile at a time out to
## `task_guard_farthest()`, nearest ring first, on the same terms: the band can be wholly in her
## view when she stands beside the roadblock, and the street through it runs on past the view's
## edge. *(inbox #651 in lilac-marmot: "We can move the guard around offscreen as much as we want.
## If we need to move multiple times so be it".)* On the ring no touch is within his notice; the
## task sets him on her when she has done it, wherever he stands (`_set_the_task_guard_on_her()`).
##
## **Where the far side has no spot at all**, `near_side_too` decides: true, for the guard placed
## with the task, the near side is drawn from the same way, and the run log says so; false, for a
## move, `Vector2.INF`, and he stays where he is, to be set on her when she has done the task.
## `Vector2.INF` too when no spot qualifies at all. With `approach` zero (a rig with no one to come
## from) every spot is the far side.
func _roadblock_guard_spot(rng: RandomNumberGenerator, body: Vector2, reach: float, her: Vector2,
		approach: Vector2, on_screen_matters: bool, near_side_too := true) -> Vector2:
	var robbery := _rows.task_guard()
	var nearest := robbery.core_within() + reach
	var band_edge := robbery.notice_within() + reach
	var ground := _spawn_siting.ask_of_ground(GUARD_BOX)
	# [far alleys, far band, near alleys, near band]
	var pools: Array = [[], [], [], []]
	var beyond := [{}, {}]
	var centre := _map.world_to_tile(body)
	var farthest := task_guard_farthest(_rows, reach)
	var span := ceili(farthest / Tuning.TILE_SIZE)
	for dy in range(-span, span + 1):
		for dx in range(-span, span + 1):
			var tile := centre + Vector2i(dx, dy)
			var spot := _map.tile_to_world(tile)
			var distance := spot.distance_to(body)
			if distance < nearest or distance > farthest:
				continue
			if not _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, spot):
				continue
			if her != Vector2.INF and spot.distance_to(her) <= robbery.notice_within():
				continue
			if on_screen_matters and not _spawn_siting.allows(
					SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, ground, spot):
				continue
			if not _guards_along_a_clear_line(spot, body):
				continue
			var side := 0 if _on_the_far_side(spot, body, approach) else 1
			if distance <= band_edge:
				var alley := 0 if _map.tile_at(tile) == GameEnums.TileType.ALLEY else 1
				(pools[side * 2 + alley] as Array).append(spot)
				continue
			var ring := int((distance - band_edge) / Tuning.TILE_SIZE)
			var rings: Dictionary = beyond[side]
			if not rings.has(ring):
				rings[ring] = []
			(rings[ring] as Array).append(spot)
	var ordered: Array[Vector2] = []
	for side in 2 if near_side_too else 1:
		var side_pools: Array = [pools[side * 2], pools[side * 2 + 1]]
		var rings: Dictionary = beyond[side]
		var out := rings.keys()
		out.sort()
		for ring: int in out:
			side_pools.append(rings[ring])
		for pool: Array in side_pools:
			_shuffle(pool, rng)
			for spot: Vector2 in pool:
				ordered.append(spot)
		if side == 0 and not ordered.is_empty():
			return ordered[0]
	if ordered.is_empty():
		return Vector2.INF
	_trace.note("roll", "no spot on the far side of the roadblock from her takes its guard; "
			+ "he stands on her side, %.0fpx from it" % ordered[0].distance_to(body))
	return ordered[0]

## Whether `spot` is on the far side of the roadblock at `body` from the way she comes, `approach`
## (`_roadblock_guard_spot()`): not toward her across the body. Every spot is, with no approach.
static func _on_the_far_side(spot: Vector2, body: Vector2, approach: Vector2) -> bool:
	return (spot - body).dot(approach) <= 0.0

## Shuffles `items` in place from `rng` (Fisher-Yates), so the order is the stream's.
static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: Variant = items[i]
		items[i] = items[j]
		items[j] = kept

## The least a roadblock's guard may stand from its body when its band is all refused
## (`task_guard_farthest()`): past the camera's half-width and its lead along the street from a
## pram beside the roadblock — 320 + 46px, and his own half-width, 14px — with a tile to spare.
const TASK_GUARD_FARTHEST_LEAST := 14.0 * Tuning.TILE_SIZE
## How many whole tiles past his band's edge a roadblock's guard may stand when its band is all
## refused (`task_guard_farthest()`): the ring a move takes while the band is in her view.
const TASK_GUARD_RING_TILES := 3

## **How far from a roadblock's body its guard may stand when its band is all refused**
## (`_roadblock_guard_spot()`), for a roadblock touched from within `reach` of its body:
## `TASK_GUARD_FARTHEST_LEAST`, or `TASK_GUARD_RING_TILES` past his band's edge rounded up to a
## whole tile where that is farther. The band's edge is his notice as the run draws it
## (`EventDef.notice_within()`, `ChargerTiming`) and the reach, so a wider notice keeps the ring
## past the band rather than closing it (curly-moose #803).
static func task_guard_farthest(rows: EventCatalogue, reach: float) -> float:
	var band_edge := rows.task_guard().notice_within() + reach
	var ring := (ceilf(band_edge / Tuning.TILE_SIZE) + TASK_GUARD_RING_TILES) * Tuning.TILE_SIZE
	return maxf(TASK_GUARD_FARTHEST_LEAST, ring)

## Whether a guard standing at `feet` guards `roadblock` where he stands: in its band
## (`_roadblock_guard_spot()`), with a clear line to its body.
func _guards_the_roadblock(feet: Vector2, roadblock: EventInstance) -> bool:
	var robbery := _rows.task_guard()
	var reach := _body_touch_reach(roadblock)
	var distance := feet.distance_to(roadblock.body_position())
	return distance >= robbery.core_within() + reach \
			and distance <= robbery.notice_within() + reach \
			and _guards_along_a_clear_line(feet, roadblock.body_position())

## **Whether a guard standing at `feet` has a clear line to the roadblock body at `body`**: the line
## his notice takes (`CityMap.clear_line()`, a figure on foot), walked out from the middle of the
## band, which it sees out of, to his feet, so the band's own concrete is not what hides him from it
## and anything else standing between is.
func _guards_along_a_clear_line(feet: Vector2, body: Vector2) -> bool:
	return _map.clear_line(body, feet, Mover.on_foot())

## Whether `step` is guarded where it waits rather than sending its trap after her: a chalk mark,
## whose robber stands in its alley (`_maybe_set_a_trap()`), and day 13's roadblock, a guarded place
## by nature whose own robber waits in a band around it. *(grassy-goose, inbox #556, asked which
## tasks switch to a robber arriving off screen: "Every guarded target (Recommended)" — the option
## that kept the roadblock's guard and the marks' two-thirds-in robber as they are.)*
static func _keeps_a_waiting_guard(step: ResistanceSteps.Step) -> bool:
	return step != null and (step.is_pickup or step.is_a_guarded_band)

## Whether `step`'s trap comes to her rather than waiting at its contact: **every task but the
## roadblock and the neighbor**, the last night's front door included — the man shouting, the van,
## the burnt shell, the district door, a mast's foot, the swing and the station's door. The man
## shouting and the van first, the two named at the keyboard — *"spawn the robber in pursuing mode
## offscreen when she interacts with the yeller"*, and PLAYTEST-144 statement 15: "After the van
## (day 7) a guard chases her; after the man shouting, the robber, which is fine only if he starts
## off screen" — then every other guarded target: *"the robber should spawn in off-screen already
## pursuing when I touch the goal"*, and, asked which, "Every guarded target (Recommended)"
## (grassy-goose, inbox #556). **Not a mark or the roadblock** (`_keeps_a_waiting_guard()`), and
## **not the neighbor**, whose task has never been guarded — they are walking home, and a guard at
## the spot they set out from would guard nothing.
static func _sets_a_trap_on_her(step: ResistanceSteps.Step) -> bool:
	return step != null and not _keeps_a_waiting_guard(step) \
			and step.target_kind != ResistanceSteps.TargetKind.NEIGHBOR

## **The trap comes to her.** *(2026-09-13, the player: "maybe spawn the robber in pursuing mode
## offscreen when she interacts with the yeller so it runs towards her from offscreen"; 2026-10-04,
## grassy-goose: "the robber should spawn in off-screen already pursuing when I touch the goal".)*
## The moment she completes a task `_sets_a_trap_on_her()` answers for — hands over the note or the
## package, reaches the burnt building's door, crosses the district door, reaches a mast's foot or
## the swing, or hands the key over at the station's door — the step's own row
## (`ResistanceSteps.Step.trap_row`: the van's guard for the van, the robber for every other) is
## sent at her from off screen, and comes at her, awake from its first frame. On day 9 only an inspected
## crossing sends him (`_on_door_crossed()`). So the errand's price is paid on the way out, from
## wherever she did it, rather than guarded at one seeded spot she could walk round — and for the
## man shouting, whichever look-alike she chose costs the same.
##
## **Warned first, like everything else that arrives from off screen** *(M226: the resistance's own
## pursuers come off the "not warned first" exception, the player's "A, remove the exemption";
## calm-kestrel, inbox #559, and busy-quail, inbox #569, "1s warning should be enough -- let's apply
## that to the others as well")*: the screen-edge badge goes up alone at once, with nothing in the
## world, pointing at where he will start (`_draw_arrival_position()`), for the row's own
## `EventDef.warned_for()` (at most `Tuning.WARNING_ALONE_MAX`); then he is
## created just out of sight that way from where she is by then, already chasing
## (`EventManager.send_from_out_of_sight()`), and the badge goes off as he comes into
## view. The badge's place moves only with her, so it never jumps (`PendingWarning`).
##
## **On the last night it chases her away from the station.** The hand-over is the sabotage, and
## the day still has to be won by walking home under the blackout before it goes on to the escape
## (`RunState.calendar().earned_good_ending()`), so being caught there loses day 14 like any other
## catch, and a lost day gives the sabotage back with the rest of what the attempt spent, so the
## retry starts at the station's door again.
##
## From `TRAP_FIRST_DAY`, like the guard. Where she is, or the contact she has just touched when
## no player is in the tree (a bare director in a rig): she is within the contact's own reach of
## it, or crossing its door. Nothing is sent when `_draw_arrival_position()` finds no ground, then
## or when the badge's time is up, which the run log says.
func _set_the_trap_on_her(step: ResistanceSteps.Step) -> void:
	if _day < TRAP_FIRST_DAY or not _events:
		return
	var def := _rows.by_id(step.trap_row)
	if not def:
		return
	_send_at_her(def, _is_at_a_front_door(step), step.trap_noun)

## Sends `def` at her from off screen, warned first: its badge alone along a bearing fixed now, then
## created just out of sight of her where its ground has a place (`_draw_arrival_position()`), as
## a task's trap, and day 13's guard set on her from out of her view (`EventCatalogue.
## task_guard_sent()`, whose charges count as the task guard's). `who` is how the run log names him
## (`ResistanceSteps.Step.trap_noun` for a task's trap; the task guard is logged as a robber).
func _send_at_her(def: EventDef, front_door: bool, who := "a robber") -> void:
	if not _events:
		return
	var her := _player_position()
	if her == Vector2.INF:
		her = contact_position()
	if her == Vector2.INF:
		return
	var search := func(standing: Vector2, prefer: Vector2) -> SpawnSiting.Start:
		return _draw_arrival_position(_rng, standing, def, front_door, prefer)
	var arrive := func(place: Vector2, standing: Vector2, start: SpawnSiting.Start) -> void:
		_events.spawn_warned(def, PackedVector2Array([place]))
		_note_the_trap(who, place, standing, start)
	if not _events.send_from_out_of_sight(def, her, search, arrive):
		_trace.note("roll", "task handed over unguarded: no walkable ground out of sight of her "
				+ "in %d draws" % (TRAP_DRAW_LIMIT + 4))

## The run log's line for the pursuer a task has just sent at her, created at `at` with her at `her`,
## from the `_draw_arrival_position()` answer `arrival` that placed it.
func _note_the_trap(who: String, at: Vector2, her: Vector2, arrival: SpawnSiting.Start) -> void:
	var run := "no clear run at her"
	if arrival.across:
		run = "a walk at her from across the street"
	elif arrival.clear:
		run = "a clear run at her along her street, beside her" if arrival.beside \
				else "a clear run at her"
	_trace.note("roll", "task handed over: %s sent after her from %s, %.0fpx off (%s)"
			% [who, RunTrace.tile(_map.world_to_tile(at)), her.distance_to(at), run])

## Where the pursuer a handed-over task sets on her starts: **just out of sight of her** along its
## bearing, under the rules every start a pursuer is sent from is held to
## (`SpawnSiting.start_out_of_sight()`): on legal ground, nowhere on the camera's whole view, his
## run at her through no body of the day's region wall or a district door, and a clear run at her
## deciding it. Its `at` is `Vector2.INF` when no start qualifies; `clear` when the straight line
## from there to her is walkable; `beside` when he starts to her side rather than above or below
## her; `across` when he comes from across the street at a front door
## (`SpawnSiting.across_the_street()`). `prefer`, when given, is a bearing tried before any other:
## the one his badge already points along.
##
## **At a front door, across the street first when choosing the badge's bearing** (`front_door` — the burnt building's, the
## station's: `_is_at_a_front_door()`). *(2026-10-04, the player, asked "at a front door, prefer a
## start on the far side of the street that's out of view and has a walkable way to you; if there's
## none, fall back to today's rule. Is that what you mean?": "yes, to your proposal about front
## doors".)* Only when no start across the street qualifies does the rule below decide.
##
## **Never through the region's wall or a door** (`SpawnSiting.Rule.CLEAR_OF_THE_BOUNDARY`): a start
## whose straight run at her passes through a body of the day's region wall or of a district door is
## refused outright, as a fallback too. He chases in a straight line and nothing solid in the wall
## or the door stops him, so such a start is a man walking through the checkpoint she has just been
## inspected at — on day 9 she is let out 54px past the door's line, where a start straight above,
## below or beside her is often on the door's far side.
##
## **The badge's own bearing first, when it is asked again** (`prefer`): once the badge has been up,
## he is created along the way it pointed if that start still qualifies — at a front door too, ahead
## of the search across the street, where a start below her with his own walk at her
## (`SpawnSiting.Rule.REACHES_HER`) serves as well as a clear run — so he comes from where the badge
## said.
##
## **Above or below her by preference**, since the view is shorter that way and a start there is
## nearer. Straight up and straight down first, in an order the day's RNG picks, then
## `TRAP_DRAW_LIMIT` bearings within `ARRIVAL_CONE` of either, drawn only once the badge's bearing
## and the street opposite have answered nothing, so the day's stream moves only for a search that
## needs them.
##
## **A clear run at her is what decides it**, since he chases in a straight line
## (`EventPursuit`), sliding along whatever wall is in the way: a start behind a building
## is a man stuck against its back wall while the badge says he is coming. Where there is no clear
## run from above or below — she is on a street that runs sideways, with no crossing street near
## enough — and at a front door with no start across the street, where the building stands straight
## above her (`tests/probes/grassy_goose_target_traps.gd` measures how often), **he comes along her
## own street**, straight left or right just out of sight. Only when neither has a clear run does the
## first legal start of all of them stand in, and then he may never reach her.
##
## **He arrives chasing** (`PursuitSpec.Start.ARRIVES_CHASING`, amendment 7 of M226), so from
## any start here walking straight away is caught within his long `Tuning.PURSUIT_TIME` cap, as
## are standing still and walking into him (`tools/test.sh probes/m207_warning_lead.gd` measures
## each answer).
func _draw_arrival_position(rng: RandomNumberGenerator, her: Vector2, def: EventDef,
		front_door := false, prefer := Vector2.ZERO) -> SpawnSiting.Start:
	var asked := _spawn_siting.ask(EventFootprints.footprint_of(def), _chaser, her)
	if prefer != Vector2.ZERO:
		var preferred: Array[Vector2] = [prefer]
		var kept := _spawn_siting.start_out_of_sight(asked, preferred)
		if kept.clear:
			return kept
		if kept.at != Vector2.INF and front_door and kept.at.y > her.y \
				and _spawn_siting.allows(SpawnSiting.Rule.REACHES_HER, asked, kept.at):
			return SpawnSiting.Start.new(kept.at, false, false, true)
	if front_door:
		var across := _spawn_siting.across_the_street(asked)
		if across != Vector2.INF:
			return SpawnSiting.Start.new(across,
					_spawn_siting.allows(SpawnSiting.Rule.CLEAR_RUN, asked, across), false, true)
	var bearings: Array[Vector2] = []
	var up := PI / 2.0 if rng.randf() < 0.5 else -PI / 2.0
	bearings.append(Vector2.RIGHT.rotated(up))
	bearings.append(Vector2.RIGHT.rotated(-up))
	for _attempt in TRAP_DRAW_LIMIT:
		var side := PI / 2.0 if rng.randf() < 0.5 else -PI / 2.0
		bearings.append(Vector2.RIGHT.rotated(side + rng.randf_range(-ARRIVAL_CONE, ARRIVAL_CONE)))
	var along := 1.0 if rng.randf() < 0.5 else -1.0
	bearings.append(Vector2(along, 0.0))
	bearings.append(Vector2(-along, 0.0))
	return _spawn_siting.start_out_of_sight(asked, bearings)

## How far either side of straight up or straight down `_draw_arrival_position()` draws a start's
## bearing, in radians. Chosen, not measured: a start just out of sight within it is nearer her than
## one beside her, since the view is shorter than it is wide.
const ARRIVAL_CONE := PI / 6.0

## Whether `step`'s target is a door on a building's front — the burnt building's (day 8) or the
## power station's (the last night) — where she stands on the sidewalk below the facade and the
## building fills the view above her. Every front in this city faces south, the way the oblique view
## looks at it (`CityFronts.way_in_behind()`, `station_door_point()`), so the far side of her street is
## always straight below her.
static func _is_at_a_front_door(step: ResistanceSteps.Step) -> bool:
	return step != null and (step.target_kind == ResistanceSteps.TargetKind.STATION_DOOR
			or step.at_a_front_door)

## What a pursuer the director sends at her walks as: a man on foot of a figure's radius
## (`EventInstance.FIGURE_RADIUS`), whatever row he is — the walker every start the director draws
## for him is asked about (`_draw_arrival_position()`).
static func _pursuer_walker() -> Mover:
	return Mover.on_foot(EventInstance.FIGURE_RADIUS)

var _chaser := _pursuer_walker()

## How far along a through-alley a chalk mark's guard stands, from the end nearer the mark:
## two-thirds of its length (`_guard_two_thirds_through()`).
const THROUGH_THE_ALLEY := 2.0 / 3.0

## How far in from a courtyard's inner end a guard may stand, at most, where the courtyard leaves
## room beyond `max_distance` of the mark: enough that the exact spot varies from mark to mark, never
## so much that he stops reading as standing at that end. Three tiles.
const FAR_END_REACH_IN := 96.0

## The mark's own through-alley, as `[nearer edge, farther edge]` along its long axis in the mark's
## own column or row — the outer edges of its two end tiles, so the span is the alley's whole length
## (`Tuning.BLOCK_SIZE`, 8 tiles, 256px, for a one-block lot) — or `[]` when `at` is in no
## through-alley (`CityMap.alley_lots()`): a courtyard's passage, or not an alley at all.
func _through_alley_span(at: Vector2) -> Array[Vector2]:
	var span: Array[Vector2] = []
	if not _map:
		return span
	var tile := _map.world_to_tile(at)
	for rect in _map.alley_lots():
		if not rect.has_point(tile):
			continue
		var ends := _alley_ends(at)
		if ends.size() < 2:
			return span
		var axis := (ends[1] - ends[0]).normalized()
		var half := Tuning.TILE_SIZE * 0.5
		span.append(ends[0] - axis * half)
		span.append(ends[1] + axis * half)
		return span
	return span

## How far in from its mouth tile a mark at `at` stands, along the alley's `axis` from its nearer
## edge `near`: 0 on the mouth tile's centre, one tile (32px) for a mark one tile in, which is where
## a mark stands, and no more than that for any point further in. The guard moves in by the same distance (`_guard_two_thirds_through()`), so he
## keeps the distance from the mark he had when it stood on the mouth.
func _depth_of_the_mark(at: Vector2, near: Vector2, axis: Vector2) -> float:
	return clampf((at - near).dot(axis) - Tuning.TILE_SIZE * 0.5, 0.0, Tuning.TILE_SIZE)

## Where a chalk mark's guard stands in a through-alley whose edges are `span`
## (`_through_alley_span()`): **two-thirds of the way through it**, from the edge nearer the mark at
## `at` (`THROUGH_THE_ALLEY`) plus the tile the mark stands in from its mouth
## (`_depth_of_the_mark()`), so he is inside the alley rather than at its edge, the player's own
## reason, and as far from the mark as when it stood on the mouth. Where that point is
## `notice_within() + ContactPoint.REACH` (261px) or more from the mark, a touch of the mark
## from its own end never wakes him; in an alley too short for both — every one-block alley: a
## mark stands one tile in from its end tile (`_marks()`), 48px in, so he stands about
## 155px from it — he still stands two-thirds in, and reading the mark may wake him:
## *"Two-thirds wins"* (quiet-yak, inbox #471), which overturns M213's floor of 176px for those
## alleys.
##
## **Never within `min_distance` of the mark** — `core_within()`, his catch, plus
## `ContactPoint.REACH`, 62px — kept as a floor that a mark at a mouth never reaches (two-thirds of
## any alley is far past 62px from its end tile), so it changes nothing for a mark; it holds for any
## other point a caller asks about.
##
## Refused, as every guard is, on ground he may not stand on, within `her_refuse_within` of `her`
## or on screen: then the nearest acceptable point along the alley's axis, a quarter tile at a time,
## toward the far edge first and then back toward the mark, never nearer it than `min_distance` and
## never past the far end tile's centre. `Vector2.INF` when none qualifies. Draws nothing from the
## day's RNG.
func _guard_two_thirds_through(at: Vector2, span: Array[Vector2], min_distance: float,
		her: Vector2, her_refuse_within: float, on_screen_matters: bool, start := Vector2.INF,
		start_refuse_within := 0.0) -> Vector2:
	var ground := _spawn_siting.ask_of_ground(GUARD_BOX)
	var near: Vector2 = span[0]
	var far: Vector2 = span[1]
	var axis := (far - near).normalized()
	var lowest := (at - near).dot(axis) + min_distance
	var highest := near.distance_to(far) - Tuning.TILE_SIZE * 0.5
	var two_thirds := near.distance_to(far) * THROUGH_THE_ALLEY + _depth_of_the_mark(at, near, axis)
	var wanted := clampf(maxf(two_thirds, lowest), lowest, maxf(highest, lowest))
	var step := Tuning.TILE_SIZE * 0.25
	var offsets: Array[float] = [wanted]
	var further := wanted + step
	while further <= highest + 0.01:
		offsets.append(further)
		further += step
	var nearer := wanted - step
	while nearer >= lowest - 0.01:
		offsets.append(nearer)
		nearer -= step
	for offset in offsets:
		var candidate := near + axis * offset
		if her != Vector2.INF and candidate.distance_to(her) <= her_refuse_within:
			continue
		if start != Vector2.INF and candidate.distance_to(start) <= start_refuse_within:
			continue
		if on_screen_matters and not _spawn_siting.allows(
				SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, ground, candidate):
			continue
		if not _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, candidate):
			continue
		return candidate
	return Vector2.INF

## Where the guard a mark at `at` sets would stand before anything refused his ground: two-thirds
## through a through-alley (`_guard_two_thirds_through()`), the courtyard's inner end past a
## passage, `Vector2.INF` off an alley. What a relocation asks the screen about
## (`_nearest_alley_within()`), and what a guard standing by a mark is measured against.
func _guard_spot(at: Vector2) -> Vector2:
	var span := _through_alley_span(at)
	if span.is_empty():
		return _far_alley_mouth(at)
	var robbery := _rows.mark_guard()
	var axis := (span[1] - span[0]).normalized()
	var along := maxf(span[0].distance_to(span[1]) * THROUGH_THE_ALLEY
			+ _depth_of_the_mark(at, span[0], axis),
			(at - span[0]).dot(axis) + robbery.core_within() + ContactPoint.REACH)
	return span[0] + axis * along

## Where a mark's guard stands in a courtyard's passage: at the courtyard's inner end (`far`, from
## `_far_alley_mouth()`), or as near it as the courtyard allows. *(2026-09-27, the player: "robber at
## inner end of the courtyard is fine. I encountered it in game and it worked well for me. you just
## have to lure the robber out first.")* His distance from the mark is whatever the courtyard leaves.
##
## **Beyond `max_distance` of the mark wherever the courtyard is deep enough for that** —
## `EventDef.notice_within()` plus `ContactPoint.REACH`, so reading the mark leaves him
## asleep — drawn anywhere from the inner end up to `FAR_END_REACH_IN` in from it but never
## nearer the mark than that. **Where the inner end itself is nearer than that, he stands on
## it**: no farther place exists. An ordinary courtyard is four tiles square, so he is often
## inside `max_distance` and may wake as she reads the mark; she lures him out, as the
## player found in play.
##
## **Never within `min_distance` of the mark**, whatever the ground — `core_within()`, his catch
## (`EventDef.lethal_reach()`), plus `ContactPoint.REACH`: a touch from anywhere within reach of
## the mark never lands her inside his catch. `Vector2.INF` then, and whenever every candidate is
## refused — the inner end last of all, after `TRAP_DRAW_LIMIT` draws in from it.
func _draw_guard_position_near_far_mouth(rng: RandomNumberGenerator, at: Vector2, far: Vector2,
		min_distance: float, max_distance: float, her: Vector2, her_refuse_within: float,
		on_screen_matters: bool, start := Vector2.INF, start_refuse_within := 0.0) -> Vector2:
	var ground := _spawn_siting.ask_of_ground(GUARD_BOX)
	var span := at.distance_to(far)
	if span < min_distance:
		return Vector2.INF
	var direction := (at - far) / span
	var reach_in := clampf(span - max_distance, 0.0, FAR_END_REACH_IN)
	var candidates: Array[Vector2] = []
	if reach_in > 0.0:
		for _attempt in TRAP_DRAW_LIMIT:
			candidates.append(far + direction * rng.randf_range(0.0, reach_in))
	candidates.append(far)
	for candidate in candidates:
		if her != Vector2.INF and candidate.distance_to(her) <= her_refuse_within:
			continue
		if start != Vector2.INF and candidate.distance_to(start) <= start_refuse_within:
			continue
		if on_screen_matters and not _spawn_siting.allows(
				SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, ground, candidate):
			continue
		if not _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, candidate):
			continue
		return candidate
	return Vector2.INF

## Half the chalk mark's own picture, around its centre: `chalk_mark.svg` is 32px square in the
## world, drawn centre-anchored (`ContactPoint._draw_chalk()`).
const MARK_HALF_EXTENT := Vector2(16.0, 16.0)
## The waiting robber's body around his feet, where `EventInstance` stands him: his pictures are 22
## by 44px, anchored at the middle of their bottom edge (`robber_waiting*.svg`), so the box is
## centred half his height above his feet and grown a few pixels each way for his shadow.
const GUARD_BODY_CENTRE := Vector2(0.0, -22.0)
const GUARD_HALF_EXTENT := Vector2(14.0, 26.0)

## The box about its feet a chalk mark's picture, a waiting robber's body and a task's rider are
## kept out of her view by (`SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`): the mark's `MARK_HALF_EXTENT`
## about its centre, the robber's `GUARD_HALF_EXTENT` about `GUARD_BODY_CENTRE` above his feet, and
## `TASK_HALF_EXTENT` about the tile a task stands on.
const MARK_BOX := Rect2(-MARK_HALF_EXTENT, MARK_HALF_EXTENT * 2.0)
const GUARD_BOX := Rect2(GUARD_BODY_CENTRE - GUARD_HALF_EXTENT, GUARD_HALF_EXTENT * 2.0)
const TASK_BOX := Rect2(-TASK_HALF_EXTENT, TASK_HALF_EXTENT * 2.0)

## What the siting is asked whether a mark, a robber or a task's rider would be drawn in her view
## (`MARK_BOX`, `GUARD_BOX`, `TASK_BOX`), built with the siting in `setup()`.
var _mark_drawn: SpawnSiting.Ask
var _guard_drawn: SpawnSiting.Ask
var _task_drawn: SpawnSiting.Ask

## Whether any of what `row` can draw, standing at `feet`, would be on screen right now: its
## footprint (`EventFootprints.footprint_of()`, every picture its look can draw, its shadow, bob and
## halo rim, and the caret of a row that can be marked — what `PendingWarning` places outside the
## view by) against `SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`. A row that draws nothing of its own is
## its feet. What an event the director brings in or takes away asks, so nothing of it appears or
## vanishes in view.
func _drawing_shows(row: EventDef, feet: Vector2) -> bool:
	return not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW,
			_spawn_siting.ask_of_drawing(EventFootprints.footprint_of(row)), feet)

## The mark's own alley, as `[nearer, farther]`, or `[]` when `at` is on no `ALLEY` ground.
##
## **A through-alley** (`CityMap.alley_lots()`, one `Rect2i` each from `CityGenerator._alley_rect()`,
## always `ALLEY_WIDTH_TILES` (2) wide and the rest of the lot long): the end tiles of its long axis
## in the mark's own column or row, ordered by distance from `at`.
##
## **A courtyard's passage** (`CityGenerator._passage_rect()`, the other `ALLEY` ground the city
## builds: one tile wide, closed at the courtyard): `[its street end, the courtyard's inner end]` —
## see `_courtyard_inner_end()`. The passage's own far end is within `core_within()` plus
## `ContactPoint.REACH` of a mark in it, so the robber stands in the courtyard beyond. *(2026-09-27,
## the player: "robber at inner end of the courtyard is fine. I encountered it in game and it worked
## well for me. you just have to lure the robber out first.")*
func _alley_ends(at: Vector2) -> Array[Vector2]:
	var ends: Array[Vector2] = []
	if not _map:
		return ends
	var tile := _map.world_to_tile(at)
	for rect in _map.alley_lots():
		if not rect.has_point(tile):
			continue
		var a: Vector2
		var b: Vector2
		if rect.size.y >= rect.size.x:
			a = _map.tile_to_world(Vector2i(tile.x, rect.position.y))
			b = _map.tile_to_world(Vector2i(tile.x, rect.end.y - 1))
		else:
			a = _map.tile_to_world(Vector2i(rect.position.x, tile.y))
			b = _map.tile_to_world(Vector2i(rect.end.x - 1, tile.y))
		if at.distance_to(a) <= at.distance_to(b):
			ends.append(a)
			ends.append(b)
		else:
			ends.append(b)
			ends.append(a)
		return ends
	if _map.tile_at(tile) == GameEnums.TileType.COURTYARD:
		# A one-tile passage puts its mark on the courtyard tile just past it: the passage tile
		# beside is the street end, and the courtyard's inner end is the far one.
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var mouth := tile + step
			if _map.tile_at(mouth) != GameEnums.TileType.ALLEY or not _is_alley_mouth(_map, mouth) \
					or _mark_tile_of(_map, mouth) != tile:
				continue
			var inner_end := _courtyard_inner_end(at, tile)
			if inner_end == Vector2.INF:
				continue
			ends.append(_map.tile_to_world(mouth))
			ends.append(inner_end)
			return ends
		return ends
	if _map.tile_at(tile) != GameEnums.TileType.ALLEY:
		return ends
	for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var inner := tile
		while _map.tile_at(inner + step) == GameEnums.TileType.ALLEY:
			inner += step
		if _map.tile_at(inner + step) != GameEnums.TileType.COURTYARD:
			continue
		var far := _courtyard_inner_end(at, inner + step)
		if far == Vector2.INF:
			continue
		var street := tile
		while _map.tile_at(street - step) == GameEnums.TileType.ALLEY:
			street -= step
		ends.append(_map.tile_to_world(street))
		ends.append(far)
		return ends
	return ends

## The courtyard's inner end from a mark at `at` in its passage: the centre of the courtyard tile
## farthest from the mark, in the courtyard whose rect (`CityMap.courtyard_lots()`) holds `entrance`,
## the first courtyard tile past the passage — "as far from the mark as the courtyard allows".
## Ties go to the first tile in row order, so the answer is the same every time it is asked.
## `Vector2.INF` when no courtyard rect holds `entrance`.
func _courtyard_inner_end(at: Vector2, entrance: Vector2i) -> Vector2:
	for court in _map.courtyard_lots():
		if not court.has_point(entrance):
			continue
		var farthest := Vector2.INF
		var farthest_distance := -1.0
		for y in range(court.position.y, court.end.y):
			for x in range(court.position.x, court.end.x):
				var world := _map.tile_to_world(Vector2i(x, y))
				var distance := at.distance_to(world)
				if distance > farthest_distance:
					farthest_distance = distance
					farthest = world
		return farthest
	return Vector2.INF

## The far end of the mark's alley from `at` — the far end tile of a through-alley, or the inner
## end of a courtyard past a passage (`_alley_ends()`) — or `Vector2.INF` when `at` is on no
## `ALLEY` ground, which a mark never is and the roadblock always is. A courtyard
## mark's guard stands there, or as near it as the ground allows
## (`_draw_guard_position_near_far_mouth()`); a through-alley mark's stands two-thirds through
## (`_guard_two_thirds_through()`).
func _far_alley_mouth(at: Vector2) -> Vector2:
	var ends := _alley_ends(at)
	return ends[1] if not ends.is_empty() else Vector2.INF

## Where a step's contact — or, for an `EVENT`/`SCAR`-fallback perform step, the event it rides
## on — is sited. A pickup and an `EVENT` perform both name tile types in `placement`; `DOOR`,
## `PARK_SWING`, `MAST` and `STATION_DOOR` compute their own point from today's city, since none is
## a matter of picking a tile type, and a `SCAR` fallback stands on a front day 3's fire could have
## caught on (`_fronts_a_fire_catches_on()`), since a building has to be behind it to burn.
##
## **A task is placed near the mark that unlocked it** (`mark`; `_pick_near()`), where one of her
## paths from where she read it first reaches the edge of a `NEAR_THE_MARK` circle round her
## (`_follow_the_paths_to_the_edge()`): the man shouting, the van, day 11's mast and day 8's burnt
## building when the run has no fire of its own. Day 13's roadblock never comes here: it is one the
## day placed, or one swapped in (`_place_the_roadblock_near()`). *(feathery-marmot: "the van should spawn close to the mark not across the
## city" · "this applies to almost all tasks".)* The ones whose place is fixed keep it: day 9's
## district door, day 12's swing park and the last night's station door are drawn from their own
## pools as before, day 10's neighbor walks home from wherever `_send_the_neighbor_home()` starts
## them, and day 8's burnt building is where day 3's fire burned whenever the run has one.
func _place_contact(step: ResistanceSteps.Step, rng: RandomNumberGenerator,
		mark := Vector2.INF) -> Vector2:
	var her := _she_stands_at(mark)
	if step.target_kind == ResistanceSteps.TargetKind.STATION_DOOR:
		# The same pool the day's planning kept a route to (`target_ground()`), so the draw is
		# asked for reachability like every other pool and always finds some — the pavement she
		# stands on to touch the door. The contact itself is the door, on the facade above it.
		var pavement := _pick_reachable(NarrowTargetPool.tiles(step, _map,
				_region_plan()), rng, true, her)
		return Vector2.INF if pavement == Vector2.INF else station_door_point(_map)
	if step.target_kind == ResistanceSteps.TargetKind.DOOR:
		return _place_at_a_door(rng, her)
	if step.target_kind == ResistanceSteps.TargetKind.PARK_SWING:
		return _place_at_a_swing(rng, her)
	if step.target_kind == ResistanceSteps.TargetKind.MAST:
		return _place_at_a_mast(rng, mark)
	if step.target_kind == ResistanceSteps.TargetKind.SCAR:
		return _pick_near(_fronts_a_fire_catches_on(), rng, mark)
	if step.is_pickup:
		if _pinned_mark != Vector2.INF:
			return _the_pinned_mark()
		return _pick_reachable(_marks(), rng, false, her)
	var candidates: Array[Vector2i] = []
	for type in step.placement:
		candidates.append_array(_map.tiles_of_type(type as GameEnums.TileType))
	return _pick_near(candidates, rng, mark)

## **A chalk mark's alley is chosen by its mouth**: every mouth the dawn draw (`_place_contact()`) and every
## relocation (`_nearest_alley_within()`) may choose, the mark standing one tile in from it
## (`_marks()`). *(2026-10-03, quiet-yak, inbox #486, the player, asked whether a mark may sit
## in the middle of its alley: "Mouth only".)* A through-alley's mouths are
## its end tiles along its long axis, both of them across its two-tile width
## (`CityMap.alley_lots()`), so four to an alley; a courtyard passage's is its tile that opens onto
## ground that is neither alley nor courtyard — the street end. In `CityMap.tiles_of_type()`'s own
## order, so a seeded draw over them is the same every time. Built once per map and kept.
func _alley_mouths() -> Array[Vector2i]:
	if _mouths_of == _map and not _mouths.is_empty():
		return _mouths
	_mouths = []
	_mark_tiles_of_mouths = []
	_mouths_of = _map
	for tile in _map.tiles_of_type(GameEnums.TileType.ALLEY):
		if _is_alley_mouth(_map, tile):
			_mouths.append(tile)
			_mark_tiles_of_mouths.append(_mark_tile_of(_map, tile))
	return _mouths

## **The tiles a chalk mark may stand on: one step into its alley from each mouth**
## (`_alley_mouths()`, `_mark_tile_of()`), so touching it within `ContactPoint.REACH` (36px) of its
## centre, 48px in from the street's edge, takes her at least 12px inside the alley.
## *(2026-10-10, azure-puffin, inbox #664, the player: "let's move the chalk mark one tile into the
## alley so I actually have to enter the alley to activate it".)* Reachability, legal ground and the
## tiles a completed step used (`RunState.facts().completed_resistance_alley_tiles()`) are all asked of
## these tiles. In `_alley_mouths()`'s order, so a seeded draw over them is the same every time.
## The director keeps its own list for every later draw and relocation.
func _marks() -> Array[Vector2i]:
	_alley_mouths()
	return _mark_tiles_of_mouths

## The tile a mark stands on for the alley whose mouth is `mouth`: one step in from it along the
## alley's long axis for a through-alley (`CityMap.alley_lots()`), and for a courtyard's passage the
## next tile toward the courtyard, which is courtyard ground where the passage is one tile long.
## `mouth` itself when no tile lies in from it.
static func _mark_tile_of(map: CityMap, mouth: Vector2i) -> Vector2i:
	for rect in map.alley_lots():
		if not rect.has_point(mouth):
			continue
		var step := Vector2i.ZERO
		if rect.size.y >= rect.size.x:
			step = Vector2i.DOWN if mouth.y == rect.position.y else Vector2i.UP
		else:
			step = Vector2i.RIGHT if mouth.x == rect.position.x else Vector2i.LEFT
		var inner := mouth + step
		return inner if rect.has_point(inner) else mouth
	for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var inner := mouth + step
		var type := map.tile_at(inner)
		if (type == GameEnums.TileType.ALLEY or type == GameEnums.TileType.COURTYARD) \
				and map.is_walkable(inner):
			return inner
	return mouth

## Whether `tile` is where a mark stands: the tile `_mark_tile_of()` names for some alley mouth.
static func _is_mark_tile(map: CityMap, tile: Vector2i) -> bool:
	if not map.is_walkable(tile):
		return false
	if _is_alley_mouth(map, tile) and _mark_tile_of(map, tile) == tile:
		return true
	for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var mouth := tile + step
		if _is_alley_mouth(map, mouth) and _mark_tile_of(map, mouth) == tile and mouth != tile:
			return true
	return false

## Whether `tile` is an alley's mouth — see `_alley_mouths()`.
static func _is_alley_mouth(map: CityMap, tile: Vector2i) -> bool:
	if map.tile_at(tile) != GameEnums.TileType.ALLEY:
		return false
	for rect in map.alley_lots():
		if not rect.has_point(tile):
			continue
		if rect.size.y >= rect.size.x:
			return tile.y == rect.position.y or tile.y == rect.end.y - 1
		return tile.x == rect.position.x or tile.x == rect.end.x - 1
	for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var next := tile + step
		var type := map.tile_at(next)
		if type != GameEnums.TileType.ALLEY and type != GameEnums.TileType.COURTYARD \
				and map.is_walkable(next):
			return true
	return false

## The radius of the circle round her a task is placed on the edge of: one block and the street
## beside it (`Tuning.BLOCK_SIZE` + `Tuning.STREET_WIDTH`, 14 tiles) plus half a block, 18 tiles,
## 576px — the mark's own block or the next one. *(The player: "576px and larger".)*
const NEAR_THE_MARK := (Tuning.BLOCK_SIZE + Tuning.STREET_WIDTH + Tuning.BLOCK_SIZE / 2.0) \
		* Tuning.TILE_SIZE

## **Where her paths first reach the edge of the circle** of `NEAR_THE_MARK` round `her`, where she
## read the mark, and the ground inside it they cross on the way: walked tile by tile from her own
## tile over walkable ground the day's obstruction leaves open (`_reach()`), going on only
## from a tile inside the circle, so each tile at or past its edge is the first a path reaches it
## at. *(The player, quiet-yak, inbox #500: "create a circle around the current player position with the
## radius of the desired distance -- then follow the path until it reaches the edge of the circle";
## and 2026-10-03, in conversation, right after inbox #500 in quiet-yak: "no need to special case straight runs or
## anything like that".)* `_circle_edge` and `_circle_inside` hold the
## answer for the placement that follows; both are empty before one is measured.
func _follow_the_paths_to_the_edge(her: Vector2) -> void:
	var reach := _reach()
	_circle_edge = {}
	_circle_inside = {}
	var start := _map.world_to_tile(her)
	if not _map.is_walkable(start):
		return
	var centre := _map.tile_to_world(start)
	_circle_inside[start] = true
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var tile: Vector2i = queue[head]
		head += 1
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := tile + step
			if _circle_inside.has(next) or _circle_edge.has(next):
				continue
			if not _map.is_walkable(next) or reach.is_shut(next):
				continue
			if _map.tile_to_world(next).distance_to(centre) >= NEAR_THE_MARK:
				_circle_edge[next] = true
				continue
			_circle_inside[next] = true
			queue.append(next)

## The tiles where a path from her first reaches the circle's edge (`_follow_the_paths_to_the_edge()`)
## and the tiles inside it those paths cross. `tile -> true`.
var _circle_edge := {}
var _circle_inside := {}

## Half the box a task's rider is kept out of her view by when it is placed, around the tile it
## stands on: three tiles either side and four up and down — more than a roadblock's 64px band and
## its guards, a van, or the burnt building the day-8 fallback burns behind its front, whose wall
## rises above the tile. She reads the mark standing on it, so a task placed near it could
## otherwise be put in the world, or a building burnt, in front of her. `docs/EVENTS.md`'s rule,
## "Nothing may be seen to appear", and the player's own choice for a task placed near its mark:
## asked whether to keep it, at the cost of most tasks landing at the far edge of `NEAR_THE_MARK`
## rather than nearer, "Keep off-screen" (2026-10-03, quiet-yak, inbox #486).
const TASK_HALF_EXTENT := Vector2(3.0, 4.0) * Tuning.TILE_SIZE

## A tile from `candidates` where one of her paths first reaches the edge of the circle round her
## (`_follow_the_paths_to_the_edge()`), off her screen (`TASK_HALF_EXTENT`), drawn as
## `_pick_reachable()` draws, with every refusal it makes. When no candidate stands on the edge, the
## qualifying tile nearest the mark anywhere in `candidates` stands in (`_nearest_to_the_mark()`),
## so a task is never left with nowhere to go. With no mark (`Vector2.INF`: a rig that places a task
## without reading one) the whole pool is drawn from, as before.
func _pick_near(candidates: Array[Vector2i], rng: RandomNumberGenerator, mark: Vector2) -> Vector2:
	if mark == Vector2.INF:
		return _pick_reachable(candidates, rng)
	var her := _where_she_read_it(mark)
	_draw_the_ground_round_her(mark)
	_follow_the_paths_to_the_edge(her)
	var near: Array[Vector2i] = []
	for tile in candidates:
		if not _circle_edge.has(tile) or not _spawn_siting.allows(
				SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, _task_drawn, _map.tile_to_world(tile)):
			continue
		near.append(tile)
	var at := _pick_reachable(near, rng, false, her)
	if at != Vector2.INF:
		return at
	var nearest := _nearest_to_the_mark(candidates, mark)
	_trace.note("contact", ("nothing qualifies where a path reaches the %.0fpx circle round her; " +
			"the nearest that does is %s") % [NEAR_THE_MARK, "none" if nearest == Vector2.INF
			else "%.0fpx away" % nearest.distance_to(mark)])
	return nearest

## Where she stands as she reads the mark at `mark`: her own position, or the mark with no player in
## the tree (a bare director in a rig).
func _where_she_read_it(mark: Vector2) -> Vector2:
	var her := _player_position()
	return her if her != Vector2.INF else mark

## **Where she stands as a place is fixed for the task of the mark at `mark`**: where she read it
## (`_where_she_read_it()`), or nowhere, `Vector2.INF`, with no mark. A place fixed with no mark
## read is fixed at dawn, when her position is still the previous attempt's (`_begin_step()`), so
## nothing about it may follow from where she is.
func _she_stands_at(mark: Vector2) -> Vector2:
	return Vector2.INF if mark == Vector2.INF else _where_she_read_it(mark)

## The tile of `candidates` nearest `mark` that every placement refusal here leaves alone — legal
## ground (`SpawnSiting.CONTACT_GROUND`), reachable from home, off her screen — and that she can
## be sent to (`_she_can_be_sent_to()`, which, of a place beyond the ground drawn round her, asks
## once more whether a body stands on it after the units round it have drawn), or `Vector2.INF`
## when none does. `_pick_near()`'s fallback. **There is no cap on how far it stands**, so it may
## stand beyond the ground drawn round where she read the mark (`_draw_the_ground_round_her()`):
## the candidates are asked nearest first, each for what is cheap to ask before the units along
## its way are drawn, the nearest found again by a scan after each refusal, so the first that
## passes is the answer and neither is the pool drawn through nor the whole of it ordered.
func _nearest_to_the_mark(candidates: Array[Vector2i], mark: Vector2) -> Vector2:
	var ground := _spawn_siting.ask_of_ground(TASK_BOX)
	var refused := {}
	while true:
		# The nearest that passes the cheap checks, of two as near the earlier in the pool; a scan
		# finds it again after each refusal, where ordering the whole pool would cost more than
		# the one or two places that are asked.
		var nearest := -1
		var nearest_distance := INF
		for index in candidates.size():
			if refused.has(index):
				continue
			var world := _map.tile_to_world(candidates[index])
			var distance := world.distance_to(mark)
			if distance >= nearest_distance:
				continue
			if not _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, world) \
					or not _reachable_from_home(candidates[index]) \
					or not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, ground, world):
				continue
			nearest = index
			nearest_distance = distance
		if nearest < 0:
			return Vector2.INF
		var at := _map.tile_to_world(candidates[nearest])
		var free := func(_tile: Vector2i) -> bool:
			return _spawn_siting.allows(SpawnSiting.Rule.OPEN_TO_IT, ground, at)
		if _she_can_be_sent_to(candidates[nearest], _she_stands_at(mark), free):
			_ground = candidates[nearest]
			return at
		refused[nearest] = true
	return Vector2.INF

## **Day 13's roadblock is one the day placed, close by** *(inbox #650 in mossy-beaver, the player:
## "let's not rig the roadblock let's place one properly and guide to that -- just make sure it's
## closeby"; inbox #1185 in gentle-owl: use a roadblock the day placed, and swap one in when none is close by)*.
## Dawn stands roadblocks beside her routes so that one usually is
## (`DawnRoadblocks`). Close by is walked from where she read the mark,
## out to `NEAR_THE_MARK` and then each of `ROADBLOCK_WIDER_REACH` in turn, nearest first
## (`_paths_reach_between()`), and a place counts when ground she can touch it from is reached and
## is reachable from home (`_reachable_from_home()`):
##
## 1. **a roadblock the day placed** (`_a_roadblock_the_day_placed()`), put in the world now if it
##    is not and kept there (`EventManager.keep_live()`); it may already be in her view, since it
##    stood there all along;
## 2. otherwise **a swap** (`_section_to_swap()`): the route-adjacent section of the day's
##    locations nearest along her paths, out of her sight, whose whole content is replaced by a
##    roadblock across it (`EventManager.swap_in_a_section()`; inbox #1185 in gentle-owl: "if we don't find one
##    closeby we swap one off screen route adjacent event with a roadblock", "it replaces the content
##    of the section with the roadblock"). Two things narrow it. Nothing of the section, neither what
##    it holds nor the roadblock to come, may be in her view, which is the design's "off screen". And
##    a section holding one of the city's fixed parts is passed over (`EventPlan.is_a_fixed_part()`):
##    the region wall, the doors, the seals, the masts and the ambient rows, which the player gave
##    phases of their own, the orchestrator's reading. Nothing else does: not how far it is, not
##    whether what it holds stands still or has noticed her, and not a placement rule asked again.
##
## **The units round where she read the mark draw first**, out to the widest ring and
## `Tuning.EVENT_DRAW_AHEAD` beyond (`_draw_the_ground_round_her()`), so her paths to a roadblock
## the day placed are walked over ground no unit drawn later can shut, and it lies inside the
## ground drawn round her; a section swapped in further off is asked like any place beyond that
## ground (`_section_to_swap()`, `_she_can_be_sent_to()`).
##
## **Nothing is added in the walk** (inbox #1185 in gentle-owl): with neither, which only a day with no open
## route-adjacent section reachable from her leaves, the task has no roadblock, and the run log says
## so. Nothing is checked live: neither closes a route, since each stands off them.
## Joined to the day's plan, the task's roadblock is one more live roadblock the arrow chooses among.
## With no mark (a rig that starts the task without one) it is looked for from where she stands.
func _place_the_roadblock_near(mark: Vector2) -> EventInstance:
	var def: EventDef = _rows.by_id(_step.task_event_id) if _step else null
	if not def or not _events:
		return null
	var her := _where_she_read_it(mark)
	if her == Vector2.INF:
		return null
	var reaches: Array[float] = [NEAR_THE_MARK]
	reaches.append_array(ROADBLOCK_WIDER_REACH)
	# Before her paths are walked: a body a unit draws later must not shut one.
	_draw_the_ground_round_her(her, reaches.back())
	var paths := _paths_reach_between(her, 0.0, reaches.back())
	for reach in reaches:
		var found := _a_roadblock_the_day_placed(_step.task_event_id, paths, reach)
		if found:
			var kept := _events.keep_live(_step.task_event_id, found.placed_at())
			if kept:
				_ground = _touched_from(found, paths, reach)
				_trace.note("contact", "the task takes the roadblock the day placed at %s, %.0fpx from the mark"
						% [RunTrace.tile(_map.world_to_tile(found.placed_at())),
						found.placed_at().distance_to(her)])
				return kept
	var to_swap := _section_to_swap(def, her, paths)
	if to_swap:
		var swapped := _events.swap_in_a_section(to_swap.section(), to_swap.roadblock())
		if swapped:
			_ground = to_swap.ground()
			_trace.note("contact", "the task's roadblock is put across a section at %s, %.0fpx from the mark"
					% [RunTrace.tile(_map.world_to_tile(swapped.body_position())),
					swapped.body_position().distance_to(her)])
			return swapped
	_trace.note("contact", ("no roadblock the day placed is within %.0fpx of her paths and no " +
			"section beside her routes can take one; the task has no roadblock") % reaches.back())
	return null

## How far out from where she read the mark day 13's roadblock is looked for, in turn, past the
## `NEAR_THE_MARK` circle: half a block and a street further, then a whole block and a street — the
## next block out, still nearer than the far side of a district, and the widest dawn stands one
## within of every stretch of her routes (`RuledRoadblockGround.TASK_ROW_CLOSE_BY`). *(Proposed, not
## asked for: the player's "closeby" sets no number.)*
const ROADBLOCK_WIDER_REACH: Array[float] = [
	NEAR_THE_MARK + (Tuning.BLOCK_SIZE / 2.0 + Tuning.STREET_WIDTH) * Tuning.TILE_SIZE,
	RuledRoadblockGround.TASK_ROW_CLOSE_BY,
]

## **The nearest roadblock the day placed that her paths reach within `reach`**: a placed, unspent
## plan of the row `id`, not a region door's body or the wall's own (`is_door()`,
## `is_in_the_wall()`), with ground she can touch it from among `paths` (`tile -> its distance from
## her`) closer than `reach` and reachable from home. Null when none is.
func _a_roadblock_the_day_placed(id: String, paths: Dictionary,
		reach: float) -> EventPlan:
	var nearest: EventPlan = null
	var nearest_distance := INF
	for plan in _walk.placed_and_unspent():
		if plan.row_id() != id or plan.is_door() or plan.is_in_the_wall():
			continue
		var from := _touched_from(plan, paths, reach)
		var distance := float(paths[from]) if from != NO_TILE else INF
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = plan
	return nearest

## **The section day 13's task puts its roadblock across when none is close by**: the route-adjacent
## section of the day's locations (`WalkEvents.locations()`) nearest along her paths from `her`, by
## the nearest of its own tiles they reach that is reachable from home (`_reachable_from_home()`,
## `DayLocations.nearest_section_in()`), with no cap on how far: `paths`, the paths the close-by
## search walked, first, then her paths over the whole city where those reach none. Of those, the
## first where the roadblock `def` stands across it (`EventScheduler.across_the_section()`: off the
## main road, on its carriageway), with neither it, drawn where its body stands
## (`EventPlan.body_at()`, on its kerb), nor anything the section holds in her view
## (`_drawing_shows()`), and holding none of the city's fixed parts (`EventPlan.is_a_fixed_part()`).
## Each roadblock checked is built on a fresh stream, never the director's, since a stationary one
## draws nothing. **And it is one she can be sent to** (`_she_can_be_sent_to()`, asked of the
## nearest of its tiles her paths reach that is reachable from home,
## `_ground_she_can_be_sent_to_in()`), since a section across the city may lie beyond the ground
## drawn round her: asked after the two checks that read nothing a unit draws and before what the
## section holds is looked at, which a confirmation's own draw round the place may add to.
## Answers the section, the roadblock checked across it and the ground asked (`SectionToSwap`),
## the very plan whose place was asked of her view, so what is put there is what was checked; null
## where none does or the walk has no locations. *Read as, the orchestrator's and open to
## correction:* nearest along her paths, a section not yet drawn taken like any other (fork 7 of the
## placement proposal); and the city's fixed parts, which the player gave phases of their own, are not
## the day's events to replace, while the burnt shell, "just regular events" to the player, is
## (inbox #1185 in gentle-owl).
func _section_to_swap(def: EventDef, her: Vector2, paths: Dictionary) -> SectionToSwap:
	var locations := _walk.locations()
	if not locations:
		return null
	var row := def.for_day(_day)
	var checked := {}
	var may_take := func(section: Location, searched: Dictionary) -> bool:
		# Stationary, so it draws nothing from a stream: a fresh one, never the director's.
		var across := EventScheduler.across_the_section(row, _builder, _map, section,
				RandomNumberGenerator.new())
		if across == null or _drawing_shows(row, across.body_at()):
			return false
		var ground := _ground_she_can_be_sent_to_in(section, searched, her)
		if ground == NO_TILE:
			return false
		for plan in _walk.placed_within(_map.tile_rect_to_world(section.tiles())):
			if plan.is_a_fixed_part() or _drawing_shows(plan.row(), plan.where_it_stands_now()):
				return false
		checked[section] = SectionToSwap.new(section, across, ground)
		return true
	var section := locations.nearest_section_in(PlacementView.View.ROUTE_ADJACENT, paths,
			_reachable_from_home, may_take.bind(paths))
	if not section:
		var whole_city := Vector2(Tuning.CITY_BLOCKS * CityMap.period()).length() * Tuning.TILE_SIZE
		var over_the_city := _paths_reach_between(her, 0.0, whole_city)
		section = locations.nearest_section_in(PlacementView.View.ROUTE_ADJACENT, over_the_city,
				_reachable_from_home, may_take.bind(over_the_city))
	return checked[section] if section else null

## **The ground of `section` she can be sent to** (`_she_can_be_sent_to()`, from where she stands,
## `her`): the nearest of its tiles along `paths` (`tile -> its distance from her`) that is
## reachable from home, the tile `DayLocations.nearest_section_in()` ranks the section by, where
## that one passes; `NO_TILE` where her paths reach none or it is refused.
func _ground_she_can_be_sent_to_in(section: Location, paths: Dictionary, her: Vector2) -> Vector2i:
	var tiles := section.tiles()
	var nearest := NO_TILE
	var nearest_distance := INF
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			var tile := Vector2i(x, y)
			if paths.has(tile) and float(paths[tile]) < nearest_distance \
					and _reachable_from_home(tile):
				nearest_distance = float(paths[tile])
				nearest = tile
	# The roadblock replaces what the section holds, so nothing more is asked of the tile.
	var whatever_stands_there := func(_tile: Vector2i) -> bool:
		return true
	if nearest == NO_TILE or not _she_can_be_sent_to(nearest, her, whatever_stands_there):
		return NO_TILE
	return nearest

## **The section day 13's swap takes, the roadblock checked across it and the ground she is sent
## to for it** (`_section_to_swap()`): the three answers one search found, kept together so the
## roadblock placed is the one checked and the ground named is the one asked.
class SectionToSwap extends RefCounted:
	var _section: Location
	var _roadblock: EventPlan
	var _ground: Vector2i

	func _init(section: Location, roadblock: EventPlan, ground: Vector2i) -> void:
		_section = section
		_roadblock = roadblock
		_ground = ground

	## The section the roadblock goes across.
	func section() -> Location:
		return _section

	## The roadblock checked across it, out of her view.
	func roadblock() -> EventPlan:
		return _roadblock

	## The tile of the section she is sent to, which passed
	## `ResistanceDirector._she_can_be_sent_to()`.
	func ground() -> Vector2i:
		return _ground

## **The nearest ground along her paths she can touch `plan` from** (`paths`, `tile -> its distance
## from her`): a tile within its touch reach (`RuledRoadblockGround.tiles_touching()`),
## reachable from home and closer along her paths than `reach`, or `NO_TILE` when none is.
func _touched_from(plan: EventPlan, paths: Dictionary, reach: float) -> Vector2i:
	var from := NO_TILE
	var nearest := INF
	for tile in RuledRoadblockGround.tiles_touching(_map, plan):
		if not paths.has(tile):
			continue
		var distance: float = paths[tile]
		if distance >= reach or distance >= nearest or not _reachable_from_home(tile):
			continue
		nearest = distance
		from = tile
	return from

## The tiles her paths from `her` reach at least `near` and less than `far` from her own tile's
## centre, walked tile by tile over walkable ground the day's obstruction leaves open
## (`DayReach.paths_within()`, the walk dawn measures close by with too), as
## `_follow_the_paths_to_the_edge()` walks them but on past the circle's edge. `tile -> its distance
## from her own tile's centre`.
func _paths_reach_between(her: Vector2, near: float, far: float) -> Dictionary:
	var start := _map.world_to_tile(her)
	if not _map.is_walkable(start):
		return {}
	var found := {}
	var reached := _reach().paths_within(_map, [start] as Array[Vector2i], _map.tile_to_world(start),
			far)
	for tile: Vector2i in reached:
		if tile != start and reached[tile] >= near:
			found[tile] = reached[tile]
	return found

## Where day 9's task points: one of today's region-wall doors — a `StreetNetwork.Segment` from
## `DayStreets.region_plan().door_segments()` — at its own crossing tile, chosen the same reachable-among-
## candidates way `_pick_reachable()` already chooses a mark's alley. `Vector2.INF` if the city
## opened none, which does not happen on this task's own day: `Tuning.REGION_WALL_FIRST_DAY`
## equals the day this task is offered on. The pool is `NarrowTargetPool.tiles()`,
## which leaves out any door on a street bordering the home block — see that function's own doc for
## why `allow_held` below would otherwise let one through.
func _place_at_a_door(rng: RandomNumberGenerator, her := Vector2.INF) -> Vector2:
	var candidates := NarrowTargetPool.tiles(
			_step_of_kind(ResistanceSteps.TargetKind.DOOR), _map, _region_plan())
	if candidates.is_empty():
		return Vector2.INF
	# `allow_held` is not optional here, it is the whole placement: every remaining tile sits on
	# a segment `EventManager.start_day()` already held for the day (held so no catalogue row may
	# be sited on a door — see `CityMap.held`), and this director runs after that. The
	# held filter would refuse the exact ground the task names: with it applied, every door
	# candidate read `held` and step 8 answered `Vector2.INF` in every run — "nowhere to go" — so
	# the crossing task never appeared at all. It does not reopen the home-block exemption: that
	# ground was filtered out of the pool, before `allow_held` ever gets a say.
	var tile := _pick_reachable(candidates, rng, true, her)
	if tile == Vector2.INF:
		return Vector2.INF
	return _a_gatehouse_of_the_door_at(_map.world_to_tile(tile), rng)

## The door's line the crossing is watched on (`_on_door_crossed()`): the position of the door
## today's day-9 task names (its gate, over the road) and the street's own axis, which every body
## of the door shares. `Vector2.INF` until a day 9 sets it; nothing clears it after.
var _door_at := Vector2.INF
var _door_axis := Vector2.ZERO

## One of the two gatehouses of the district door whose segment holds `tile` (its
## `checkpoint_hut`s, one on each pavement, `RegionPlanner._add_door_bodies()`), drawn once by the
## day's RNG and fixed for the day — the arrow ends on it. *(The player: "The gate crossing task
## should point the arrow on the gatehouse and crossing should be the test no proximity" · "No it
## should choose one".)* Records the door's line for the crossing. `tile` itself when the door
## has no bodies today, which a door on its own day always has.
func _a_gatehouse_of_the_door_at(tile: Vector2i, rng: RandomNumberGenerator) -> Vector2:
	_door_at = Vector2.INF
	_door_axis = Vector2.ZERO
	var region_plan := _region_plan()
	if not region_plan:
		return _map.tile_to_world(tile)
	for segment in region_plan.door_segments():
		if not segment.tile_rect().has_point(tile):
			continue
		var area := _map.tile_rect_to_world(segment.tile_rect())
		var houses: Array[EventPlan] = []
		for body in region_plan.door_plans():
			if not area.has_point(body.placed_at()):
				continue
			if body.is_a_boom():
				_door_at = body.placed_at()
				_door_axis = body.faces()
			elif body.detains_again():
				houses.append(body)
		if houses.is_empty():
			return _map.tile_to_world(tile)
		houses.sort_custom(func(a: EventPlan, b: EventPlan) -> bool:
			return a.placed_at().x < b.placed_at().x \
					or (a.placed_at().x == b.placed_at().x and a.placed_at().y < b.placed_at().y))
		# A door with no boom today: its line is one of its own gatehouses' — this door's own
		# bodies share its street's axis, where another door's need not.
		if _door_at == Vector2.INF:
			_door_at = houses[0].placed_at()
			_door_axis = houses[0].faces()
		return houses[rng.randi_range(0, houses.size() - 1)].placed_at()
	return _map.tile_to_world(tile)

## **Day 9 is done by crossing the door, never by standing near it** *(the player: "Cross at this
## district door" · "Should trigger on the action not on a proximity test")*: `EventManager`'s
## `door_crossed` — she was let out on the far side after the inspection, or walked through the
## door's line and stayed across while its crossing warning ran
## (`CheckpointController._run_the_crossing_warning()`) — completes the task when it is the
## named door, in either direction. A crossing of
## any other door does nothing.
##
## **Only an inspected crossing sends the trap.** Walked under a raised boom (`inspected`
## false), the door sets its own guard on her (`CheckpointController._set_a_guard_on_her()`),
## and that guard is the whole of the crossing's price: no robber comes from off screen as well.
## *(2026-10-04, the player, asked whether both should come at once: "(a)" — under the boom only
## the guard, the robber only after an inspected crossing.)* `_walked_under_the_door` carries
## that into `_on_contact_completed()`, which `complete_now()` calls before it returns.
func _on_door_crossed(at: Vector2, axis: Vector2, inspected: bool) -> void:
	if not _step or _step.target_kind != ResistanceSteps.TargetKind.DOOR or not _contact \
			or _contact.is_finished() or _door_at == Vector2.INF:
		return
	if absf((at - _door_at).dot(_door_axis)) > 1.0 or absf(axis.dot(_door_axis)) < 0.99 \
			or at.distance_to(_door_at) > Tuning.STREET_WIDTH * Tuning.TILE_SIZE * 0.5:
		return
	_trace.note("contact", "step %d: she crossed the district door at %s, %s" % [_step.index,
			RunTrace.tile(_map.world_to_tile(_door_at)),
			"let through after the inspection" if inspected else "under the boom, not inspected"])
	_walked_under_the_door = not inspected
	_contact.complete_now()
	_walked_under_the_door = false

## Set only while `_on_door_crossed()` completes day 9's task from a walk under the boom, so the
## completion it calls sends no trap: the door's own guard is already after her.
var _walked_under_the_door := false

## Where day 12's task points: the swing of the one park the city chose for it
## (`CityGenerator.swing_park()`), forced open today whatever its arc has reached
## (`CityState.purpose_of()`), at the same point `City._dress_block()` draws the swing frame at
## (`CityMap.swing_position()`). The pool is `NarrowTargetPool.tiles()`, one tile, which
## the day's planning keeps reachable from home; `Vector2.INF` only on a day that park is not open,
## which on its own day is a city `CityGenerator.validation_problems()` refused.
func _place_at_a_swing(rng: RandomNumberGenerator, her := Vector2.INF) -> Vector2:
	if not _map:
		return Vector2.INF
	var tile := _pick_reachable(NarrowTargetPool.tiles(
			_step_of_kind(ResistanceSteps.TargetKind.PARK_SWING), _map, null), rng, false, her)
	if tile == Vector2.INF:
		return Vector2.INF
	var layout: BlockLayout = _map.layout_of(CityGenerator.swing_park(_map))
	return _map.swing_position(layout.playground_rect()) if layout else tile

## **The station's door point on its facade**: the middle of the drawn door
## (`Building._draw_front_overlay()`, centred on the two pavement tiles of
## `CityMap.power_station_door_tiles()`), half a tile up the ground floor — the same point
## `CityFronts.way_in_behind()` gives a building's door, so the same `DOOR_REACH` covers the pavement in
## front of it the same way. One tile above the pavement rect's centre, which is half a tile below
## the wall line.
static func station_door_point(map: CityMap) -> Vector2:
	return map.power_station_door_position() + Vector2.UP * Tuning.TILE_SIZE

## Where day 11's task points: beside the foot of one of today's live loudspeaker masts
## (`EventManager.mast_foot()`'s own point, the plan's position), drawn by the day's RNG among the
## masts she can reach, weighted toward the nearer ones (`_weighted_mast_index()`). `Vector2.INF`
## when no mast stands near her, none can be put up there, and she can be sent to none standing
## anywhere else: either none stands (from `Tuning.MAST_FIRST_DAY` on, only a day whose holds took
## every site, or a scene recipe, which installs no mast it does not name), or each that does is
## refused (`_nearest_confirmed_mast()`).
##
## **Reachable is asked of the ground beside the foot, not of the foot.** The pole is a body
## (`EventScheduler.blocked_by()` paints its disc over the foot's own tile), and she touches it
## from beside it. So a mast counts when one of the four tiles beside its foot is legal,
## unobstructed ground reachable from home — the same refusals every placement in this file keeps.
## The contact stands on the foot itself, where the arrow ends (`_shape_the_touch()`), and a touch
## counts within 56px of it, which the tile beside it (32px) is well inside.
##
## **A mast already silenced is not offered again**, which only a run whose day 11 was replayed
## after a won attempt could meet; the draw is over the plans in the day's own order, so the same
## day draws the same mast every time.
##
## **Near the mark she read** (`mark`; `_place_contact()` says why): only the masts she reaches by following
## a path from where she read it to the edge of the circle round her (`_follow_the_paths_to_the_edge()`,
## the tile beside the foot inside the circle or on its edge) are drawn among. **When none is, a mast is queued as the next event the day generates** near her
## (`_add_a_mast_near()`, `EventManager.queue_a_mast()`) — the city's six fixed sites (M180's "the
## same sites every day") leave most marks with no mast near, and the player chose a new mast over a
## far one: *"The 6 masts rule is stupid anyway. It doesn't come from me. And it actually makes it
## harder to encounter masts. We need to discuss this again but not now. Now just add a new mast
## close by"* (2026-10-03, quiet-yak, inbox #486). Only where no ground near the mark can take one is the offered mast
## nearest the mark that she can be sent to the one (`_nearest_confirmed_mast()`), and
## where none is the task has no place, as with no live mast. **No live mast anywhere is no mast
## near her**, so a mark still has one put up beside it. `Vector2.INF` for `mark` (a rig placing the task without a mark) draws among
## them all.
##
## **The ground she is sent to is the tile beside the foot** (`_ground`): a mast near her stands
## inside the ground drawn round where she read the mark (`_draw_the_ground_round_her()`), her
## paths reaching the tile beside it.
func _place_at_a_mast(rng: RandomNumberGenerator, mark := Vector2.INF) -> Vector2:
	_mast_id = ""
	if not _events:
		return Vector2.INF
	_draw_the_ground_round_her(mark)
	var ground := _spawn_siting.ask_of_ground()
	var offered: Array[EventPlan] = []
	var beside: Array[Vector2i] = []
	for plan in _events.plans():
		var sides := _ground_beside_a_mast(plan, ground)
		if not sides.is_empty():
			offered.append(plan)
			beside.append(sides[0])
	# No live mast anywhere is no mast near, so a mark still has one put up beside it below — a day
	# whose holds took every site, or a scene recipe, which installs no mast it does not name.
	if offered.is_empty() and mark == Vector2.INF:
		return Vector2.INF
	if mark != Vector2.INF:
		_follow_the_paths_to_the_edge(_where_she_read_it(mark))
		var near_plans: Array[EventPlan] = []
		var near_beside: Array[Vector2i] = []
		for i in offered.size():
			if _circle_inside.has(beside[i]) or _circle_edge.has(beside[i]):
				near_plans.append(offered[i])
				near_beside.append(beside[i])
		if near_plans.is_empty():
			var added := _add_a_mast_near(mark)
			if not added.is_empty():
				_mast_id = DawnMasts.added_mast_id(_map.tile_to_world(added[0]))
				_ground = added[1]
				return _map.tile_to_world(added[0])
			var stand_in := _nearest_confirmed_mast(offered, beside, ground, mark)
			_trace.note("contact", ("no mast stands where a path reaches the %.0fpx circle round her and "
					+ "none could be put up; the nearest live one a way is confirmed to is %s") % [
					NEAR_THE_MARK, "none" if stand_in < 0
					else "%.0fpx from the mark" % offered[stand_in].placed_at().distance_to(mark)])
			if stand_in < 0:
				return Vector2.INF
			near_plans.append(offered[stand_in])
			near_beside.append(beside[stand_in])
		offered = near_plans
		beside = near_beside
	var index := _weighted_mast_index(beside, rng)
	_mast_id = offered[index].mast_id()
	_ground = beside[index]
	return offered[index].placed_at()

## The index in `offered` of the live mast nearest `mark` anywhere in the city that she can be sent
## to (`_she_can_be_sent_to()`, which, of a mast beyond the ground drawn round her, draws the units
## along a way from home and round the tile beside it, and asks once more that no body stands on
## it), or -1 when none is. `_place_at_a_mast()`'s fallback, with no cap on how far it stands, so
## it may stand beyond the ground drawn round where she read the mark: the masts are asked nearest
## first (by `beside[i]`, the first side of each foot she touches it from) and the first that
## passes is the answer, the nearest found again by a scan after each refusal, so a mast is asked
## only where the ones nearer were refused and the whole list is never ordered. **Every side of a
## foot she can touch it from is asked in turn** (`_ground_beside_a_mast()`), as the red arrow
## counts a mast by any of them (`_mast_answers()`), and `beside[i]` is left the side that
## passed.
func _nearest_confirmed_mast(offered: Array[EventPlan], beside: Array[Vector2i],
		ground: SpawnSiting.Ask, mark: Vector2) -> int:
	var standing := func(tile: Vector2i) -> bool:
		return _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground,
				_map.tile_to_world(tile))
	var her := _she_stands_at(mark)
	var refused := {}
	while refused.size() < offered.size():
		var nearest := -1
		var nearest_distance := INF
		for i in offered.size():
			var distance := _map.tile_to_world(beside[i]).distance_to(mark)
			if not refused.has(i) and distance < nearest_distance:
				nearest = i
				nearest_distance = distance
		for side in _ground_beside_a_mast(offered[nearest], ground):
			if _she_can_be_sent_to(side, her, standing):
				beside[nearest] = side
				return nearest
		refused[nearest] = true
	return -1

## **The ground beside the foot of the mast `plan` she touches it from**: the tiles beside its foot,
## left, right, up and down in that order, that are legal, unobstructed ground (`ground`,
## `SpawnSiting.CONTACT_GROUND`) reachable from home. Empty for a plan that is no live mast: not a
## mast, silenced, not placed, or with its foot on a closed street or the home block.
func _ground_beside_a_mast(plan: EventPlan, ground: SpawnSiting.Ask) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if not plan.is_a_live_mast() or not plan.is_placed():
		return found
	var foot := _map.world_to_tile(plan.placed_at())
	if _map.is_closed(foot) or _map.is_on_home_block(foot):
		return found
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var tile := foot + side
		if _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground,
				_map.tile_to_world(tile)) and _reachable_from_home(tile):
			found.append(tile)
	return found

## Queues one more mast near `mark` for day 11's task, when no live mast stands where her paths
## reach within the circle round her (`_place_at_a_mast()`), and answers `[its foot, the tile beside
## it she touches it from]`, or `[]` when nothing near her can take one. The director only offers
## the ground; the mast is generated by the scheduler's own acceptance among it
## (`EventManager.queue_a_mast()`, *"if there is a mast queued up that will be the next event to be
## generated"*). The ground offered is sidewalk or square, where `MastSites` stands every mast:
##
## - where one of her paths first reaches the edge of the circle round her (`_circle_edge`), with a
##   tile beside it reached too, and out of her view (`TASK_HALF_EXTENT`), so it is never seen to
##   appear;
## - passing every refusal a contact's ground passes (`SpawnSiting.CONTACT_GROUND`, no body on
##   it, reachable
##   from home);
## - ground a site would be offered on (`MastSites.is_eligible()`: off the home street,
##   its field off a calm interior and off every place a region door could stand).
func _add_a_mast_near(mark: Vector2) -> Array[Vector2i]:
	var added: Array[Vector2i] = []
	if not _events:
		return added
	var ground := _spawn_siting.ask_of_ground(TASK_BOX)
	var door_points := _doors_a_mast_keeps_clear_of()
	var feet: Array[Vector2i] = []
	var beside_of := {}
	for tile in _edge_tiles_a_mast_may_stand_on():
		var world := _map.tile_to_world(tile)
		if not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, ground, world):
			continue
		if not _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, world) \
				or not _reachable_from_home(tile) or not MastSites.is_eligible(_rows, world,
				_map, door_points):
			continue
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := tile + side
			if _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground,
					_map.tile_to_world(next)) \
					and _reachable_from_home(next) \
					and (_circle_edge.has(next) or _circle_inside.has(next)):
				feet.append(tile)
				beside_of[tile] = next
				break
	var plan := _events.queue_a_mast(feet)
	if not plan:
		_trace.note("contact", "no ground where her paths reach the %.0fpx circle can take a mast"
				% NEAR_THE_MARK)
		return added
	var foot := _map.world_to_tile(plan.placed_at())
	_trace.note("contact", "a mast is generated at %s for the task, %.0fpx from the mark"
			% [RunTrace.tile(foot), plan.placed_at().distance_to(mark)])
	added.append(foot)
	added.append(beside_of.get(foot, foot))
	return added

## **The tiles of the circle's edge a mast may stand on** (sidewalk and square, where `MastSites`
## stands every mast), in the order `CityMap.tiles_of_type()` lists them: every sidewalk tile row
## by row, then every square tile. A walk of the city's tens of thousands of tiles asked of the
## circle's few dozen is a walk of the circle, in the order the city's walk would find them in, so
## the feet offered and the mast the siting lays are the same.
func _edge_tiles_a_mast_may_stand_on() -> Array[Vector2i]:
	var sidewalks: Array[Vector2i] = []
	var squares: Array[Vector2i] = []
	for tile: Vector2i in _circle_edge:
		match _map.tile_at(tile):
			GameEnums.TileType.SIDEWALK:
				sidewalks.append(tile)
			GameEnums.TileType.SQUARE:
				squares.append(tile)
	sidewalks.sort_custom(_is_listed_before)
	squares.sort_custom(_is_listed_before)
	sidewalks.append_array(squares)
	return sidewalks

## Whether `a` comes before `b` in a listing of tiles by type (`CityMap.tiles_of_type()`): row by row,
## left to right.
static func _is_listed_before(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)

## **Where a region door could stand** (`MastSites.possible_door_points()`), the points a mast's field
## keeps clear of (`MastSites.is_eligible()`): the same for every tile of a city, worked out the first
## time it is asked (the dawn of the day whose task puts a mast up near the mark, so the touch finds it
## made) and kept with the map. A city with no region boundary has none, and asks again for nothing.
func _doors_a_mast_keeps_clear_of() -> PackedVector2Array:
	if _mast_door_points.is_empty():
		_mast_door_points = MastSites.possible_door_points(_map)
	return _mast_door_points

## `_doors_a_mast_keeps_clear_of()`'s answer, kept for the map `setup()` was handed.
var _mast_door_points := PackedVector2Array()

## The near mast's edge over the far one: index `i`'s weight is `1.0 / d^2`, `d` the straight-line
## distance from where she is when the task is placed (`_player_position()`) to `beside[i]`, the tile that draw would stand her on. Straight-line rather than a walked
## distance: `ReachabilityGrid` (`src/routes/reachability_grid.gd`) answers only whether a tile is
## reached, never how far, so there is no cheap walking distance on hand to weight by instead. `d`
## is floored at one tile (`Tuning.TILE_SIZE`, 32px) so a mast whose contact tile she already
## stands beside does not carry a near-infinite weight over every other. One `rng.randf()` call —
## the same single draw off the day's RNG `_kind_for()` in `poster_walls.gd` makes for a weighted
## pool — so the draw is still random and still exactly reproducible for the same seed and the same
## route: her position at the moment of the draw is itself determined by the route that got her
## there. **Where her stroller is not there to ask** (none handed, or freed: `_player_position()`
## answers `Vector2.INF`) the distances are taken from the doorstep, as every read of her position
## in this file has a place of its own to fall back to (the contact for `_set_the_task_guard_on_her()`,
## the mark for `_where_she_read_it()`): with no point to measure from every weight would be zero
## and the draw would fall on the last mast whatever the distances, rather than staying a weighted
## draw. `main` hands her right after `setup()`, so a played day always measures from her.
func _weighted_mast_index(beside: Array[Vector2i], rng: RandomNumberGenerator) -> int:
	var from := _player_position()
	if from == Vector2.INF:
		from = _map.doorstep_world_position()
	var weights: Array[float] = []
	var total := 0.0
	for tile in beside:
		var d := maxf(from.distance_to(_map.tile_to_world(tile)), float(Tuning.TILE_SIZE))
		var weight := 1.0 / (d * d)
		weights.append(weight)
		total += weight
	var pick := rng.randf() * total
	var chosen := 0
	for i in weights.size():
		chosen = i
		pick -= weights[i]
		if pick < 0.0:
			break
	return chosen

## Silences the mast day 11 sent her to, for the rest of the run: today through
## `EventManager.silence_mast()`, and every later day through the scar it leaves
## (`DawnMasts.SILENCED_MAST`), which `DawnMasts` reads before a mast's plan
## is ever made. A scar rather than a field of its own on `RunState` because it is exactly what a
## scar is — a permanent mark on the city left by what happened on an earlier day — and so it is
## saved, and given back with a lost day, by what already does both for the burnt shell.
func _silence_the_mast() -> void:
	if _mast_id == "" or not _events:
		return
	var foot := _events.mast_foot(_mast_id)
	_events.silence_mast(_mast_id)
	if foot != Vector2.INF:
		_run.add_scar(DawnMasts.SILENCED_MAST, foot)
	_trace.note("contact", "mast %s is silenced for the rest of the run" % _mast_id)

## How far from where she touched the mark the neighbor has to start, at least: off screen, so they
## walk into view rather than appear in it — the same distance an unseen mark is kept at.
const NEIGHBOR_CLEAR_OF_HER := NOTICE_RADIUS
## How far either side of the walk `NEIGHBOR_WALK_HOME_SECONDS` asks for a start may be, in
## tiles of walk: the band a draw is made from, rather than the one ring of tiles at exactly that
## distance, which a closure or a park can leave empty.
const NEIGHBOR_WALK_BAND_TILES := 8

## Day 10's neighbor, out in the city and walking home: spawned on a sidewalk about
## `NEIGHBOR_WALK_HOME_SECONDS` of their own walk from her door, off screen from her, and
## given the walk itself as a path — down the day's own walking distance to the doorstep, over
## ground the day's closures and bodies leave open (`_reach()`, the day's own
## reachability answer), on sidewalks and crossings where they reach and over any walkable ground
## where they do not. **The walk is the deadline**: `EventCatalogue.neighbor_heading_home()` stops
## at the door (its route parks where it arrives), and `tick()` reads a parked neighbor as the task
## lost. Null when no start qualifies, which leaves the task with nowhere to go.
##
## The start is drawn by the day's RNG from the band of tiles `NEIGHBOR_WALK_BAND_TILES` either side
## of the walk asked for, in `tiles_of_type()`'s own order, so the same day draws the same start.
##
## **The units along the walk draw before the neighbor sets out** (`_draw_the_ground_along()`):
## the start is blocks away, over ground her walk may not have come near, and a body a unit draws
## there later would stand on the walk already given. So the walk is laid, the units round it
## drawn, and where that drew any it is laid again over what they shut, from the same start while
## that is still one the band offers, up to `WayConfirmation.PASSES` times; the neighbor is sent
## down the first walk a pass draws nothing round, or down the last one laid.
##
## **The walk is laid round every body standing** (`_bodies_standing_but_the_door()`), the ones that
## leave a way round them as well as the ones that shut one: a figure walking a laid route is stopped
## by a body it walks at, and the task would read as lost. A walk a body stands on after the last
## pass's draw is refused (`_walk_is_open()`), and the step has nowhere to go if none stands clear.
##
## **The start is the ground she is sent to** (`_ground`), asked like any other place where the
## contact is stood (`_begin_step()`): beyond the ground drawn round her, a way from home to it is
## confirmed, which may be another than the walk the neighbor is given.
func _send_the_neighbor_home() -> EventInstance:
	if not _events:
		return null
	_begin_the_neighbor_job_state(Vector2.INF, true)
	_nj["her_at"] = _player_position()
	if OS.has_environment("NJ_STEP"):
		# Trial: every piece and every step of a unit's draw is a call of its own.
		_nj["whole"] = false
		var calls := 0
		var every := func() -> bool: return true
		while not _advance_the_neighbor_job(every):
			calls += 1
		print("NJSTEPS %d" % (calls + 1))
	else:
		_nj["whole"] = true
		while not _advance_the_neighbor_job(Callable()):
			pass
	var sent: EventInstance = _nj["result"]
	_nj = {}
	return sent

const SPREAD_THE_NEIGHBOR := true
## Microseconds a tick of the neighbor job may spend, checked between pieces.
const NEIGHBOR_JOB_BUDGET_USEC := 2000
var _nj := {}

func _begin_the_neighbor_job_state(_her: Vector2, _whole: bool) -> void:
	_nj = {"stage": "pass", "pass": 0, "which": 0, "kept": NO_TILE, "laid_again": false,
			"def": _rows.neighbor_heading_home(),
			"door": _map.world_to_tile(_map.doorstep_world_position()),
			"wanted": _neighbor_walk_asked_for(), "ground": _spawn_siting.ask_of_ground(),
			"walks": _the_neighbors_walks(), "result": null, "whole": false, "ticks": 0,
			"ever_shut": {}, "ever_bodies": {}}

func _begin_the_neighbor_job(at_dawn: bool, mark: Vector2, her: Vector2) -> void:
	_begin_the_neighbor_job_state(her, false)
	_nj["her_at"] = _player_position()
	_nj["at_dawn"] = at_dawn
	_nj["mark"] = mark
	_nj["her"] = her
	_events.hold_what_is_ahead(true)
	_advance_the_neighbor_job_tick()

func _advance_the_neighbor_job_tick() -> void:
	var began := Time.get_ticks_usec()
	var spent := func() -> bool: return Time.get_ticks_usec() - began >= NEIGHBOR_JOB_BUDGET_USEC
	var stage_before: String = _nj["stage"]
	var done := _advance_the_neighbor_job(spent)
	_nj["ticks"] = int(_nj["ticks"]) + 1
	print("LAP tick job_tick=%d stage_in=%s stage_out=%s spent=%.2f" % [_nj["ticks"], stage_before, _nj["stage"],
			(Time.get_ticks_usec() - began) / 1000.0])
	if done:
		var neighbor: EventInstance = _nj["result"]
		var at_dawn: bool = _nj["at_dawn"]
		var mark: Vector2 = _nj["mark"]
		var her: Vector2 = _nj["her"]
		_nj = {}
		_events.hold_what_is_ahead(false)
		var began2 := Time.get_ticks_usec()
		_stand_the_contact(neighbor, null, false, at_dawn, mark, her)
		print("LAP tick stand_the_contact=%.2f" % ((Time.get_ticks_usec() - began2) / 1000.0))

func _cancel_the_neighbor_job() -> void:
	if _nj.is_empty():
		return
	_nj = {}
	if _events:
		_events.hold_what_is_ahead(false)

## Runs the job's pieces in `_send_the_neighbor_home()`'s own order until `spent` (a callable, or
## none) says so between two pieces; answers whether it is over, its result in `_nj["result"]`.
func _advance_the_neighbor_job(spent: Callable) -> bool:
	var whole: bool = _nj["whole"]
	var walks: Array = _nj["walks"]
	var door: Vector2i = _nj["door"]
	var wanted: int = _nj["wanted"]
	var ground: SpawnSiting.Ask = _nj["ground"]
	var her_at: Vector2 = _nj["her_at"]
	while true:
		var stage: String = _nj["stage"]
		if stage == "pass":
			if int(_nj["pass"]) >= WayConfirmation.PASSES:
				return _end_the_neighbor_job(null)
			# What the touch's tick shut stays shut for the job, whatever a body that left since
			# no longer shuts: the walk is the one the touch's tick would have laid.
			var ever: Dictionary = _nj["ever_shut"]
			ever.merge(_neighbor_walk_shut())
			var ever_bodies: Dictionary = _nj["ever_bodies"]
			ever_bodies.merge(_bodies_standing_but_the_door())
			_nj["shut"] = ever.duplicate()
			_nj["laid_again"] = false
			_nj["which"] = 0
			_nj["stage"] = "lay"
		elif stage == "lay":
			var kf: KeptWalkField = walks[int(_nj["which"])]
			_nj["field"] = kf.lay(door, _nj["shut"])
			_nj["stage"] = "start"
		elif stage == "start":
			var field: PackedInt32Array = _nj["field"]
			var kept: Vector2i = _nj["kept"]
			var start := kept if _is_a_neighbor_start(field, wanted, kept, ground, her_at) \
					else _a_neighbor_start(field, wanted, ground, her_at)
			_nj["start"] = start
			_nj["stage"] = "next_which" if start == NO_TILE else "home"
		elif stage == "home":
			var field: PackedInt32Array = _nj["field"]
			var start: Vector2i = _nj["start"]
			var path := _walk_home(field, start)
			_nj["path"] = path
			_nj["points"] = _points_along(path)
			_nj["i"] = 0
			_nj["drew"] = false
			_nj["stage"] = "units"
		elif stage == "units":
			var points: PackedVector2Array = _nj["points"]
			var no_spend := Callable() if whole else spent
			var never := func() -> bool: return false
			while int(_nj["i"]) < points.size():
				var r := _events.draw_the_ground_round_stepped(points[int(_nj["i"])],
						Tuning.EVENT_DRAW_AHEAD, never if whole else no_spend)
				if r != 0:
					_nj["drew"] = true
				if r == 2:
					return false
				_nj["i"] = int(_nj["i"]) + 1
				if not whole and spent.call():
					return false
			_nj["stage"] = "after"
		elif stage == "after":
			var field: PackedInt32Array = _nj["field"]
			var start: Vector2i = _nj["start"]
			var path: PackedVector2Array = _nj["path"]
			var drew: bool = _nj["drew"]
			var pass_index: int = _nj["pass"]
			if drew and pass_index + 1 < WayConfirmation.PASSES:
				_nj["kept"] = start
				_nj["laid_again"] = true
				_nj["pass"] = pass_index + 1
				_nj["stage"] = "pass"
			elif drew and not _walk_is_open(path, _nj["ever_bodies"]):
				_nj["stage"] = "next_which"
			else:
				_trace.note("contact", "the neighbor is %d tiles of walk from home at %s"
						% [_map.distance_at(field, start), RunTrace.tile(start)])
				_ground = start
				return _end_the_neighbor_job(_events.spawn_extra(_nj["def"], path[0], path))
		elif stage == "next_which":
			_nj["which"] = int(_nj["which"]) + 1
			if int(_nj["which"]) < 2:
				_nj["stage"] = "lay"
			else:
				return _end_the_neighbor_job(null)
		if not whole and spent.is_valid() and spent.call():
			return false
	return false

func _end_the_neighbor_job(sent: EventInstance) -> bool:
	if sent == null and _pinned_neighbor != Vector2.INF:
		_scene_task_errors.append(("setup.task.neighbor %s is not a start the day could draw: a " +
				"sidewalk tile centre %d±%d tiles of walk from home, %.0fpx or more from her")
				% [_pinned_neighbor, _nj["wanted"], NEIGHBOR_WALK_BAND_TILES, NEIGHBOR_CLEAR_OF_HER])
	_nj["result"] = sent
	return true

## The points `_draw_the_ground_along()` draws round for `walk`, in its order.
func _points_along(walk: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	var stride := float(WayConfirmation.STEP * Tuning.TILE_SIZE)
	for k in walk.size():
		points.append(walk[k])
		if k + 1 == walk.size():
			break
		var along := stride
		while along < walk[k].distance_to(walk[k + 1]):
			points.append(walk[k].move_toward(walk[k + 1], along))
			along += stride
	return points

## How many tiles of walk from her door the neighbor's start is asked for: `NEIGHBOR_WALK_HOME_SECONDS`
## of their own walk.
func _neighbor_walk_asked_for() -> int:
	return roundi(NEIGHBOR_WALK_HOME_SECONDS * _rows.neighbor_heading_home().speed() / Tuning.TILE_SIZE)

## What the neighbor's walk home is laid round as the day stands: the ground the reach shuts and
## every body standing but the doorstep's own (`_bodies_standing_but_the_door()`). A copy.
func _neighbor_walk_shut() -> Dictionary:
	var shut := _reach().shut()
	shut.merge(_bodies_standing_but_the_door())
	return shut

## **The two walk fields the neighbor's walk is laid over**, made the first time they are asked for
## the day: the first one's ground is the carriageways as well as what the day shuts, where the walk
## goes over sidewalks and crossings alone, and the second's is only what the day shuts.
func _the_neighbors_walks() -> Array[KeptWalkField]:
	if _neighbor_walks.is_empty():
		var carriageways := {}
		for tile in _map.tiles_of_type(GameEnums.TileType.ROAD):
			carriageways[tile] = true
		_neighbor_walks = [KeptWalkField.new(_map, carriageways), KeptWalkField.new(_map, {})]
	return _neighbor_walks

## **Asks at the dawn of the day whose task is the neighbor's** the half of the start's ground the
## dawn fixes, over the band the dawn's walk field offers (`NeighborStarts.prime()`), so the tick
## that reads the mark asks it only of the tiles the day's draws moved into the band. Places
## nothing and rolls nothing. The field it lays is the one the touch's walk starts from (`KeptWalkField`),
## made over there for the ground the day's draws shut since, not swept again.
func _ask_ahead_for_the_neighbors_ground() -> void:
	if not _events:
		return
	var door := _map.world_to_tile(_map.doorstep_world_position())
	var field := _the_neighbors_walks()[0].lay(door, _neighbor_walk_shut())
	_neighbor_starts.prime(field, _neighbor_walk_asked_for(), _spawn_siting.ask_of_ground())

## **Every tile a solid body stands on** (`CityMap.obstructed_tiles()`), but the doorstep's own, which
## the walk is flooded from. A body that leaves a way round it shuts nothing in `DayReach`, yet stops
## a figure walking a laid route straight at it (`EventRouteWalk`: a route a solid stands on is over
## where it stands), so the neighbor's walk is laid round every body, not only the ones that shut.
func _bodies_standing_but_the_door() -> Dictionary:
	var standing := _map.obstructed_tiles().duplicate()
	standing.erase(_map.world_to_tile(_map.doorstep_world_position()))
	return standing

## Whether no tile of `walk` (its corners and the tile-aligned runs between them) has a body
## standing on it, the doorstep's own left out as in `_bodies_standing_but_the_door()`: a walk the
## figure can follow to its end.
func _walk_is_open(walk: PackedVector2Array, earlier := {}) -> bool:
	var standing := _bodies_standing_but_the_door()
	standing.merge(earlier)
	for k in walk.size() - 1:
		var from := _map.world_to_tile(walk[k])
		var to := _map.world_to_tile(walk[k + 1])
		var heading := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
		var tile := from
		while tile != to:
			if standing.has(tile):
				return false
			tile += heading
		if standing.has(to):
			return false
	return true

## **Draws the units round a walk** given as its corners (`walk`): round each corner and every
## `WayConfirmation.STEP` tiles of each run between two, out to `Tuning.EVENT_DRAW_AHEAD`
## (`EventManager.draw_the_ground_round()`), so no unit drawn later stands a body on it. Answers
## whether it drew any.
func _draw_the_ground_along(walk: PackedVector2Array) -> bool:
	var drew := false
	var stride := float(WayConfirmation.STEP * Tuning.TILE_SIZE)
	for k in walk.size():
		drew = _events.draw_the_ground_round(walk[k], Tuning.EVENT_DRAW_AHEAD) or drew
		if k + 1 == walk.size():
			break
		var along := stride
		while along < walk[k].distance_to(walk[k + 1]):
			drew = _events.draw_the_ground_round(walk[k].move_toward(walk[k + 1], along),
					Tuning.EVENT_DRAW_AHEAD) or drew
			along += stride
	return drew

## A sidewalk tile whose walk home is within `NEIGHBOR_WALK_BAND_TILES` of `wanted`, off screen
## from her and on ground a contact may stand on (`ground`, `SpawnSiting.ask_of_ground()`), drawn by
## the day's RNG — or `NO_TILE`.
func _a_neighbor_start(field: PackedInt32Array, wanted: int,
		ground: SpawnSiting.Ask, her: Vector2) -> Vector2i:
	var offered := _neighbor_starts.offered(field, wanted, ground, her)
	if _pinned_neighbor != Vector2.INF:
		# A scene's pin (`start_recipe_task()`): one of the starts the draw below chooses among, or
		# none — never the nearest one standing in for it.
		var pinned := _map.world_to_tile(_pinned_neighbor)
		return pinned if pinned in offered \
				and _map.tile_to_world(pinned).is_equal_approx(_pinned_neighbor) else NO_TILE
	if offered.is_empty():
		return NO_TILE
	return offered[_rng.randi_range(0, offered.size() - 1)]

## Whether `tile` is a start the neighbor's draw offers over `field`: a walk home within
## `NEIGHBOR_WALK_BAND_TILES` of `wanted`, off screen from her, on ground a contact may stand on
## (`ground`). False for `NO_TILE`.
func _is_a_neighbor_start(field: PackedInt32Array, wanted: int, tile: Vector2i,
		ground: SpawnSiting.Ask, her: Vector2) -> bool:
	if tile == NO_TILE:
		return false
	return _neighbor_starts.is_offered(field, wanted, tile, ground, her)

## The walk from `start` down `field` to the doorstep, as the corners of it: each step goes to a
## neighbor one tile nearer home, keeping the heading it already has where that is one of them, so
## a walk is long straight runs down a sidewalk rather than a staircase. Ends on the doorstep's own
## point, where she starts and finishes her day.
func _walk_home(field: PackedInt32Array, start: Vector2i) -> PackedVector2Array:
	var corners := PackedVector2Array([_map.tile_to_world(start)])
	var at := start
	var heading := Vector2i.ZERO
	var steps: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
	while _map.distance_at(field, at) > 0:
		var here := _map.distance_at(field, at)
		var next := heading
		if heading == Vector2i.ZERO or _map.distance_at(field, at + heading) != here - 1:
			next = Vector2i.ZERO
			for step in steps:
				if _map.distance_at(field, at + step) == here - 1:
					next = step
					break
		if next == Vector2i.ZERO:
			break
		if next != heading and heading != Vector2i.ZERO:
			corners.append(_map.tile_to_world(at))
		heading = next
		at += next
	corners.append(_map.doorstep_world_position())
	return corners

## Takes the neighbor she did not reach away with the raid, once nothing of them is on her screen
## (`_drawing_shows()`: everything they draw, against the camera's whole view, covered corners
## included) — they walked home into the vans, and a figure that vanished in front of her would say
## something else. Their feet alone are not enough: their picture stands above them, so feet just
## past the bottom edge leave most of the figure in view.
func _take_the_neighbor_away() -> void:
	if not _taken_neighbor or not is_instance_valid(_taken_neighbor):
		_taken_neighbor = null
		return
	if _drawing_shows(_taken_neighbor.row(), _taken_neighbor.global_position):
		return
	_events.retire(_taken_neighbor)
	_taken_neighbor = null
	_trace.note("contact", "the neighbor is taken with the raid")

## The calendar's one step that places its contact `kind`'s way — `DOOR` or `PARK_SWING` — so the
## two placements above read their pool through `NarrowTargetPool.tiles()`, the function
## the day's planning reads it through, rather than a copy of it. Null if the calendar has none.
## The calendar is the one the director offers steps from (`_steps`, `use_steps()`).
func _step_of_kind(kind: ResistanceSteps.TargetKind) -> ResistanceSteps.Step:
	for step in _steps:
		if step.target_kind == kind:
			return step
	return null

## Today's region plan, or null for the bare-map rigs several tests in `tests/test_resistance_*.gd`
## build with no streets.
func _region_plan() -> RegionPlan:
	return _streets.region_plan() if _streets else null

## The day's narrow resistance target as the day's planning protects it: the tiles of day 9's door,
## day 12's swing or the power station's front door (`NarrowTargetPool.tiles()`) that
## pass every refusal this director makes of a tile before it draws (`SpawnSiting.is_legal_ground()`),
## empty on every other day. `CalmAreas.of()` is handed it to set the swing's park aside. A route from
## home to the place holds because the place is on the day's route tree and no body the dawn plans
## closes a route (the route rules of `StreetInvalidation`, and `RouteGroundRule` for the scars and
## the spoilers, which keep every body off a route's ground off the streets) — so the tile
## `_pick_reachable()` then draws, asked for reachability like every other pool, is always found. Asked once the day's holds
## are all on the map and before any body is, which is why `is_obstructed()` is not part of it:
## the scheduler's own discs stand in for the bodies, the same discs `_reachable_from_home()` asks.
static func target_ground(map: CityMap, day: int,
		region_plan: RegionPlan) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var step := ResistanceSteps.narrow_target_on(day)
	if not step:
		return found
	var walled: Array[Rect2i] = region_plan.walled_alleys() if region_plan else []
	var allow_held := ResistanceSteps.stands_on_held_ground(step)
	for tile in NarrowTargetPool.tiles(step, map, region_plan):
		if SpawnSiting.is_legal_ground(map, tile, walled, allow_held):
			found.append(tile)
	return found

## A contact behind a closed street is a step the player cannot take today, and the
## resistance has steps that expire — so this would silently cost a run its good ending.
##
## **Never on the home block's own ground, either.** Playtest 11's finding — "events/hazards
## should not spawn on the home block" — was built as one exempt street and reopened once an
## alley through the block (now impossible, `CityGenerator._build_block`) turned out to be the
## other half of it; `is_held_at` refuses a segment bordering the block, `is_on_home_block`
## refuses anything inside it. See `docs/DECISIONS.md`, M100, "Nothing on the home block".
##
## **Never inside a walled-off crossing alley, either.** PLAYTEST-57: "a blocked off alley must
## not have a chalk mark." An alley never sits on a `StreetNetwork` segment, so `is_held_at`
## cannot see one however its mouths stand, and a region wall is not a `RoadClosure`, so
## `is_closed` cannot either — `CityMap.is_in_walled_alley` is the refusal built for exactly this
## ground. See `docs/DECISIONS.md`, M100, "A blocked-off alley has no chalk mark".
##
## **Never on ground that is not actually walkable, either.** A guard against `DOOR` and
## `PARK_SWING` candidates, which are not drawn from `CityMap.tiles_of_type()` the way every
## other candidate here is and so are not walkable by construction of the query — a redundant
## check for a mark or an ordinary perform step's own tile types, and the one that matters for
## the two new placement kinds.
##
## **Never inside a solid event body, either — but checked after the draw, not folded into the
## pool.** `CityMap.is_obstructed()` is the day's own record of where a café's tables, a
## construction band, a kerbed van or any other stationary body stands, filled by
## `EventManager.start_day()` from the dawn's plan before this director ever runs and by each unit
## as it draws (`EventStreaming.add()`) — an open, walkable tile can still have a body parked on it,
## which `is_walkable()` has no way to see.
## **Filtering it into the pool before the draw would move a placement that was never
## obstructed**: the draw below is one uniform pick over the whole pool, so removing even one
## unrelated candidate shifts which index every other candidate answers to. Checking the single
## tile the draw actually lands on instead — and only then drawing again — is what keeps a valid
## placement exactly where it was and touches only the one a real body actually stands on.
##
## **Never sealed off from home by the day's whole obstruction, either — checked the same
## after-the-draw way as `is_obstructed()`, for the same reason.** A tile can be open, unheld,
## unwalled ground and still have every route to it closed by the union of today's events and
## seals, which none of the five pool refusals or `is_obstructed()` can see — each asks about the
## tile itself, not the streets between it and the doorstep. See `_reachable_from_home()`. **And
## one she can be sent to** (`_she_can_be_sent_to()`, from where she stands, `her`, or
## `Vector2.INF` for a place fixed before she is put down), since a unit draws as she comes near
## it and one still undrawn could shut the way later: a tile beyond the ground drawn round her has
## a way from home confirmed, the units round it drawn, and whether a body stands on it is asked
## again once they have drawn, since one of them may have stood one there. **The tile drawn is
## the ground she is sent to** (`_ground`).
##
## **Two kinds of pool, and the check means something different in each.** A mark's alleys and a
## rider's sidewalks are hundreds of tiles across the whole city; the day's obstruction seals off
## some of them and never plausibly all, so for them the check is a filter. Day 9's door, day 12's
## swing and the station's front door are a handful of tiles in one place, which the day's own seals
## and bodies could ring entirely — so the day is planned to keep a route to one of them
## (`target_ground()`; `docs/CITY.md`, "Guarantees"), and for them the check finds the tile the
## planning kept rather than hoping one survived.
##
## **Avoids a tile a completed step already used, unless nothing else reachable is left (M177).**
## Landing a fresh mark back on the very alley an earlier step's mark stood at reads as the game
## reusing its own prop rather than "any alley she comes across" — but the avoidance never costs
## the placement guarantee itself: a candidate list whose only reachable tile happens to be a used
## one still returns it rather than `Vector2.INF`. `RunState.facts().completed_resistance_alley_tiles()`
## only ever holds the tiles a mark stood on (see `_on_contact_completed()`): `ALLEY` tiles, or the
## courtyard tile a one-tile passage puts its mark on. So this filter is a silent no-op against
## every other kind of placement.
##
## **`allow_held` skips only the `is_held_at` refusal, and only the two door placements pass it**
## (`ResistanceSteps.stands_on_held_ground()`), apart from day 8's burnt building door, which asks
## whether she can stand by the door through `_frontage_below()` instead of placing a contact
## from a pool. Held ground means *no hazard or catalogue row may be
## sited here*; a contact is neither, and for a step whose candidates are the held region-door
## segments themselves (`_place_at_a_door()`), or the station's front door on a street the spur
## made a region door, the filter would refuse the very ground the task points at.
## The other refusals stand even then: a door on closed, unwalkable, obstructed or home-block-lot
## walled-alley ground is still a door she cannot cross today.
##
## **Not exempted: a door on a street bordering the home block.** `is_on_home_block` only refuses
## a tile inside the home block's own lot (its own doc says so); the streets around the block are
## the other half of "nothing on the home block", and normally that half is exactly what
## `is_held_at` catches — which `allow_held` would otherwise skip for a door candidate too.
## `NarrowTargetPool.tiles()` drops those candidates from the door pool, before any
## candidate reaches this function, so `allow_held` never has to carry that exemption.
func _pick_reachable(candidates: Array[Vector2i], rng: RandomNumberGenerator,
		allow_held := false, her := Vector2.INF) -> Vector2:
	var ground := _spawn_siting.ask_of_ground()
	var legal := SpawnSiting.Rule.GROUND_EVEN_IF_HELD if allow_held \
			else SpawnSiting.Rule.LEGAL_GROUND
	var stands := func(tile: Vector2i) -> bool:
		return _spawn_siting.allows(legal, ground, _map.tile_to_world(tile))
	var free := func(tile: Vector2i) -> bool:
		return _spawn_siting.allows(SpawnSiting.Rule.OPEN_TO_IT, ground, _map.tile_to_world(tile))
	var open := func(tile: Vector2i) -> bool:
		return free.call(tile) and _reachable_from_home(tile) \
				and _she_can_be_sent_to(tile, her, free)
	var tile := _draw_reachable(candidates, rng, stands, open,
			_run.facts().completed_resistance_alley_tiles())
	if tile == NO_TILE:
		return Vector2.INF
	_ground = tile
	return _map.tile_to_world(tile)

## **The draw `_pick_reachable()` makes, as a pure function of what it is handed**: the
## candidates, the day's stream, whether a tile is legal ground to stand on (`stands`), whether
## a drawn tile is open to it today — no body standing there, not sealed off from home (`open`) —
## and the tiles completed steps used (`used`). The legal candidates not used are the pool, or all
## the legal ones when every one is used; **one uniform draw over the whole pool**, exactly as
## before `is_obstructed()` (or reachability) was ever checked, so a pool with nothing shut in it
## draws the same index it always has. Only a drawn tile `open` refuses is rejected and redrawn, up
## to `PICK_REACHABLE_REDRAW_LIMIT` times, the nearest open tile in the pool standing in if every
## redraw lands on another refused one (`_nearest_open_in_pool()`). `NO_TILE` when the pool is
## empty or nothing in it is open.
static func _draw_reachable(candidates: Array[Vector2i], rng: RandomNumberGenerator,
		stands: Callable, open: Callable, used: Array[Vector2i]) -> Vector2i:
	var reachable: Array[Vector2i] = []
	var unused: Array[Vector2i] = []
	for tile in candidates:
		if not stands.call(tile):
			continue
		reachable.append(tile)
		if tile not in used:
			unused.append(tile)
	var pool := unused if not unused.is_empty() else reachable
	if pool.is_empty():
		return NO_TILE
	var drawn := pool[rng.randi_range(0, pool.size() - 1)]
	if open.call(drawn):
		return drawn
	for _attempt in PICK_REACHABLE_REDRAW_LIMIT:
		drawn = pool[rng.randi_range(0, pool.size() - 1)]
		if open.call(drawn):
			return drawn
	return _nearest_open_in_pool(pool, drawn, open)

## The pool's own nearest tile to `from` that `open` answers for — the fallback once
## `PICK_REACHABLE_REDRAW_LIMIT` redraws all landed on refused tiles, which only ever happens on a
## pool where that is common: a narrow target whose planning kept a route to only a few of its
## tiles. `NO_TILE` if every tile in `pool` is refused, which `_pick_reachable()` then reads the
## same way it reads an empty pool: nowhere to go today.
static func _nearest_open_in_pool(pool: Array[Vector2i], from: Vector2i,
		open: Callable) -> Vector2i:
	var nearest := NO_TILE
	var nearest_distance := INF
	for tile in pool:
		if not open.call(tile):
			continue
		var distance: float = (tile - from).length_squared()
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = tile
	return nearest

## **Where she can get to from home today** (`DayReach`): the walk's own, worked out as the walk
## started and told what each unit draws (`WalkEvents.reach()`), so this director's answer to "can
## she get there" is the day's rather than a second reading of it. It asks whether *one specific
## tile* is reachable, and never drops anything: a candidate that fails is redrawn, the same "reject
## rather than repair" rule `_pick_reachable()` keeps for `is_obstructed()`.
##
## **The soft seals' bands are shut in it, which the city's own question does not ask**: the red
## arrow reads them as ground she cannot walk (`_ground_for_the_arrow()`), so a mark or contact
## reached only through one is a place the arrow cannot lead her to.
##
## **A walk the events started with none** — a rig placing on a bare map, or on a city whose events
## were never started — gets one of its own over this director's map and the walk's plans, built the
## first time it is asked and kept for the day.
func _reach() -> DayReach:
	if _walk.reach():
		return _walk.reach()
	if not _own_reach:
		_own_reach = DayReach.of(_map, _walk.plans())
	return _own_reach

## **Whether she can be sent to the place whose ground is `tile`: the one question every place
## this director fixes for her to walk to is asked, by where it stands** (`WayConfirmation`). A
## unit of the day's locations draws as she comes near it (`UnitDraw`), so a body a unit draws
## later could stand on a place fixed before it drew, or shut the way the place was found
## reachable by.
##
## - **A place inside the ground drawn round her** (`her`, where she stands) stands as it is,
##   with no search and nothing drawn: her own paths reach it without coming within
##   `WayConfirmation.CLEAR` of an undrawn unit. That ground is what the walk keeps drawn round
##   her, the stream radius (`EventManager`'s tick), and, where she reads a mark, the ground a
##   task looked for near her draws first (`_draw_the_ground_round_her()`).
## - **A place beyond it** has a way from home confirmed: the units along the way and round the
##   place are drawn first (`EventManager.draw_the_ground_round()`), what they draw shutting more
##   of the reach, until a way stands that no undrawn unit lies near, and `still_stands`, the
##   caller's own question of the tile (`func(tile: Vector2i) -> bool`, no body standing on it),
##   is asked once more after they have drawn, since one of them may have stood a body there that
##   shuts no way. With `her` `Vector2.INF` every place is beyond: a mark and the last night's
##   door are fixed at dawn, before she is put down.
##
## **Asked wherever a contact's place is written, so no search can leave it out**: where a step's
## contact is stood (`_begin_step()`, of `_ground`, the ground whichever search fixed the place
## named), where an unseen mark is moved (`_move_the_mark()`), where the red arrow moves day
## 11's contact to another mast (`_point_the_arrow_at()`), and where the contact rides onto a
## look-alike beside her (`_follow_her_between_look_alikes()`). A search that tries several
## places asks it of each (`_pick_reachable()`, `_nearest_to_the_mark()`,
## `_nearest_confirmed_mast()`, `_section_to_swap()`, `_the_door_behind()`), taking the next
## where one is refused, and its answer is kept for the day (`_cleared`), so the point that
## stands the contact asks nothing twice. **A refusal there is said once**: the step has nowhere
## to go today (`_begin_step()`), and a move is not made.
##
## `NO_TILE`, a place no search named ground for, is refused. `OUT_OF_REACH` passes unasked: day
## 8's burnt building with no frontage she can be sent to, which stands all the same
## (`_the_door_behind()`). Where nothing draws as she walks (no events: a rig placing on a bare
## map; or a walk with no unit draw: a scene recipe's, the escape's), every place stands as it is
## reached.
func _she_can_be_sent_to(tile: Vector2i, her: Vector2, still_stands: Callable) -> bool:
	if tile == NO_TILE:
		return false
	if tile == OUT_OF_REACH or _cleared.has(tile) or not _events or not _walk.unit_draw():
		return true
	var way := WayConfirmation.new(_map, _reach(), _events.draw_the_ground_round,
			_walk.unit_draw().units().drawn_round)
	if not way.a_way_stands(tile, her, still_stands):
		return false
	_cleared[tile] = true
	return true

## Whether no body stands on `tile` (`SpawnSiting.Rule.OPEN_TO_IT`): what a place is asked once
## more where no search asked a question of its own.
func _nothing_stands_on(tile: Vector2i) -> bool:
	return _spawn_siting.allows(SpawnSiting.Rule.OPEN_TO_IT, _spawn_siting.ask_of_ground(),
			_map.tile_to_world(tile))

## **The units round where she read the mark at `mark` drawn first**, out to `reach`, how far from
## her its task is looked for (the circle a task near it is placed on, or the widest ring day 13's
## roadblock is looked for in), and `Tuning.EVENT_DRAW_AHEAD` beyond
## (`EventManager.draw_the_ground_round()`): so what a place fixed while she is near is checked
## against has drawn, her paths to it are walked over ground no unit drawn later can shut, and
## the place lies inside the ground drawn round her (`_she_can_be_sent_to()`), wherever her walk's
## own draw has got to. What her walk already drew is not drawn again. Nothing with no mark or no
## events.
func _draw_the_ground_round_her(mark: Vector2, reach := NEAR_THE_MARK) -> void:
	if _events and mark != Vector2.INF:
		_events.draw_the_ground_round(_where_she_read_it(mark), reach + Tuning.EVENT_DRAW_AHEAD)

## Whether `tile` is reachable from home under the day's full obstruction (`_reach()`): closures
## alone can leave a mark's own alley reachable while the day's events and seals together seal every
## route to it. `docs/CITY.md`'s guarantees promise a route to a calm area and to one tile of the
## day's narrow resistance target (`target_ground()`), never to any one alley or sidewalk, so this is
## asked of every draw.
func _reachable_from_home(tile: Vector2i) -> bool:
	return _reach().reaches(tile)

## **The tiles the day's obstruction shuts** (`tile -> true`: the bodies' discs, today's closures,
## the seals and the soft seals' bands), as the walk stands (`_reach()`). A copy.
func _reach_obstruction() -> Dictionary:
	return _reach().shut()

## **One tick of the resistance's day**, run by `main` on every physics tick the walk stepped, the
## same tick its play time counts (`main._physics_process()`): the happenings, the note's lingering
## rider, the step's own clock and deadline, the mark's sight dwell, the red arrow's choice and its
## sweep. **Frame locked** (inbox #866 in minty-dolphin): it counts the ticks the walk stepped, never
## a drawn frame's length, so a lag spike slows the task's clocks with the game rather than running
## them on, and nothing here runs behind a pause, a screen or a load. `delta` is the tick's length.
func tick(delta: float) -> void:
	if _timing.is_on():
		var outer := _timing.enter(FrameTiming.RESISTANCE)
		_tick_the_day(delta)
		_timing.leave(outer)
	else:
		_tick_the_day(delta)

## The tick, timed under `FrameTiming.RESISTANCE`.
func _tick_the_day(delta: float) -> void:
	if not _nj.is_empty() and not bool(_nj["whole"]):
		_advance_the_neighbor_job_tick()
	_happenings.tick(delta, _player_position(), _player_velocity())
	if _taken_neighbor:
		_take_the_neighbor_away()
	if _lingering_rider:
		_tick_lingering_rider(delta)
	# Asked before the step's own checks: the task that gave the order is done by now.
	if _task_guard_order_held:
		_set_the_task_guard_on_her()
	if not _step or _expired or not _contact or _contact.is_finished():
		return
	_elapsed += delta
	if _rider and not _contact.rider_alive():
		_expire("lost its contact when the thing it rode on finished")
		return
	# Day 10's deadline: the neighbor reached the door before she reached them.
	if _rider and _rider.has_parked() and _step.target_kind == ResistanceSteps.TargetKind.NEIGHBOR:
		_taken_neighbor = _rider
		_expire("expired: the neighbor walked home into the vans")
		return
	# A pickup is the only step subject to the re-placement rule; a one-place perform step is
	# never subject to it (its rider or its point is fixed for the day), and an any-instance
	# perform step follows her between look-alikes instead.
	if _step.is_pickup:
		_track_sight_and_reposition(delta)
	elif _rider and not _step.is_one_place:
		_follow_her_between_look_alikes()
	if ResistanceSteps.answers_at_several_places(_step):
		# Chosen again twice a second, and at once when what it points at has gone — finished, or
		# freed as it streamed out — rather than leaving the arrow on nothing until the next tick.
		_arrow_clock += delta
		_task_guard_found_nothing_age += delta
		if _arrow_clock >= ARROW_RETARGET_SECONDS \
				or (_arrow_key != null and _arrow_position() == Vector2.INF):
			_arrow_clock = 0.0
			_retarget_the_arrow()
			_move_the_task_guard_to_her_target()
		_sweep_the_arrow_fields(ARROW_SWEEP_TILES_PER_TICK)
		# The frame the roadblock she approaches is first on screen decides its guard's side, and a
		# guard on her side of it then is moved at once.
		var side_decided := _step.is_a_guarded_band \
				and _note_her_approach(_live_instance(_arrow_key))
		if side_decided or not _same_key(_arrow_key, _task_guard_asked_for):
			_move_the_task_guard_to_her_target()
		if _step.target_kind == ResistanceSteps.TargetKind.MAST:
			_follow_her_between_masts()
	if _step.deadline_fraction <= 0.0 or _day_length <= 0.0:
		return
	if _elapsed / _day_length < _step.deadline_fraction:
		return
	_expire("expired at %.0f%% of the day" % (_step.deadline_fraction * 100.0))

## Counts down `_lingering_rider`'s stay and calls `EventInstance.leave_for_a_completed_task()`
## once `NOTE_HANDOVER_LINGER_SECONDS` is up — run every tick independently of `_step`/`_contact`,
## since the note task is already complete and cleared by the time this fires. Freed or otherwise
## finished early (the day ending under her) clears the wait rather than erroring on a dead
## instance; nothing else needs telling, since a day that has ended has nothing left to charge.
func _tick_lingering_rider(delta: float) -> void:
	if not is_instance_valid(_lingering_rider) or _lingering_rider.is_gone():
		_lingering_rider = null
		return
	_lingering_remaining -= delta
	if _lingering_remaining > 0.0:
		return
	_lingering_rider.leave_for_a_completed_task()
	_trace.note("contact", "he stops shouting and leaves")
	_lingering_rider = null

## *Asked for a hidden contact among look-alikes · overturned on 2026-09-13* (`docs/NARRATIVE.md`,
## "The any-instance contact is whichever look-alike the player hands the note to"): *"not the
## first yeller she reaches but the first yeller she interacts with. so the task is always solved
## by going to any yeller she notices."* An any-instance perform step's contact is not pinned to
## whichever instance `_begin_step()` happened to spawn — it rides onto whichever live instance
## sharing the step's own `task_event_id` she is nearest within reach of, seeded rider included,
## and follows her from one look-alike to the next: coming near one and walking on is not a
## choice, and the one she hands it to — the contact she actually touches — is the one that
## completes the step. A one-place step (`Step.is_one_place`) never runs this: its rider is the
## task.
##
## **Retargeting changes neither price.** The man shouting's trap comes to her at the handover
## from wherever it happens (`_sets_a_trap_on_her()`); the roadblock's guard follows her, off screen,
## to whichever roadblock she approaches — the one the red arrow points at — however often she
## changes target (`_move_the_task_guard_to_her_target()`), so the roadblock she walks up to is the
## guarded one whichever she picks, unless he is in her view from the moment she changes target to
## the moment she arrives — and whichever she touches, he starts after her from wherever he stands,
## the ring past its band included, the moment she has (`_set_the_task_guard_on_her()`); and `tick()`'s own deadline check reads
## `_elapsed` against `_day_length` — none of them reads `_rider`'s identity.
##
## Skipped while the nearest look-alike in reach is already the one it rides (`best == _rider`):
## a rider with a body is touched from any side of it (`ContactPoint.touches_the_body()`), and one
## without is touched where it stands, so the contact already answers for wherever she is round it.
func _follow_her_between_look_alikes() -> void:
	if not _player or not is_instance_valid(_player) or not _events:
		return
	var here := _player.global_position
	var best: EventInstance = null
	var best_distance := INF
	for instance in _events.instances():
		if instance.row_id() != _step.task_event_id or instance.is_gone():
			continue
		var distance := here.distance_to(instance.global_position)
		if distance > _touch_reach(instance) or distance >= best_distance:
			continue
		best_distance = distance
		best = instance
	if best == null or best == _rider:
		return
	# She stands within reach of it, so the ground she is sent to is the ground she is on.
	var where_she_stands := func(_tile: Vector2i) -> bool:
		return true
	if not _she_can_be_sent_to(_map.world_to_tile(here), here, where_she_stands):
		return
	_rider = best
	_contact.ride(_step, best, Vector2.ZERO)
	_trace.note("contact", "step %d retargeted onto the nearest look-alike in reach"
			% _step.index)

## The distance from `instance`'s own centre within which she can touch it: every point a touch of
## a body counts from (`ContactPoint.touches_the_body()`) lies inside it (`_body_touch_reach()`), and
## for a figure with no body it is `ContactPoint.REACH` past her own body. Asked of an arbitrary
## look-alike rather than only the seeded rider, so a solid body's own clearance is respected
## whichever candidate this is asked about.
static func _touch_reach(instance: EventInstance) -> float:
	return _body_touch_reach(instance) if ContactPoint.has_a_body(instance) \
			else Tuning.PLAYER_BODY_RADIUS + ContactPoint.REACH

## **Day 13's waiting guard follows her to the roadblock she approaches** *(inbox #650 in
## mossy-beaver: "move the task's waiting guard to the roadblock the player approaches"; inbox #651
## in lilac-marmot: "just move the guard always to any roadblock she approaches. We can move the guard
## around offscreen as much as we want. If we need to move multiple times so be it")*. The roadblock
## she approaches is the one the red arrow points at (`_arrow_key`), the closest on foot, which moves
## as she walks toward another. Asked on each of the arrow's choices, and at once when the arrow
## moves (`tick()`), as often as she changes target:
## - **he already guards it where he stands** — in its band, with a clear line to its body
##   (`_guards_the_roadblock()`), as a guard over one of a line of roadblocks often is for the next:
##   nothing moves, and he is its guard from now on;
## - otherwise he is re-placed at the spot `_roadblock_guard_spot()` finds for it, in its band with a
##   clear line to it on the far side of it from the way she comes (`_approach_to()`), or, where
##   every such spot is in her view, on the ring just past the band, drawn from the stream of his own
##   (`_task_guard_moves`). A guard on that ring is moved again into the band as soon as a spot in
##   it is out of her view. On the ring no touch of the roadblock is within his notice.
##   Where the far side has no spot, he stays where he is.
##
## **The side is decided once, the first frame the roadblock is drawn on screen** while it is the one
## she approaches (inbox #1185 in gentle-owl, `_note_her_approach()`): from then on the way she came is kept, and a
## guard standing on her side of it then is moved to the far side as soon as he and the spot are out
## of her view. Before it is on screen the side follows where she stands. Nothing is flooded or
## checked for a way past him, then or later.
##
## **He moves only while both where he stands and where he goes are out of her view** — his whole
## body off the camera's view (`SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`), and a spot off it and outside his own trigger range
## of her — so he is never seen to vanish or to appear. When he is in view he stays where he is, and
## the move is asked again on the arrow's next choice (`ARROW_RETARGET_SECONDS`) until he is out of
## it. *(Proposed, not asked for: the player's "offscreen" does not choose between this and moving
## him as soon as he alone is off screen.)* So **he waits at the roadblock she approaches unless she
## changes target while he is in her view and keeps him in it until she arrives**: then he is still
## at the one before, and only moving him in her view would put him at hers. **Wherever he is when
## she has done the task — in the band, on the ring past it, at another roadblock — he starts after
## her the moment she has** (`_set_the_task_guard_on_her()`), walking round the buildings between
## them rather than stalling behind one (`EventInstance._chase_way`); running shakes him off.
##
## **A guard who has noticed her is not moved**, nor one whose chase is over: he is after her, or
## gone, and a move would take him off her or bring him back.
func _move_the_task_guard_to_her_target() -> void:
	_task_guard_asked_for = _arrow_key
	if _task_guard_over == null or _arrow_key == null:
		return
	var target := _live_instance(_arrow_key)
	if not target or not _events:
		return
	var her := _player_position()
	var approach := _approach_to(target, her)
	var over := _same_key(_arrow_key, _task_guard_over)
	if over and _task_guard_in_band and _task_guard and is_instance_valid(_task_guard) \
			and _on_the_far_side(_task_guard.global_position, target.body_position(), approach):
		return
	if not _task_guard or not is_instance_valid(_task_guard) or _task_guard.is_gone() \
			or not _task_guard.is_waiting():
		return
	if _guards_the_roadblock(_task_guard.global_position, target) \
			and _on_the_far_side(_task_guard.global_position, target.body_position(), approach):
		if not over:
			_trace.note("roll", "the task's guard already stands over the roadblock she "
					+ "approaches, %.0fpx from it"
					% _task_guard.global_position.distance_to(target.body_position()))
		_task_guard_over = _arrow_key
		_task_guard_in_band = true
		return
	if not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, _guard_drawn,
			_task_guard.global_position):
		return
	# A search that found him nowhere better is not repeated until something it read has changed.
	var facing := _player.facing_direction().snapped(Vector2.ONE * 0.5) if _player else Vector2.ZERO
	var asked := [_arrow_key, _map.world_to_tile(her), facing,
			_map.world_to_tile(_task_guard.global_position), _map.obstruction_version(),
			_map.day_record_version(), _approaches.has(_approach_key(target))]
	if asked == _task_guard_found_nothing_for \
			and _task_guard_found_nothing_age < TASK_GUARD_RETRY_SECONDS:
		return
	var at := _guard_position(_task_guard_moves, target.body_position(), false, her, true,
			_body_touch_reach(target), approach, false)
	var in_band := at != Vector2.INF and _guards_the_roadblock(at, target)
	# Nowhere, or already on the far side's ring past this roadblock's band, where another spot on
	# it is no nearer. One on her side of it is moved to any spot on the far side.
	if at == Vector2.INF or (over and not in_band
			and _on_the_far_side(_task_guard.global_position, target.body_position(), approach)):
		_task_guard_found_nothing_for = asked
		_task_guard_found_nothing_age = 0.0
		return
	# Moved with everything he is in the middle of, never retired and made again.
	_events.move_extra(_task_guard, at)
	_task_guard_over = _arrow_key
	_task_guard_in_band = in_band
	_trace.note("roll", "the task's guard moves, unseen, to the roadblock she approaches, "
			+ "%.0fpx from it%s" % [at.distance_to(target.body_position()),
			"" if in_band else ", past its band"])

## **Keeps the way she approaches `roadblock` from, the first frame it is drawn on screen** while
## it is the one she approaches (inbox #1185 in gentle-owl): the line from its body to where she stands, kept for
## the rest of the day in `_approaches`, so the side its guard takes (`_approach_to()`) is decided
## then and does not change while she walks. On screen is the rider's box on her view
## (`TASK_BOX`, `SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`). Answers whether it was kept now: false
## for a roadblock already kept, one not on screen, or with nobody to approach it.
func _note_her_approach(roadblock: EventInstance) -> bool:
	if roadblock == null or _approaches.has(_approach_key(roadblock)):
		return false
	var her := _player_position()
	if her == Vector2.INF or _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW,
			_task_drawn, roadblock.global_position):
		return false
	_approaches[_approach_key(roadblock)] = her - roadblock.body_position()
	_trace.note("roll", "the roadblock at %s comes on screen: its guard's side is the far one from "
			% RunTrace.tile(_map.world_to_tile(roadblock.body_position()))
			+ "her, %.0fpx off" % her.distance_to(roadblock.body_position()))
	return true

## **The way she comes to `roadblock` from**, as its guard's side reads it
## (`_roadblock_guard_spot()`): the way kept the first frame it was on screen
## (`_note_her_approach()`), and before that the line from its body to `her`, where she stands now.
## Zero with nobody there.
func _approach_to(roadblock: EventInstance, her: Vector2) -> Vector2:
	var kept: Variant = _approaches.get(_approach_key(roadblock))
	if kept != null:
		return kept
	return Vector2.ZERO if her == Vector2.INF else her - roadblock.body_position()

## **Which roadblock `roadblock` is, for its decided side** (`_approaches`): the tile its body stands
## on. Its plan's place decides where every instance of it stands (`EventInstance.setup()`), so an
## instance streamed in again answers the same.
func _approach_key(roadblock: EventInstance) -> Vector2i:
	return _map.world_to_tile(roadblock.body_position())

## **Day 13's done task sets its guard on her, wherever he stands** *(inbox #651 follow-up, the
## player, of a guard still at another roadblock when she reaches hers: "as long as he starts
## pursuing when you hit the task it's fine")*. The moment she has touched the roadblock, a guard who
## has not yet noticed her notices her now (`EventInstance.notice_her_at()`) and, in her sight,
## starts after her from where he is: from the band with a clear line, as he would have; from the
## ring past the band, or round a corner, the same. **He starts after her and walks round buildings
## to her** (`EventInstance._chase_way`): where no clear line runs to her he follows the walk to her,
## refreshed as she moves, unless she leaves him behind: he gains on a walker only 38px a second (his
## 130 against `Tuning.WALK_SPEED`'s 92), so a long walk away can outlast his `Tuning.PURSUIT_TIME`
## chase; running still shakes him off, as it does any chase. In her sight he is the guard she can
## already see, already in the world, so nothing appears; wholly off the camera's view, at the
## roadblock before or anywhere else, he is never set on her where he stands, since a charger
## already in the world carries no badge (velvet-marten #699, #705; bouncy-owl #1774), and is sent
## at her as an off-screen charger instead (below). The chase keeps every pursuit rule — his notice
## before any lunge, his stand-off while it runs, a lunge only along a clear line. A guard already
## after her, or whose chase is over, is left as he is.
##
## **His warning is a second, seen or not** *(inbox #764 in minty-lemur, the player: "yes, we can do a 1s on screen
## and 1s off-screen warning if they were not visible")*. With all of his warning picture in her
## sight (`EventInstance.warning_rect()` asked of `_sight`, `VisibleView.sees_all()`: inside the
## camera's view and, in the joystick scheme, clear of the two bottom corners its controls cover;
## feathery-lynx #581) he stands where he is with his warning up for `Tuning.WARNING_ALONE_MAX` and
## then charges. Wholly off the camera's view (`GUARD_BOX`, `SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`)
## he is taken out of the world unseen and sent at her as a task's robber is (`_send_at_her()`,
## `EventCatalogue.task_guard_sent()`): the screen-edge badge alone for the same second, then he
## arrives charging from just out of sight.
##
## **Between the two the order is held** (`_task_guard_order_held`): some of him drawn on the
## camera's view but not all of his warning in her sight, under a covered corner or half past
## the view's edge. A warning there is a hand she cannot see (bouncy-owl #1774), and taking him
## away there is pop-in (olive-hedgehog #598), so he goes on waiting, his own notice by radius
## still his, and the order is asked again each tick (`tick()`) until he is wholly in her sight
## or wholly off the view. A guard whose own notice started while she could see all of his
## warning is held the same way.
func _set_the_task_guard_on_her() -> void:
	# A guard already warning her by sight is set on her too: left to his own warning, she could
	# walk out of it and he would never come.
	if not _task_guard or not is_instance_valid(_task_guard) or _task_guard.is_gone() \
			or not (_task_guard.is_waiting()
					or (_task_guard.is_telegraphing() and _task_guard.warns_by_radius())):
		_task_guard_order_held = false
		return
	var her := _player_position()
	# With no player (only a rig) the order's point is the contact's place: he is set heading there,
	# and hears no word on where she is until a manager tells one.
	if her == Vector2.INF and _contact:
		her = _contact.global_position
	if her == Vector2.INF:
		_task_guard_order_held = false
		return
	if _sight != null and _sight.sees_all(_task_guard.warning_rect()):
		_task_guard_order_held = false
		_task_guard.notice_her_at(her, Tuning.WARNING_ALONE_MAX, true)
		_trace.note("roll", "the roadblock is done: the task's guard, in her sight, warns her and "
				+ "comes after her from %.0fpx away" % _task_guard.global_position.distance_to(her))
		return
	if not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, _guard_drawn,
			_task_guard.global_position):
		if not _task_guard_order_held:
			_trace.note("roll", "the roadblock is done: the task's guard, on her view but not all "
					+ "in her sight %.0fpx away, waits until he is in it or off it"
					% _task_guard.global_position.distance_to(her))
		_task_guard_order_held = true
		return
	_task_guard_order_held = false
	var away := _task_guard.global_position.distance_to(her)
	_events.retire(_task_guard)
	_task_guard = null
	_trace.note("roll", "the roadblock is done: the task's guard, out of her view %.0fpx away, "
			% away + "is sent at her under a badge")
	_send_at_her(_rows.task_guard_sent(), false)

## The live, unfinished event instance `key` names by its instance id, or null.
static func _live_instance(key: Variant) -> EventInstance:
	if not key is int:
		return null
	var found := instance_from_id(key)
	if is_instance_valid(found) and found is EventInstance \
			and not (found as EventInstance).is_gone():
		return found as EventInstance
	return null

## "A mark that was never on screen was never placed" — playtest 19, verbatim, still the rule for
## what keeps a mark moving. **What changed (M177, playtest 116) is what counts as having actually
## seen it.** The old rule pinned a mark the first frame its position was inside the view — which
## also pinned it fifteen tiles from where she stood the moment its tile swept past the camera on
## the way to somewhere else, since "inside the view" says nothing about whether she was close
## enough to read it. Now it also has to be within `SEEN_DISTANCE` of her, continuously, for
## `SEEN_DWELL_SECONDS` — near enough, for long enough, that walking past it rather than to it is
## a choice. Seen is still sticky once reached: it never moves again that day, however far she
## walks from it afterwards.
##
## While unseen, walking away from it is corrected rather than left standing where she can
## no longer find it: if she is further than `NOTICE_RADIUS` from the mark and a reachable
## alley tile is within `NOTICE_RADIUS` of her, the mark jumps to the nearest eligible one — the
## alley's own mouth, which is "on the path where the player can see it". Staying within the
## mark's own radius does nothing, which is the hysteresis that stops it chasing her step by
## step.
func _track_sight_and_reposition(delta: float) -> void:
	if _seen:
		return
	var at := _contact.global_position
	var noticing: bool = _player != null and is_instance_valid(_player) \
			and _player.global_position.distance_to(at) <= SEEN_DISTANCE \
			and _sight != null and _sight.sees(at)
	if noticing:
		_seen_dwell += delta
		if _seen_dwell >= SEEN_DWELL_SECONDS:
			_seen = true
			if _step.is_pickup:
				# `VisitCounter`'s own "mark-seen" — a perform step's own contact runs through this
				# same tracking and never fires it, since the counter asks about the chalk mark, not
				# about whatever the task rides on. See docs/TELEMETRY.md, "The page counts visits".
				_tell_the_mark_was_seen()
			_trace.note("contact", "step %d seen at %s after %.1fs within %.0fpx" % [
				_step.index, RunTrace.tile(_map.world_to_tile(at)),
				SEEN_DWELL_SECONDS, SEEN_DISTANCE])
		return
	# Broke either condition this frame — on screen but too far, close but not on screen, or
	# simply not there yet — so the dwell starts over rather than merely pausing. A player who
	# walks up, glances off and away, then wanders back later has not been looking at it the
	# whole time in between.
	_seen_dwell = 0.0
	if not _player:
		return
	# A relocation retires the guard over the old spot (`_maybe_set_a_trap()`), and a robber never
	# vanishes where she can see it or out of a chase: while he is awake — she can wake him deep in
	# the alley and run on past `NOTICE_RADIUS` of the mark — or any part of him is on her
	# screen, the mark stays where it is and he stays with it.
	if _guard and is_instance_valid(_guard) \
			and (not _guard.is_waiting() or not _spawn_siting.allows(
					SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, _guard_drawn, _guard.global_position)):
		return
	var here := _player.global_position
	if here.distance_to(at) <= NOTICE_RADIUS:
		return
	var nearest := _nearest_alley_within(here)
	if nearest == Vector2.INF:
		return
	_move_the_mark(nearest)

## The nearest mark tile to `here` (`_marks()`, one step in from an alley mouth), a through-alley's
## or a courtyard passage's, that is not closed, is walkable, and is not held, on the home block, inside a walled-off crossing alley,
## standing on a solid event body, or sealed off from home by the day's whole obstruction (see
## `_pick_reachable`'s own doc — the relocation is the same placement question as the initial
## roll, asked again, and the same refusal has to hold or a mark could relocate into a sealed
## alley, a building or a pocket nothing can walk out of even though it is never placed there to
## start with), within `NOTICE_RADIUS` — or `Vector2.INF` if there is none. Linear over
## `CityMap.tiles_of_type()`, which is cached; there is one active mark at a time, so this runs
## once a tick at most.
##
## **`is_obstructed()` was missing here even after M188 added it to `_pick_reachable()`.** A `--day 9 --seed 4242 --route mark,task,calm,home --no-title` boot of
## the real game still stood day 9's mark inside a building: the dawn draw itself landed on legal
## ground at (108,67), but she starts at the doorstep, more than `NOTICE_RADIUS` from it, so
## `_track_sight_and_reposition()` relocated it on the very first frame — straight to (79,90), an
## obstructed tile this function had no refusal for. The dawn roll was never the bug on this seed;
## the relocation search silently undid it one frame later.
##
## **And `_reachable_from_home()` was still missing after that fix.** The same boot, rerun once
## `is_obstructed()` was added here, relocated the mark to (79,91) instead — open, unheld,
## unobstructed ground one tile over, and still sealed off from home by the day's own events and
## parked vehicles (M188, item 3). The relocation search draws from the same `ALLEY` pool the dawn
## roll does, so it needed the same seventh refusal.
##
## **Avoids a tile a completed step already used, the same rule and the same fallback
## `_pick_reachable()` applies to the dawn placement (M177):** the nearest eligible tile that is
## not in `RunState.facts().completed_resistance_alley_tiles()`, or the plain nearest eligible tile if
## avoiding them would leave nothing in reach at all — a relocation exists to keep the mark
## findable, and that guarantee outranks the avoidance.
##
## **Never a tile any part of the mark's own picture would show on, nor one whose guard would
## show** (brisk-wombat, "the mark and its robber never appear in front of her" — *"I just had one
## appear out of nowhere while I was walking through an alley and then a robber also appeared out
## of nowhere and instakilled me"*): the nearest reachable alley to `here` is, by construction,
## wherever she is standing or just beside it, which is on screen more often than not. The mark's
## picture is asked with its own size (`MARK_BOX`), and the spot in its alley where
## `_move_the_mark()` would stand the guard (`_guard_spot()`), with his (`GUARD_BOX`), so a
## relocation never lands where its guard could only be placed in view or not at all. **Nor one
## whose guard would stand within his notice of her** (`EventDef.notice_within()`, as the run's
## charger timing draws it): no guard is placed within it (brisk-wombat, `_guard_position()`), so
## a move there would leave the mark unguarded, and refusing the move keeps both. At the shipped
## 225px a move from about one standing place in forty that would otherwise move the mark finds no
## alley and leaves it where it is (`tests/probes/m213_far_end.gd`); at a notice under the view's
## own half-height the view refuses those alleys first. All are asked only of a tile nearer than the
## best found so far, which keeps this cheap enough for every frame.
func _nearest_alley_within(here: Vector2) -> Vector2:
	return _nearest_alley_among(_marks(), here)

## `_nearest_alley_within()` over the mark tiles it is handed, the way `_draw_reachable()` is handed
## its candidates: every refusal above is asked of each (`Vector2.INF` when none passes).
func _nearest_alley_among(candidates: Array[Vector2i], here: Vector2) -> Vector2:
	var ground := _spawn_siting.ask_of_ground()
	var used := _run.facts().completed_resistance_alley_tiles()
	var notice := _rows.mark_guard().notice_within()
	var nearest := Vector2.INF
	var nearest_distance := NOTICE_RADIUS
	var nearest_any := Vector2.INF
	var nearest_any_distance := NOTICE_RADIUS
	for tile in candidates:
		var world := _map.tile_to_world(tile)
		var distance := here.distance_to(world)
		var unused := tile not in used
		# Nothing to gain: no nearer than the nearest tile at all, and either used or no nearer
		# than the nearest unused one (`nearest_any_distance` is never above `nearest_distance`).
		if distance >= nearest_any_distance and (not unused or distance >= nearest_distance):
			continue
		if not _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, world) \
				or not _reachable_from_home(tile):
			continue
		var guard_at := _guard_spot(world)
		if not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, _mark_drawn, world) \
				or not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, _guard_drawn,
						guard_at) \
				or guard_at.distance_to(here) <= notice:
			continue
		if distance < nearest_any_distance:
			nearest_any_distance = distance
			nearest_any = world
		if not unused or distance >= nearest_distance:
			continue
		nearest_distance = distance
		nearest = world
	return nearest if nearest != Vector2.INF else nearest_any

## Moves an unseen mark to the alley she has just come near, and moves its guard with it —
## `_maybe_set_a_trap()` retires the one standing over the old spot itself rather than leaving a
## robber with nothing left to guard. **Where she can be sent to it** (`_she_can_be_sent_to()`):
## an alley within `NOTICE_RADIUS` of her lies inside the ground the walk keeps drawn round her,
## so in a played day it is; an alley that is refused keeps the mark where it stands, and the
## search is made again on the next tick over the ground as the refusal's draw left it.
func _move_the_mark(new_world: Vector2) -> void:
	var old_tile := _map.world_to_tile(_contact.global_position)
	var new_tile := _map.world_to_tile(new_world)
	if not _she_can_be_sent_to(new_tile, _player_position(), _nothing_stands_on):
		_trace.note("contact", "step %d stays at %s: no way stands to %s over ground that has drawn"
				% [_step.index, RunTrace.tile(old_tile), RunTrace.tile(new_tile)])
		return
	_contact.global_position = new_world
	_trace.note("contact", "step %d moved to %s: never seen at %s" % [
		_step.index, RunTrace.tile(new_tile), RunTrace.tile(old_tile)])
	_maybe_set_a_trap(_day, _rng, new_world, true, _player_position(), true)

## A warning delivered late is not a warning. The contact is gone for the rest of the run.
func _expire(message: String) -> void:
	_expired = true
	_trace.note("contact", "step %d %s; the contact is gone" % [_step.index, message])
	_run.fail_resistance_step(_step.index)
	_clear()

## Records the step, and — for a mark — activates today's task right away, in the same
## `start_day()`'s RNG and guard state rather than waiting for tomorrow's dawn.
func _on_contact_completed(step_index: int) -> void:
	if _timing.is_on():
		var outer := _timing.enter(FrameTiming.RESISTANCE)
		_complete_the_contact(step_index)
		_timing.leave(outer)
	else:
		_complete_the_contact(step_index)

## The touch of a contact, timed under `FrameTiming.RESISTANCE`.
func _complete_the_contact(step_index: int) -> void:
	_trace.note("contact", "step %d completed" % step_index)
	var step := ResistanceSteps.by_index(step_index, _steps)
	_run.complete_resistance_step(step_index, step == null or step.grants_progress)
	# Only a pickup's mark ever stands on a mark tile (an `ALLEY` tile, or a courtyard tile past a
	# one-tile passage) — every other kind of contact sits on a rider or a computed point — so this is the one completion worth recording for
	# `_pick_reachable()`/`_nearest_alley_within()` to avoid reusing later (M177).
	if step and step.is_pickup and _contact:
		_run.facts().record_completed_alley_tile(_map.world_to_tile(_contact.global_position))
	if step and step.is_pickup:
		# The task is announced at the mark and nowhere else: `RunState.complete_resistance_
		# step()` above already emitted `resistance_step_completed`, which is what `Hud` reads
		# to flash the mark's own words — see `Hud._on_resistance_step_completed()`. Activating
		# the perform half here, rather than waiting for a `start_day()` that will not come
		# until tomorrow, is what makes the task the same day as the mark.
		var task := ResistanceSteps.by_index(step_index + 1, _steps)
		_begin_step(task, false)
		_rig_her_route_for(task)
		return
	if step and step.applies_package_weight:
		_run.resistance().pick_up_package()
		_trace.note("contact", "the package is heavier now; the rest of today costs more")
	# A finished task is shown by the world, never by text: the man shouting she actually handed
	# it to — `_rider` after any retargeting in `_follow_her_between_look_alikes()` — stops
	# shouting and walks off screen, the same departure any finished event takes. Named by
	# `task_event_id` rather than "any rider with a completed step", so this call site does not
	# start silently giving the other perform steps a world-answer their own design has not chosen
	# yet.
	#
	# He does not leave the instant she hands it over: he stays and keeps shouting for
	# `NOTE_HANDOVER_LINGER_SECONDS` first, still charging her exactly as any live
	# `homeless_yeller` does, so walking away from him afterward costs (M205, "he keeps shouting
	# for a bit"). `_tick_lingering_rider()` actually calls `leave_for_a_completed_task()` once
	# the delay is up.
	if step and step.lingers_after_handover and _rider and is_instance_valid(_rider):
		_lingering_rider = _rider
		_lingering_remaining = NOTE_HANDOVER_LINGER_SECONDS
		_trace.note("contact", "he took it; keeps shouting for %.1fs before he leaves"
				% NOTE_HANDOVER_LINGER_SECONDS)
	# Warned, the neighbor runs — away from her, and away from home.
	if step and step.target_kind == ResistanceSteps.TargetKind.NEIGHBOR and _rider \
			and is_instance_valid(_rider):
		_rider.leave_for_a_completed_task()
		_trace.note("contact", "the neighbor is warned and runs")
	# The mast she reached goes quiet where she stands: its lamp goes out and its arcs stop, which
	# is the world answering, and it stays quiet for the rest of the run.
	if step and step.target_kind == ResistanceSteps.TargetKind.MAST:
		_silence_the_mast()
	# Day 12's once-only happening: the park she was sent to starts to close the instant she has
	# reached the swing, and stays taken — see `ResistanceHappenings.take_the_park()`. Its last gap
	# is checked under this director's own answer to what the day has blocked.
	if step and step.target_kind == ResistanceSteps.TargetKind.PARK_SWING:
		_happenings.take_the_park(_reach_obstruction())
	# Every task but the roadblock and the neighbor sends a pursuer after her from off screen; the
	# roadblock keeps its guard waiting at the contact instead (`_begin_step()`), and done, sets him
	# on her wherever he stands. Day 9's door sends none when she walked under its boom, whose own
	# guard is already after her (`_on_door_crossed()`).
	if step and not step.is_pickup and step.is_a_guarded_band:
		_set_the_task_guard_on_her()
	if step and _sets_a_trap_on_her(step) and not _walked_under_the_door:
		_set_the_trap_on_her(step)
	elif step and _sets_a_trap_on_her(step):
		_trace.note("roll", "task done under the boom: the door's own guard is after her, "
				+ "and nobody else is sent")
	if not (step and step.needs_goal):
		return

	_run.resistance().record_the_sabotage()
	# Nothing goes off here. The hand-over takes the man on the night shift minutes, so the city
	# goes dark once she has walked far enough from the station — every window, every light and
	# every mast at once, the masts because they run on the same power. That is `Blackout`'s, and
	# it watches the flag set above rather than this call.

## **After a mark, the task's own row is rigged onto her route** — the man shouting on day 6, a
## delivery van on day 7 and a loudspeaker mast on day 11. *(olive-koala, statement 2: "right now the first mark I almost never
## see a yeller. after touching the mark a marble bag with 1/3 chance of yeller should be put in so
## the yeller is guaranteed to encounter a yeller in the next three events" · inbox #561 in coral-bunny: "day 11 is
## going to be a x=3", then "let's make the other rigged bags smaller, too".)* The route's bag is
## rigged with a bag of `ResistanceSteps.TASK_CONTACT_WITHIN_THE_NEXT` (`VAN_WITHIN_THE_NEXT` for the van,
## `MAST_WITHIN_THE_NEXT` for the mast) marbles, the row and the rest drawn from the bag she was drawing from
## (`EventManager.rig_her_route()`), and the place it names is put ahead of her on the branch she is
## walking: just ahead of her and out of her view for the man shouting and the van
## (`ResistanceSteps.Step.lays_its_rigged_row_just_ahead()`; inbox #1520 in breezy-magpie: "the bag
## gets the biased bag in front (via the chained bags mechanism) and the next draw (whenever that
## happens) will guarantee the shouting man"; inbox #1549: "you would draw only for the path and only
## just ahead"), past the streaming band for the mast. It is **besides** the contact `_begin_step()` placed near the mark, never instead of it:
## the man shouting is a look-alike the any-instance contact follows her onto
## (`_follow_her_between_look_alikes()`), the mast is a second one on her way while the task's
## arrow points at the one near the mark first (inbox #561 in coral-bunny: "let it point to the closest one first"),
## and the van is a second van on her way while the task stays the one near the mark (inbox #650 in
## mossy-beaver: "I guess that leaves only the van?").
func _rig_her_route_for(task: ResistanceSteps.Step) -> void:
	if not task or not _events:
		return
	if task.rigs_within <= 0:
		return
	var size := task.rigs_within
	var ids: Array[String] = [_rigged_row_of(task)]
	var rigged := _events.rig_her_route(ids, size, task.lays_its_rigged_row_just_ahead())
	if rigged.is_empty():
		return
	# Which marbles the rest of the rigged bag took depends on how far into her bag the day had got,
	# which the walk decides.
	var names: Array[String] = []
	for marble: Variant in rigged:
		names.append(str(marble))
	_trace.note("roll", "the next %d on her route are drawn from a rigged bag: %s"
			% [rigged.size(), ", ".join(names)])

## The id of the row `task` rigs onto her route (`_rig_her_route_for()`): the loudspeaker mast for day
## 11's task, whatever its own row, and the task's row otherwise; empty for a task that rigs nothing.
func _rigged_row_of(task: ResistanceSteps.Step) -> String:
	if task.rigs_within <= 0:
		return ""
	return _rows.mast().id() if task.target_kind == ResistanceSteps.TargetKind.MAST \
			else task.task_event_id

func _clear() -> void:
	_cancel_the_neighbor_job()
	if _contact and is_instance_valid(_contact):
		_contact.queue_free()
	_contact = null
	_rider = null
	_mast_id = ""
	_forget_the_arrow()
	_lingering_rider = null
	_lingering_remaining = 0.0

# ------------------------------------------------------------------ queries ---

## Her velocity, or zero with no player in the tree. Read after `_player_position()`, which finds
## her.
func _player_velocity() -> Vector2:
	return _player.velocity if _player and is_instance_valid(_player) else Vector2.ZERO

## Where she is, or `Vector2.INF` with no player in the tree — a rig's bare director.
func _player_position() -> Vector2:
	return _player.global_position if _player and is_instance_valid(_player) else Vector2.INF

## The step on offer today, or null.
func current_step() -> ResistanceSteps.Step:
	return _step if _contact and not _expired and _nj.is_empty() else null

func contact_position() -> Vector2:
	return _contact.global_position if _contact and _nj.is_empty() else Vector2.INF

## **What the director has in the world for the step on offer**, read by whoever names it: a scene
## recipe's `mark`, `task` and `rider` (`SceneRecipeRuntime`), and a test that hands her touch to
## the contact. `contact()` is what she touches to complete the step on offer now (the mark, or the
## task a read mark unlocked; null with nothing on offer), `read_mark()` the mark she has read today,
## standing crossed through until the day ends (null before she reads one), and `rider()` what the
## task's contact rides on: the man shouting, the van, the neighbor, the roadblock or the burnt
## building (null for a mark, a task on a bare point, or none).
func contact() -> ContactPoint:
	return _contact

func read_mark() -> ContactPoint:
	return _read_mark

## **Where today's chalk mark stands while it is on offer**, or `Vector2.INF`: no step today,
## today's step is a task, or she has read the mark. The narrow reader `main` hands the thought
## bubble that hints at the mark (`ChalkMarkWatcher`), so nothing else of the director is reached.
func mark_on_offer() -> Vector2:
	var step := current_step()
	if step == null or not step.is_pickup or _contact.is_finished():
		return Vector2.INF
	return _contact.global_position

func rider() -> EventInstance:
	return _rider

## Where a protester should point, or `Vector2.INF` when there is nothing to point at: no step
## today, or today's step is a chalk-mark pickup. *(2026-09-11, the player: "the mark is
## findable now -- I don't think we need pointing for that. but the other tasks are not as easy
## and need pointing.")* A perform step's own contact already sits at the task, so this is
## the same read-only destination as the red arrow where several places answer, and otherwise
## `contact_position()` read back. The protest rank and arrow therefore never contradict each
## other about which roadblock answers day 13.
func _pointable_objective() -> Vector2:
	var step := current_step()
	if step == null or step.is_pickup:
		return Vector2.INF
	return red_arrow_target() if ResistanceSteps.answers_at_several_places(step) \
			else contact_position()

## Where the red arrow should point, or `Vector2.INF` when nothing warrants one: no step today,
## today's step is the mark rather than the task, or the task is done. **Every task has one**
## *(the player, playtest busy-quail: "yeah let's just always do arrows")*, the tasks several places
## answer included — any man shouting, any roadblock, any of day 11's live masts. The last
## night's front door has it from dawn, since the finale has no mark. *(PLAYTEST-117: "a red arrow
## (like the blue home arrow but red) to point to tasks where we need to go to a specific
## location".)* **And none once the task is done**: the arrow is there until she has reached the
## place, and the world answers after that (`docs/NARRATIVE.md`: "A finished task is shown by the
## world and never by text"), not a pointer back at where she has just been.
##
## **The tip ends on the item, where its contact stands** (`_shape_the_touch()`; *"No! Never
## besides the item!"*): the van and the neighbor themselves, the burnt building's door on its
## facade (`_ride_to_the_door()`; sandy-egret: "or better to the door"), the district door's
## chosen gatehouse, the mast's foot, the swing's base and the station's door on its facade —
## `contact_position()`, which every one of them is.
##
## **Where several places answer the task** (`ResistanceSteps.answers_at_several_places()`) the tip
## is the one `_retarget_the_arrow()` last chose, the closest on foot. **Asking is a read**: this
## never chooses, never sweeps and never moves the contact, since `main.gd` asks it every frame and
## a scene recipe's `arrowed` check and `_begin_step()`'s run-log line ask it too. So in the frame
## between the chosen man shouting or roadblock going (finished, or freed as it streams out) and
## `tick()` choosing again, it answers the contact's own position, which is always a place that
## answers the task, and never a freed one's. On day 11 the contact moves with the arrow
## (`_point_the_arrow_at()`), so the contact's position is the arrow's.
func red_arrow_target() -> Vector2:
	var step := current_step()
	if step == null or step.is_pickup or _contact.is_finished():
		return Vector2.INF
	if not ResistanceSteps.answers_at_several_places(step) \
			or step.target_kind == ResistanceSteps.TargetKind.MAST:
		return contact_position()
	var at := _arrow_position()
	return at if at != Vector2.INF else contact_position()

## How often the arrow of a task several places answer is chosen again: twice a second. **A choice
## is a lookup**: her tile read in two finished fields (`WalkField`), plus a scan of the live
## targets to see whether they are still the ones the fields were swept from. The sweeps behind the
## fields run apart from it, a slice a tick (`ARROW_SWEEP_TILES_PER_TICK`), and only when the
## targets or what blocks her have changed. `tests/probes/plush_moose_arrow_cost.gd` measures both.
const ARROW_RETARGET_SECONDS := 0.5
## How many tiles of walking closer another target has to be, at least, before the arrow leaves
## the one it points at — four tiles closer moves it, three do not — so it does not flicker between
## two that are about as near as each other. *(Proposed, not asked for: plush-moose's entry.)*
const ARROW_HOLD_TILES := 4
## How many tiles of a sweep (`WalkField.advance()`) one tick runs. A whole sweep of a city's
## open ground at once is a long tick, so it is spread: at this size a slice is a small part of a
## frame, and one field is done in about twenty ticks, two thirds of a second, while the arrow reads
## the field it replaces. `tests/probes/plush_moose_arrow_cost.gd` measures the choice, the tick a
## slice runs in and the whole sweep.
const ARROW_SWEEP_TILES_PER_TICK := 1000

## What the red arrow points at right now, for a task several places answer: the instance id of a
## man shouting or a roadblock (an id rather than the `EventInstance`, so a freed one is never
## touched — `instance_from_id()` answers null for it), or the mast id of a mast. Null before the
## task is placed.
var _arrow_key: Variant = null
var _arrow_clock := 0.0

## The finished fields the arrow reads (`WalkField`): `_arrow_nearest` swept from every target at
## once, which says which is closest from any tile and how far; `_arrow_own` swept from the one the
## arrow points at alone, which says how far that one is when another is closest — what the hold
## compares. Null until the first of each finishes.
var _arrow_nearest: WalkField
var _arrow_own: WalkField
## The sweeps under way that will replace them, or null when none is.
var _arrow_nearest_next: WalkField
var _arrow_own_next: WalkField
## `_ground_for_the_arrow()`'s layout, and the state of what blocks her it was laid out for.
var _arrow_ground := PackedInt32Array()
var _arrow_ground_versions := Vector2i(-1, -1)

## Clears every choice and field of the arrow: a new step, or the day's end.
func _forget_the_arrow() -> void:
	_arrow_key = null
	_arrow_clock = 0.0
	_arrow_nearest = null
	_arrow_own = null
	_arrow_nearest_next = null
	_arrow_own_next = null
	_arrow_ground = PackedInt32Array()

## Where `_arrow_key` stands now, or `Vector2.INF` when nothing is chosen or it is gone: an instance
## finished or freed, or a mast no longer the day's.
func _arrow_position() -> Vector2:
	if _arrow_key is int:
		var found := instance_from_id(_arrow_key)
		if is_instance_valid(found) and found is EventInstance \
				and not (found as EventInstance).is_gone():
			return (found as EventInstance).global_position
	elif _arrow_key is String and _events:
		return _events.mast_foot(_arrow_key)
	return Vector2.INF

## The key of the target the contact itself is on: the mast it was sent to, or the instance it
## rides. Null when it rides nothing.
func _contact_key() -> Variant:
	if _step and _step.target_kind == ResistanceSteps.TargetKind.MAST:
		return _mast_id if _mast_id != "" else null
	if _rider and is_instance_valid(_rider):
		return _rider.get_instance_id()
	return null

## Whether two keys name the same target. Keys of one day are all ids or all mast ids, but a
## comparison of an int with a String is an error rather than false, so the type is asked first.
static func _same_key(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b

## Every place that answers today's task, as `{key, at, reach, beat}` (`WalkField.start()`): `reach`
## is how far from `at` a touch counts, and `beat` the path a man shouting paces, so a tile beside
## any of his beat is beside him.
func _arrow_candidates(step: ResistanceSteps.Step) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not _events or not _map:
		return found
	if step.target_kind == ResistanceSteps.TargetKind.MAST:
		var ground := _spawn_siting.ask_of_ground()
		for plan in _events.plans():
			if _mast_answers(plan, ground):
				found.append({"key": plan.mast_id(), "at": plan.placed_at(), "reach": _mast_reach(),
						"beat": PackedVector2Array()})
		return found
	for instance in _events.instances():
		if instance.row_id() == step.task_event_id and not instance.is_gone():
			found.append({"key": instance.get_instance_id(), "at": instance.global_position,
					"reach": _touch_reach(instance),
					"beat": instance.beat()})
	return found

## Whether `plan` is a mast that answers day 11's task: **any live mast does** *(the player, asked
## whether only the mast near the mark and the one rigged onto her route should: "why limit
## artificially to two arbitrary masts")* — the mast near the mark, the one rigged onto her route
## and every other. Live means the same offer `_place_at_a_mast()` makes: a placed, unsilenced mast
## off the home block whose foot has legal, unobstructed ground beside it that is reachable from
## home, so the arrow never moves the task onto a mast she cannot touch.
func _mast_answers(plan: EventPlan, ground: SpawnSiting.Ask) -> bool:
	return not _ground_beside_a_mast(plan, ground).is_empty()

## How far from a mast's foot a touch counts (`_shape_the_touch()`).
func _mast_reach() -> float:
	return _rows.mast().solid_reach() + Tuning.PLAYER_BODY_RADIUS \
			+ ContactPoint.REACH

## The ground every sweep of the arrow starts from (`WalkField.advance()`): each tile
## `WalkField.UNREACHED`, or `WalkField.BLOCKED` where she cannot walk right now — today's
## closures (`CityMap.closed_tile_set()`, the fenced park's ground included), the soft seals
## shut to walkers (`soft_sealed_tiles`) and the tile under every stationary solid body standing
## (`obstructed_tiles`), which holds what was put down after dawn too: a body rigged onto her route,
## the task's own rider, a roadblock put on her route after the mark. What that record leaves out
## she walks through here as she does in the street: a mobile row, which moves out of her way, and a
## door's own bodies, which let a walker through.
##
## **Read live, and laid out once for each state of them**: rebuilt the first time a sweep asks after
## any of the three has changed (`CityMap.day_record_version`, `CityMap.obstruction_version`), and
## copied whole by every sweep started under the same state. A sweep already finished keeps what
## blocked her when it began; a change starts a new one (`_retarget_the_arrow()`).
func _ground_for_the_arrow() -> PackedInt32Array:
	var versions := Vector2i(_map.day_record_version(), _map.obstruction_version())
	if versions == _arrow_ground_versions and not _arrow_ground.is_empty():
		return _arrow_ground
	_arrow_ground_versions = versions
	var ground := WalkField.ground_for(_map)
	_arrow_ground = ground
	return _arrow_ground

## Chooses the target the red arrow points at, for a task several places answer, by **walking
## distance and never straight-line**: the closest on foot from where she stands, read at her tile
## from the finished fields (`WalkField`). It stays on the one it points at until another is at
## least `ARROW_HOLD_TILES` closer, whether she is heading for that one or has walked on past the
## task; it leaves at once a target that has gone or that she can no longer walk to. Before the
## first sweep has finished it stays on the contact's own target (`_contact_key()`).
##
## Also starts a sweep wherever the targets, or what blocks her (`CityMap.day_record_version`,
## `CityMap.obstruction_version`), are no longer what a field was swept for. Run by `tick()`
## every `ARROW_RETARGET_SECONDS`, at once when the target has gone, and when a sweep finishes. On
## day 11 the contact moves with the arrow, so the mast the arrow points at is the one a touch
## silences.
func _retarget_the_arrow() -> void:
	var step := current_step()
	if not ResistanceSteps.answers_at_several_places(step):
		return
	var found := _arrow_candidates(step)
	var versions := Vector2i(_map.day_record_version(), _map.obstruction_version())
	var newest := _arrow_nearest_next if _arrow_nearest_next else _arrow_nearest
	if found.is_empty():
		_arrow_nearest_next = null
	elif not _swept_for(newest, found, versions):
		_arrow_nearest_next = WalkField.start(_map, found, versions)
	var chosen: Variant = _choose_the_arrow(found)
	if chosen == null:
		if _arrow_position() == Vector2.INF:
			_arrow_key = null
		return
	if not _same_key(chosen, _arrow_key):
		for target in found:
			if _same_key(target["key"], chosen):
				_point_the_arrow_at(chosen, target["at"], step)
	# The field of the one it points at, alone, for the hold.
	var own_newest := _arrow_own_next if _arrow_own_next else _arrow_own
	for target in found:
		if _same_key(target["key"], _arrow_key):
			var alone: Array[Dictionary] = [target]
			if not _swept_for(own_newest, alone, versions):
				_arrow_own_next = WalkField.start(_map, alone, versions)

## The key `_retarget_the_arrow()` points the arrow at from `found`, or null to leave it: see there.
func _choose_the_arrow(found: Array[Dictionary]) -> Variant:
	if found.is_empty():
		return null
	var live := {}
	for target in found:
		live[target["key"]] = true
	var current: Variant = _arrow_key if _arrow_key != null and live.has(_arrow_key) else null
	var here := _player_position()
	var nearest: Variant = null
	var nearest_length := -1
	var tile := _map.world_to_tile(here) if here != Vector2.INF else Vector2i(-1, -1)
	if _arrow_nearest and here != Vector2.INF:
		nearest = _arrow_nearest.nearest_at(tile)
		if nearest != null and live.has(nearest):
			nearest_length = _arrow_nearest.length_at(tile)
		else:
			nearest = null
	if current == null:
		if nearest != null:
			return nearest
		var own: Variant = _contact_key()
		return own if own != null and live.has(own) else null
	if nearest == null or _same_key(nearest, current):
		return current
	if not _arrow_own:
		# The first choice of the task: there is nothing yet for the arrow to flicker away from.
		return nearest
	if not _same_key(_arrow_own.key_at(0), current):
		# How far the one it points at is has not been swept yet: it holds until it has.
		return current
	var current_length := _arrow_own.length_at(tile)
	if current_length < 0:
		return nearest
	return nearest if nearest_length <= current_length - ARROW_HOLD_TILES else current

## Whether `field` (finished or under way) was swept from exactly `found`, each standing where it
## stood then (`WalkField.anchor_of()`), under the blocking `versions` name.
func _swept_for(field: WalkField, found: Array[Dictionary], versions: Vector2i) -> bool:
	return field != null and field.swept_for(_map, found, versions)

## Runs `budget` tiles of the sweeps under way, the field of every target first, and chooses again
## the moment one finishes. A tick that lays out the ground (`_ground_for_the_arrow()`) or a field
## (`WalkField.advance()`'s first call) does that alone.
func _sweep_the_arrow_fields(budget: int) -> void:
	if not _arrow_nearest_next and not _arrow_own_next:
		return
	# Laying out what blocks her afresh is a tick's work of its own, like a field's own layout.
	var versions := Vector2i(_map.day_record_version(), _map.obstruction_version())
	if versions != _arrow_ground_versions or _arrow_ground.is_empty():
		_ground_for_the_arrow()
		return
	var finished := false
	if _arrow_nearest_next:
		budget -= _arrow_nearest_next.advance(_map, _ground_for_the_arrow(), budget)
		if _arrow_nearest_next.is_done():
			_arrow_nearest = _arrow_nearest_next
			_arrow_nearest_next = null
			finished = true
	if _arrow_own_next and budget > 0:
		_arrow_own_next.advance(_map, _ground_for_the_arrow(), budget)
		if _arrow_own_next.is_done():
			_arrow_own = _arrow_own_next
			_arrow_own_next = null
			finished = true
	if finished:
		_retarget_the_arrow()

## Points the arrow at `key`, and a mast's contact with it. **A man shouting or a roadblock the
## arrow points at is one in the world**, which the streaming keeps to the ground drawn round her,
## and the contact stays where it was stood: the arrow's choice among them is a choice, made again
## twice a second over the ground as it has drawn (`_retarget_the_arrow()`). **A mast moves the
## contact, so it is asked like any place she is sent to** (`_she_can_be_sent_to_the_mast()`):
## the arrow stays on the mast it points at where the closer one is refused, and the choice is
## made again on its next clock, over the ground as the refusal's draw left it.
func _point_the_arrow_at(key: Variant, at: Vector2, step: ResistanceSteps.Step) -> void:
	var moves_the_contact: bool = step.target_kind == ResistanceSteps.TargetKind.MAST \
			and key is String and _contact != null and not _contact.is_finished()
	if moves_the_contact and not _she_can_be_sent_to_the_mast(key):
		return
	if not _same_key(key, _arrow_key) and _arrow_key != null:
		_trace.note("contact", "step %d: the red arrow moves to a closer target on foot"
				% step.index)
	_arrow_key = key
	if moves_the_contact:
		_mast_id = key
		_contact.global_position = at

## Whether she can be sent to the live mast `mast_id` from where she stands
## (`_she_can_be_sent_to()`): asked of each tile beside its foot she touches it from in turn
## (`_ground_beside_a_mast()`), the first that passes answering. False for a mast that is not the
## day's or has no such tile.
func _she_can_be_sent_to_the_mast(mast_id: String) -> bool:
	var ground := _spawn_siting.ask_of_ground()
	var standing := func(tile: Vector2i) -> bool:
		return _spawn_siting.allows_every(SpawnSiting.CONTACT_GROUND, ground,
				_map.tile_to_world(tile))
	for plan in _events.plans():
		if plan.mast_id() != mast_id:
			continue
		for side in _ground_beside_a_mast(plan, ground):
			if _she_can_be_sent_to(side, _player_position(), standing):
				return true
	return false

## Day 11: a mast she is within touching reach of is the one a touch silences, however the arrow
## last chose — the arrow is chosen twice a second, and she covers ground in that time.
func _follow_her_between_masts() -> void:
	var here := _player_position()
	if here == Vector2.INF or not _events:
		return
	var reach := _mast_reach()
	if _contact.global_position.distance_to(here) <= reach:
		return
	var ground := _spawn_siting.ask_of_ground()
	for plan in _events.plans():
		if plan.mast_id() == _mast_id or plan.placed_at().distance_to(here) > reach:
			continue
		if _mast_answers(plan, ground):
			_point_the_arrow_at(plan.mast_id(), plan.placed_at(), _step)
			return
