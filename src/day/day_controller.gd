class_name DayController
extends Node
## One day: the clock, the two phases, and the four ways a day can end.
##
## Owns no rules about *why* the baby is asleep or crying — it listens to EventBus and
## decides what that means for the day. See docs/DESIGN.md for the win/lose table.
##
## **Every day the run walks is one of these, the escape's two sections included** *(minty-lemur
## #785: "the escape is just like a normal day with some special settings")*. What a day is — its
## goal, its clock's precision — is the `DaySpec` it is handed (`use_the_spec()`), so the
## building's service exit and the city's two ways out are goals of this clock exactly as her front
## door is, and a lost section ends here through the same three losing paths a day does.

signal day_finished(result: GameEnums.DayResult)

## What this day is: its goal and its clock. Handed in by whoever starts the day, before `start()`
## (`use_the_spec()`); an ordinary day until then.
var _spec := DaySpec.new()
## Which way out a `DaySpec.Goal.CITY_EDGE` day was won by, as a `CityExit.Kind`, or `-1` until one
## is reached. Reset by every `start()`.
var _exit_reached := -1

var _phase := GameEnums.DayPhase.OVER
var _time_remaining := 0.0
var _time_total := 0.0
## Set when the day ends badly, for the summary screen to explain itself.
var _failure_reason := ""
## The raw `reason` a hard fail carried — `EventBus.hard_fail_triggered`'s own string, "car_strike"
## or a catalogue id — kept beside `_failure_reason`'s translated sentence so
## `DayDirector.finish_day()` can name what ended the day for `VisitCounter` without re-deriving it
## from the narrative text. "" off a hard fail, and reset every `start()` — never carried from a
## previous attempt.
var _hard_fail_reason := ""

var _map: CityMap
var _player: Node2D
## The day's tutorial route, handed once the dawn has decided it (`use_the_route()`), null for a walk
## with none: the places she is told of entering (`_tell_of_arrivals()`).
var _route: TutorialRoute = null
## The run she settles in, which is told where she found her calm
## (`RunState.calendar().remember_where_she_settled()`), handed in by `setup()`.
var _run: RunState
var _connected := false
## The whole second `day_time_changed` was last emitted for. `hud.gd`'s clock reads to the second
## (`"%d:%02d" % [int(remaining) / 60, int(remaining) % 60]`) and its urgency colour flips at the
## same integer boundary (`remaining < 60.0`, which changes exactly when `int(remaining)` drops
## from 60 to 59) — so re-emitting while this has not changed can only ever hand the HUD text and
## colour it would draw identically to what it drew last time. `-1` so the day's first tick,
## whatever `_time_remaining` starts at, always counts as a change.
var _last_emitted_second := -1
## Whether she stood on a carriageway tile / on calm ground at the last tick, so a step onto either is
## one `EventBus.road_entered` / `calm_ground_entered` and standing on it is none. Read afresh by
## every `start()`, so what she stands on at dawn is not an arrival.
var _was_on_road := false
var _was_on_calm := false
## The place of the route she stood in at the last tick, `TutorialRoute.Place.NONE` for none, so a step
## into a place is one `EventBus.tutorial_place_entered` and standing in it is none.
var _was_in_place := TutorialRoute.Place.NONE
## `--invincible`, handed in by whoever builds the day: nothing but a win ends it and its clock
## stands still (`set_invincible()`). See `tick()` and `_ignores_loss()`.
var _invincible := false
## The share of its light and of its clock a day starts with (`--daylight`).
var _starts_with := 1.0

## Hands the clock the run she settles in and has it hear the baby and the day's hard fails; once,
## by whoever builds it. What a walk is won at comes with each walk (`use_the_walk()`).
func setup(run: RunState) -> void:
	_run = run
	if _connected:
		return
	_connected = true
	EventBus.return_phase_started.connect(_on_baby_asleep)
	EventBus.baby_state_changed.connect(_on_baby_state_changed)
	EventBus.hard_fail_triggered.connect(_on_hard_fail)

## Hands the clock the walk about to start, before `start()`: her, and the map her front door and
## the calm she settles on are checked against — null on a walk not won at her door, where neither
## is asked. The day director hands them on from the world it stood (`DayWorld.home_map()`).
func use_the_walk(home_map: CityMap, player: Node2D) -> void:
	_map = home_map
	_player = player
	_route = null

## Hands the clock the tutorial route of the walk about to start (null for none), before `start()`,
## once the dawn has decided it: the places of it she is told of entering.
func use_the_route(route: TutorialRoute) -> void:
	_route = route

## Hands the clock the day about to be walked (`DaySpec`: its goal and its clock), before `start()`.
func use_the_spec(the_spec: DaySpec) -> void:
	_spec = the_spec

## The day being walked, as it was handed (`use_the_spec()`); an ordinary day until one is.
func spec() -> DaySpec:
	return _spec

## `--invincible`, handed in by whoever builds the day: nothing but a win ends it, and its clock
## stands still.
func set_invincible(on: bool) -> void:
	_invincible = on

## `--daylight`, handed in the same way: a day starts with this `share` of its light and of its clock left.
func set_daylight_at_the_start(share: float) -> void:
	_starts_with = share

## Whether nothing but a win ends the day and its clock stands still (`--invincible`).
func is_invincible() -> bool:
	return _invincible

func start(length: float) -> void:
	_time_total = length
	_time_remaining = length * _starts_with
	_phase = GameEnums.DayPhase.WALKING
	_failure_reason = ""
	_hard_fail_reason = ""
	_exit_reached = -1
	_last_emitted_second = int(_time_remaining)
	_was_on_road = _standing_on_road()
	_was_on_calm = _standing_on_calm()
	_was_in_place = _standing_in_place()
	EventBus.day_time_changed.emit(_time_remaining, _time_total)

## 1.0 at dawn, 0.0 at dusk. Drives the light.
func fraction_remaining() -> float:
	if _time_total <= 0.0:
		return 1.0
	return clampf(_time_remaining / _time_total, 0.0, 1.0)

## The seconds left on the day's clock.
func seconds_left() -> float:
	return _time_remaining

## The seconds the day's clock started with.
func seconds_total() -> float:
	return _time_total

## Where the day is: walking her down, carrying her home asleep, or over (`GameEnums.DayPhase`).
func phase() -> GameEnums.DayPhase:
	return _phase

## What the day's loss says (`Texts`), `""` while it is not lost.
func loss_reason() -> String:
	return _failure_reason

## The raw reason the hard fail that ended the day carried (`EventBus.hard_fail_triggered`'s own
## string, "car_strike" or a catalogue id), `""` off a hard fail.
func hard_fail_reason() -> String:
	return _hard_fail_reason

## Which way out of the city she took (`CityExit.Kind`, as an `int`), or -1 when she took none.
func exit_taken() -> int:
	return _exit_reached

func is_running() -> bool:
	return _phase != GameEnums.DayPhase.OVER

## **One tick of the day's clock**, run by `main` on every physics tick the walk stepped, the same
## tick its play time counts (`main._physics_process()`): the countdown, what the HUD is told of it,
## dusk, and whether she has reached the day's goal. **Frame locked** (inbox #866 in minty-dolphin):
## it counts the ticks the walk stepped, never a drawn frame's length, so a lag spike slows the
## clock with the game instead of running it on, and two machines walking the same day read the same
## time; nothing counts behind a pause, a screen or a load. `delta` is the tick's length.
func tick(delta: float) -> void:
	if not is_running():
		return

	# **`_invincible` stands the clock still, never only lets it run past dusk** (2026-09-11, the
	# player: "when invincible the timer should never go down ... this is just noisy flashing of
	# alarms and the day gets dark"). Skipping the countdown outright, rather than decrementing and
	# clamping at zero, keeps `fraction_remaining()` at wherever the day started, so the light
	# never runs down. Read directly rather than through `_ignores_loss()`, which answers a
	# different question (does a *result* end the day) that a clock which never reaches zero never
	# gets to ask.
	if not _invincible:
		_time_remaining -= delta
	var displayed := maxf(_time_remaining, 0.0)
	# A day's label reads to the whole second and nothing finer, so a tick that has not crossed a
	# second boundary since the last emit would only hand the HUD the same text and the same
	# urgency colour it already drew — thirty avoidable emits (and, downstream, thirty format calls
	# and a `modulate` write) for the one that actually changes anything. A clock that reads to the
	# hundredth (`DaySpec.clock_hundredths`, the escape's) emits on every tick the countdown moves,
	# and between ticks on every drawn frame (`_process()`), since its label changes on nearly every
	# one *(inbox #746 in woolly-penguin, the player:
	# "escape clocke we can try 100s but it's not going to be much better? framerate is too low? all
	# of this was on phone.")*; a frozen `_invincible` clock never reaches this line's emit twice.
	var second := int(displayed)
	if _spec.counts_in_hundredths() and not _invincible:
		_last_emitted_second = second
		EventBus.day_time_changed.emit(displayed, _time_total)
	elif second != _last_emitted_second:
		_last_emitted_second = second
		EventBus.day_time_changed.emit(displayed, _time_total)
	if _time_remaining <= 0.0:
		if _ignores_loss(GameEnums.DayResult.LOST_TIMEOUT):
			# Holds at zero rather than running arbitrarily negative, so the clock reads 0:00
			# instead of counting a day nothing is measuring any more. Unreachable in the
			# ordinary invincible run now that the countdown never moves, since it never reaches
			# zero to begin with; kept for a day started with no time left at all.
			_time_remaining = 0.0
		else:
			_failure_reason = Texts.DAY_LOST_DUSK
			_end(GameEnums.DayResult.LOST_TIMEOUT)
			return

	_tell_of_arrivals()
	if _reached_the_goal():
		_end(GameEnums.DayResult.WON)

## Says on `EventBus` when she steps onto the road or onto calm ground, or into a place of the day's
## tutorial route, for `VisitCounter`'s milestones of days 1 and 2. It reads her tile and changes
## nothing: no map (the building) means nothing to say.
func _tell_of_arrivals() -> void:
	var on_road := _standing_on_road()
	if on_road and not _was_on_road:
		EventBus.road_entered.emit()
	_was_on_road = on_road
	var on_calm := _standing_on_calm()
	if on_calm and not _was_on_calm:
		EventBus.calm_ground_entered.emit()
	_was_on_calm = on_calm
	var place := _standing_in_place()
	if place != TutorialRoute.Place.NONE and place != _was_in_place:
		EventBus.tutorial_place_entered.emit(place)
	_was_in_place = place

func _standing_on_road() -> bool:
	return _map != null and _player != null \
			and Tile.is_road(_map.tile_type_at_world(_player.global_position))

func _standing_in_place() -> TutorialRoute.Place:
	if _route == null or _map == null or _player == null:
		return TutorialRoute.Place.NONE
	return _route.place_at(_map.world_to_tile(_player.global_position))

func _standing_on_calm() -> bool:
	return _map != null and _player != null and _map.is_calm_zone(_player.global_position)

## **A drawn frame only shows the escape's hundredths**: between two ticks, a clock that reads to the
## hundredth (`DaySpec.clock_hundredths`) is told the tick's countdown advanced by how far the frame
## is into the next tick (`Engine.get_physics_interpolation_fraction()`), so its label moves on every
## drawn frame as smoothly as the world it is drawn over, never past where the next tick will put it.
## It changes nothing: the countdown, dusk and the goal are the tick's. A frozen `_invincible`
## clock, a day's whole-second clock and a day that is over are told nothing here.
func _process(_delta: float) -> void:
	if not _spec.counts_in_hundredths() or _invincible or not is_running():
		return
	var into_the_tick := Engine.get_physics_interpolation_fraction() \
			/ Engine.physics_ticks_per_second
	EventBus.day_time_changed.emit(maxf(_time_remaining - into_the_tick, 0.0), _time_total)

## Whether she is standing on the day's goal this tick — `_spec.goal_kind()`: her front door with
## the baby asleep, or one of the city's two ways out however the baby is. The building's service
## exit is never reached by position here; the building says when she is through it
## (`reach_the_exit()`).
func _reached_the_goal() -> bool:
	match _spec.goal_kind():
		DaySpec.Goal.HOME:
			return _phase == GameEnums.DayPhase.RETURNING and _is_home()
		DaySpec.Goal.CITY_EDGE:
			return _reached_an_exit()
	return false

## Whether she is at the threshold of the tunnel or the bridge — her centre on the last row of the
## spine, across the carriageway, at either end — and which, kept in `_exit_reached`. A threshold
## (`_spec.exit_points()`) is the middle of the carriageway on that row, so she is on it within half the
## row's depth of it along the spine (`DaySpec.exit_row_px()`) and half the road's width across it
## (`DaySpec.exit_road_px()`). Her body (`Tuning.PLAYER_BODY_RADIUS`, 14px) cannot take her centre past
## the map's edge, so the row is as far as her own control goes; the row before it, the border junction's
## crossing, is the street she is still on. The win is decided here; the game then walks her into the
## tunnel or across the bridge (`EscapeWalkIn`).
func _reached_an_exit() -> bool:
	if not _player:
		return false
	var half_width := _spec.exit_road_px() * 0.5
	var half_row := _spec.exit_row_px() * 0.5
	for kind: int in _spec.exit_points():
		var away: Vector2 = _player.global_position - _spec.exit_points()[kind]
		if absf(away.x) <= half_width and absf(away.y) <= half_row:
			_exit_reached = kind
			return true
	return false

## The building's service exit, reached: its fade has covered the screen
## (`InteriorScene.exit_requested`), and on a `DaySpec.Goal.SERVICE_EXIT` day that is the win.
func reach_the_exit() -> void:
	if _spec.goal_kind() == DaySpec.Goal.SERVICE_EXIT and is_running():
		_end(GameEnums.DayResult.WON)

func _is_home() -> bool:
	if not _map or not _player:
		return false
	return _map.tile_type_at_world(_player.global_position) == GameEnums.TileType.HOME

# ------------------------------------------------------------------- signals ---

func _on_baby_asleep() -> void:
	if _phase == GameEnums.DayPhase.WALKING:
		_remember_the_calm_she_found()
		_phase = GameEnums.DayPhase.RETURNING
		# Falling asleep on the doorstep should not need a lap of the block to register.
		if _spec.goal_kind() == DaySpec.Goal.HOME and _is_home():
			_end(GameEnums.DayResult.WON)

## The one thing the city learns about how the player actually played, recorded at the only moment
## that means anything: where she was standing when the baby went under. It is what stops the same
## park being the answer two days running.
##
## It lives here rather than in `Baby`, and that is the invariant rather than a preference —
## the baby's entire interface to the world is three questions and none of them is about
## blocks. `DayController` is the class that already turns "she is asleep" into what it means
## for the day, so it is where "and this is the park she used" belongs too.
##
## Only calm ground counts. Falling asleep on a pavement is a different day and does not spend
## a park.
func _remember_the_calm_she_found() -> void:
	if not _map or not _player:
		return
	var here := _player.global_position
	if not Tile.is_calm(_map.tile_type_at_world(here)):
		return
	_run.calendar().remember_where_she_settled(_map.lot_holding(here))

func _on_baby_state_changed(state: GameEnums.BabyState) -> void:
	if not is_running():
		return
	match state:
		GameEnums.BabyState.CRYING:
			if _ignores_loss(GameEnums.DayResult.LOST_CRYING):
				return
			# The general sentence; `DayDirector.finish_day()` words a crying day by its cause, through the
			# same `Texts.crying_reason()`.
			_failure_reason = Texts.crying_reason("")
			_end(GameEnums.DayResult.LOST_CRYING)
		GameEnums.BabyState.AWAKE:
			# Woken on the way home: back to walking her down again.
			if _phase == GameEnums.DayPhase.RETURNING:
				_phase = GameEnums.DayPhase.WALKING

func _on_hard_fail(reason: String) -> void:
	if not is_running():
		return
	if _ignores_loss(GameEnums.DayResult.LOST_HARD_FAIL):
		return
	_failure_reason = Texts.HARD_FAIL_TEXT.get(reason, Texts.DAY_LOST_DEFAULT)
	_hard_fail_reason = reason
	_end(GameEnums.DayResult.LOST_HARD_FAIL)

## The one place all three losing paths ask before ending the day, so `_invincible` cannot drift
## between them. Never suppresses `WON`: a won day still ends normally, so she can still walk home
## asleep and the summary still shows.
func _ignores_loss(result: GameEnums.DayResult) -> bool:
	return result != GameEnums.DayResult.WON and _invincible

func _end(result: GameEnums.DayResult) -> void:
	if not is_running():
		return
	_phase = GameEnums.DayPhase.OVER
	day_finished.emit(result)
