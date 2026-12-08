extends Node
## Global signal hub.
##
## Systems talk through here instead of holding references to each other, so an event type
## never needs to know the baby exists and the HUD never needs to know the city exists.

# ------------------------------------------------------------------- meters ---

signal sleepiness_changed(value: float)
signal excitement_changed(value: float)
signal baby_state_changed(state: GameEnums.BabyState)

# ---------------------------------------------------------------- day / run ---

## A run's very first frame with the run settled — fresh (`resumed` false, always day 1) or
## picked back up from the save (`resumed` true, `day` whichever it was written on). `main._ready()`
## is the one emitter, for the ordinary boot and for a game reopened mid-escape alike. Read by
## `VisitCounter`, which is the only listener today — see docs/TELEMETRY.md, "The page counts
## visits".
signal run_begun(day: int, resumed: bool)
signal day_time_changed(remaining: float, total: float)
signal return_phase_started() ## Baby is asleep; walk home.
signal nerves_changed(nerves: int)
## One attempt at `day` is over: its `GameEnums.DayResult` (`WON` included), what ended it and when.
## `cause` is what filled the meter or struck her on a crying or hard-fail day, named by the game
## where the moment happened — `car` for the one hard fail that is not a catalogue row, otherwise
## the row's id hyphenated (`charging-dog`, `pelican` for a pelican rather than its row's
## `cyclist`), and for crying whichever of `crowd`, `traffic`, `self` or a row landed the most on
## her — and "" for a win or a timeout, whose result already says everything. `elapsed` is the
## day's clock at the instant it ended. The run log's `lost` line and the page's loss name both
## read `cause` from here, so the two name a lost day the same way.
##
## Emitted by `DayDirector.finish_day()` once the charges still running are closed and above the
## calendar move `RunCalendar.finish_day()` makes a moment later, so a lost day's retry
## and a won day's next dawn are both still "day N" here. Fires once per attempt, as a walk begins
## once per attempt (`RunFlow.day_started`): a retry begins and ends the day it repeats again — an
## escape section's included, under its own number.
signal day_ended(day: int, result: GameEnums.DayResult, cause: String, elapsed: float)
## The held restart — the pause screen's or the day summary's own button — with the day it
## abandoned. `run_ended` below is the run finishing on its own terms; this is the player leaving
## one early.
signal run_restarted(day: int)
signal run_ended(ending: GameEnums.Ending)
## A fresh run's mode, the moment the title that chose it is dismissed — `hard` is the Hard Mode
## checkbox's answer — with `day`, the day already begun behind the title. Never for a resumed run,
## whose mode was chosen when it began. `main._on_title_start()` is the one emitter. Listen-only,
## for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal run_mode_chosen(hard: bool, day: int)
## A normal run spent its last nerve on `lost_day` and went back to its checkpoint, `day` — 1
## for checkpoint zero, otherwise 4, 8 or 12 — with every nerve. Emitted by
## `RunCalendar.finish_day()` once the checkpoint is restored. Listen-only, for
## `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal went_back_to_a_checkpoint(day: int, lost_day: int)
## `GameSave.write()`'s own moment a save was actually written — never a refused write (a dev or
## headless run, or a run that has already ended), which changes nothing. Emitted by `GameSave`
## itself, which is what lets the save symbol answer a save that outlives the `main` that made it:
## a callable bound to `main` is dropped once a scene reload frees it, and a symbol never told would
## stay fully shown for good. Heard by `SaveIndicator`. `operation` is the write's own id from
## `GameSave._new_operation()`, larger for every change begun later, and carried again on its answer:
## only the newest change decides what the symbol shows, and an answer is tied to its change by it.
## What the write came to is not said here: `save_write_settled` says it, for every announced write.
signal save_written(operation: int)
## What a write `save_written` announced came to, with that write's `operation`: `kept` is whether
## the save was kept. Emitted once for every announced write, in the same call as the announcement
## where the file's closing is the answer (off the web, or a failure known at once), and later on the
## web, when IndexedDB answers whether it kept the save.
signal save_write_settled(operation: int, kept: bool)
## `GameSave.clear()`'s own moment a save file was actually deleted — never a refused deletion
## (a dev or headless run, or no file left to delete), which changes nothing. Emitted by
## `GameSave` itself, so the deletion a run's end makes (`GameSave` clears on `run_ended`, with no
## way to reach `main`'s indicator) shows the save symbol exactly as the held restart's does. Heard
## by `SaveIndicator`, which outlives the `main` that raised it when the held restart reloads the
## scene. `operation` is the deletion's own id, drawn from the same sequence a write's is — see
## `save_written`.
signal save_deleted(operation: int)
## What a deletion `save_deleted` announced came to, with that deletion's `operation`: `kept` is
## whether the file was dropped. Emitted once for every announced deletion, in the same call as the
## announcement where the file's removal is the answer (off the web, or a failure known at once),
## and later on the web, when IndexedDB answers whether it dropped the file.
signal save_deletion_settled(operation: int, kept: bool)

# ------------------------------------------------------------------- events ---
# `instance` is a live event, an `EventInstance`, typed as the `Node2D` it is: this autoload is model,
# and the model may not name the simulation's class. A listener that reads the event casts it.

signal event_telegraphed(instance: Node2D)
## A live event's telegraph is over and it is at full strength, on the tick it is: what the escape
## city's sky lights up for, for one that flashes as it goes off (`BlastLight`, connected by `main`).
signal event_activated(instance: Node2D)
signal hard_fail_triggered(reason: String)
## `EventSpawner.summon_what_has_been_sighted()`'s own first frame an `aftermath.calls_in()` row (only
## `burning_building` today) is actually on screen — fired once per plan whether or not the warning
## for the row it summons could be put up, since seeing the fire is what happened and an engine with
## no road off screen to wait on is a separate fact about the geometry. `id` is the seen row's own
## `id()`.
## Listen-only, for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal event_sighted(id: String)
## `EventManager.light_what_she_never_met()`'s own moment a row sited from her walk
## (`EventDef.is_sited_from_her_walk()`, only day 3's fire today) is lit off her path at dusk on
## a day she won without meeting it. `id` is the lit row's own `id()`. Listen-only, for
## `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal event_lit_unmet(id: String)
# **A charge, counted on its own whatever the day does** *(inbox #764 in minty-lemur, the player: "Ending a day and
# a charging counter are not the same thing"; "Charging is independent of an ended day")*. Each
# signal below carries the charger's name, `EventInstance._charger_name()`: its row's own `id()`,
# or `charging_dog_tutorial` for the day-3 lesson's dog. `VisitCounter` sends a counter of its own
# for every charger. Listen-only — see docs/TELEMETRY.md, "The page counts visits". Every charger's
# own sends go through its `ChargeRecord`, the one owner of "said once" and of a charge that began
# ending in exactly one of caught, cut short and ended.

## A charger's warning going up, the level below its charge, which `pursuit_began` is sent for: a
## waiting charger noticing her (`EventInstance.warns_by_radius()`), the masked man on the tick he
## comes (his badge was his warning), the raised hand of the man a vehicle lets out and of day 13's guard in her view — once per
## instance — and a checkpoint hut's or post's guard raising his hand from her crossing of its
## door's line (`CheckpointController.warn_at_the_doors()`, `door_guard`), each time he does.
signal pursuit_warned(id: String)
## `EventPursuit`'s own moment a pursuer comes for her: its charge, never its warning — a
## waiting charger when its warning has run with her still inside its radius, the man a vehicle lets out and day 13's guard in
## her view when their raised hand has been up its second, the masked man when he starts his run,
## and a pursuer whose telegraph is its approach (the day-3 dog) or that arrives charging from its
## first frame. Once per instance.
signal pursuit_began(id: String)
## A charge that caught her (`EventInstance.report_the_catch()`): a catch that ends the day, sent
## ahead of `hard_fail_triggered` and beside it, or a patrol car's man stopping her, which does not.
## Once per instance; the charge then sends no `pursuit_ended`.
signal pursuit_caught(id: String)
## A charge still running when the day, or the escape's section, ended some other way
## (`EventInstance.report_the_charge_cut_short()`): the meter at its cap, another thing's catch, her
## reaching home. Once per instance, and never beside `pursuit_caught` or `pursuit_ended`.
signal pursuit_cut_short(id: String)
## `EventInstance._be_done()`'s own moment a charge that had begun is over without catching her.
## `shaken_off` is `EventInstance.has_given_up()` — `EventPursuit`'s own record of whether she outran it
## (`Tuning.PURSUIT_SHAKEN_OFF`) rather than its `duration` simply running out. Never for a charge
## that caught her (`pursuit_caught`) or was cut short (`pursuit_cut_short`), so every charge ends in
## exactly one of the four.
signal pursuit_ended(id: String, shaken_off: bool)

# Encounters and bouts of running, for the page's counter — `EncounterWatch`, which `EventManager`
# asks once a physics frame, is the one emitter of all three. `day` is the day they happened on,
# carried rather than read from the run because an influence that waited is sent as late as the
# next day's start. `name` is `EventInstance.logged_name()`: the row's own `id()`, or `pelican`.
# Listen-only, for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".

## An encounter's instance properly on screen for the first time in that encounter — once per
## encounter.
signal encounter_seen(day: int, name: String)
## An encounter became meaningful — once per encounter at most. `seen` is whether it was seen in
## that encounter: a meaningful encounter is held until it is seen, and sent with `seen` false only
## once it is over without having been.
signal encounter_influenced(day: int, name: String, seen: bool)
## An encounter she had seen is over while the day goes on: its instance has been out of sight for
## `EncounterWatch.ENCOUNTER_GAP` or is gone, so she has left it behind — once per encounter. An
## encounter the day's end closes is not passed. Listen-only, for `VisitCounter` — see
## docs/TELEMETRY.md, "The page counts visits".
signal encounter_passed(day: int, name: String)
## She began running after at least `EncounterWatch.RUN_BOUT_GAP` of not running, or for the first time in
## the day.
signal run_bout_began(day: int)

# The pelican's own moments, the one rider in about four hundred drawn as a pelican
# (`EventInstance.is_drawn_as_a_pelican()`). *(Inbox #527 in azure-tapir, the player: "I explicitly asked for specific pelican
# telemetry. when the pelican spawns, when it's on screen, and when it's hitting the player. it
# must appear as its own entry and it needs to be more granular than standard event telemetry".)*
# Each carries the pelican's own `EventInstance`, typed `Node2D` for the reason the section above gives.
# Listen-only, for `VisitCounter` and the run log — see docs/TELEMETRY.md, "The page counts visits".

## `EventManager.spawn_warned()`'s own moment a pelican is created, its warning over.
signal pelican_spawned(instance: Node2D)
## `EventSpawner.report_the_pelicans_in_view()`'s own first frame a pelican is on screen — once
## per pelican.
signal pelican_sighted(instance: Node2D)
## The first share of the meter a pelican's field lands on her, heard through its source's
## first-landing callback (`EventSpawner._ride_as_a_pelican()`) — once per pelican. The cyclist's
## field reaches 90px and its lethal reach 33px, so a pelican that strikes her has almost always
## sent this first.
signal pelican_excited_her(instance: Node2D)
## `EventManager.check_hard_fails()`'s own moment a pelican's lethal reach covers her, emitted
## just before the `hard_fail_triggered` that ends the day, so it is sent ahead of the loss.
signal pelican_struck_her(instance: Node2D)

# ------------------------------------------------------------------- bodies ---
# Reported rather than logged where they happen: the crowd is a gameplay file and the telemetry
# stays out of the files that decide things.

## The player walked into somebody and shoved them aside.
signal crowd_bumped(at: Vector2)
## A car had to sound its horn at her standing in its lane.
signal car_near_miss(at: Vector2)

# --------------------------------------------------------------- resistance ---

signal resistance_progress_changed(value: int)
signal resistance_step_completed(step: int)
signal resistance_step_failed(step: int)
## A contact is on offer somewhere in the city today.
signal resistance_contact_available(step: int)
## `ResistanceDirector._track_sight_and_reposition()`'s own moment a chalk mark (never a perform
## step's own contact, which runs through the same tracking and never fires this) has actually been
## noticed — within `SEEN_DISTANCE` and on screen for `SEEN_DWELL_SECONDS`. `step` is the mark's own
## step index. Listen-only, for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal resistance_mark_seen(step: int)
## `CheckpointController.check_detentions()`'s own catch — `chatting_mother`, or a checkpoint's
## hut or post — named by the catching row's own `id()`; `VisitCounter` turns that into `chat` or
## `checkpoint`. Listen-only — see docs/TELEMETRY.md, "The page counts visits".
signal player_detained(id: String)
## `PosterWalls._tear()`'s own moment a sheet actually tears (never a tear that missed, which
## `state.tear()` already refuses). Listen-only, for `VisitCounter` — see docs/TELEMETRY.md, "The
## page counts visits".
signal poster_torn()
## `EventManager.send_a_pursuer()`'s own moment a torn poster's pursuit marble sends a pursuer on
## foot after her, as his warning goes up — never a marble drawn while one is still on his way or
## after her, and nothing during the escape. Listen-only, for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal poster_pursuit_sent()
## `EventGrab`'s own moment the man an unmarked van let out has a passer-by in his hands: the crowd has given
## the walker up and he holds them, once per take, never for a man who walked back with nobody. Listen-only,
## for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal passer_by_taken()
## The blackout came and the masts went quiet with the power.
signal city_went_quiet()
## `Blackout._go_dark()`'s own moment the city goes dark, whether or not there was a mast to
## silence — unlike `city_went_quiet` above, this fires on every go-dark. Listen-only, for
## `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal city_gone_dark()
## `DayController.tick()`'s own moment she steps from anywhere else onto the road or a crossing (a
## carriageway tile), once per step onto it: the run log's `cross` line is the same moment. Listen-only,
## for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal road_entered()
## `DayController.tick()`'s own moment she steps from anywhere else onto calm ground (a park, forest,
## square, courtyard or alley tile, `Tile.is_calm()`), once per arrival: the run log's `calm` line is
## the same moment. Listen-only, for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal calm_ground_entered()
## `DayController.tick()`'s own moment she steps from anywhere else into a place of the day's tutorial
## route that day 2 counts (`TutorialRoute.place_at()`: the box of the junction at the remembered park,
## the remembered park, the dead end past it, the route's own park), once per arrival. Never for a
## walk with no route. Listen-only, for `VisitCounter` — see docs/TELEMETRY.md, "The page counts visits".
signal tutorial_place_entered(place: TutorialRoute.Place)

# ------------------------------------------------------------------- escape ---
# The escape's own moments, emitted by `main` as its sections begin and end, beside the start and
# the `day_ended` each section has as a day: what the page counts of "how far people get" past day
# 14 under the escape's own names (`VisitCounter`, docs/TELEMETRY.md, "The page counts visits").

## The escape sequence has just begun — the fresh handover from a won day 14, never a resume of one
## already under way (`main._ready()` tells the two apart: `RunFlow.Opening.ESCAPE_HANDED_OVER`
## against `ESCAPE_RESUMED`).
signal escape_begun()
## The building section won — she is out of its service exit — and the city section is about to
## begin: once per won attempt at the *building* section, never repeated by a retry of the city
## section alone.
signal escape_city_entered()
## A section was lost — taken, the meter at 100, or the clock at zero — and is about to be offered
## again from its own start. `section` is a `DaySpec.Section` and `result` a `GameEnums.DayResult`,
## both as `int`. The page counts every one alike, as one sequence.
signal escape_lost(section: int, result: int)
## The tunnel or the bridge was reached, by `exit_kind` (a `CityExit.Kind` as `int`). The run's
## own `run_ended` fires beside this, a moment later.
signal escape_out(exit_kind: int)

# --------------------------------------------------------------- presentation ---

## The player's own answer to the controls question, pressed on the title screen: `joystick` is
## whether it was one of the two joystick buttons, rather than the tap one. `by_key` is true when a
## key began the run rather than a button, which the title answers with the tap scheme;
## `VisitCounter` reports it as `controls-keys` rather than as that fallback. A plain fact rather
## than `ControlsMode`'s own enum, so what hears it needs nothing of the UI's.
signal controls_chosen(joystick: bool, by_key: bool)
## The thought bubble over her stands with `hint` (`HintKind.id_of()`, as the ledger counts it and the
## run log names it) and, where the hint's arrow points a way, `direction` (one of the four screen
## directions, `Vector2i.ZERO` for none), said by `HintWatch` on the tick the bubble goes up, when it
## is replaced by another hint, when its arrow turns and when it returns after the exclamation mark
## has had her column; never on a tick that changes nothing. The HUD says the same thought in words.
## The hint is its id and not its `HintKind`, which lives above this autoload. `about` is the id of the
## case of the thing the thought is about (`SeenCase.id_of()`: "cross", "fine_far", ...), empty for a
## thought about no thing seen; `thing` is the instance id of the node the thing and its noise source
## both stand on, zero for a thought about no thing.
signal thought_put_up(hint: StringName, direction: Vector2i, about: StringName, thing: int)
## The thought bubble came down: its time ran out, its watcher ended it, a walk began or the
## exclamation mark took her column. Said once per coming down, never while none stands.
signal thought_taken_down()
## The thought bubble over her begins its last `seconds` and fades out, its time run out or made obsolete
## by her doing what it asks: said once per bubble, as the fade begins, so the HUD fades her words over
## the same seconds and the two leave together. `thought_taken_down` follows when they are gone.
signal thought_leaving(seconds: float)
## The standing thought became obsolete: her doing what it asks, or its thing being behind her, began its
## last second (`HintWatch`, where the run log writes "obsolete after N s"). Said once per obsolescence,
## never for a thought that is not standing. The HUD releases a thought's words for the glow's line at once
## (`HudLines`), since obsolete words ask nothing more of her.
signal thought_obsolete()
## A thing's rim is drawn or is no longer: its noise reaches her above `ExcitementHalo.CONTRIBUTION_FLOOR`
## where she stands, at any strength down to the floor of one. `thing` is the instance id of the source's
## body, the id `thought_put_up` carries for the thing a thought is about. Said by `ExcitementHalo` when a
## source is first told a strength above zero and when it is told zero, never twice for one change.
signal rim_drawn(thing: int, drawn: bool)
## The glow's line (the teaching line's sentence on what a rim means, `HudLines`) goes up: `cross` is whether it
## is the cross text, which adds why she crosses, and not the plain one. Said once as it goes up, for the run
## log's `cue` line (`TelemetryObserver`); nothing in the HUD hears it.
signal glow_line_said(cross: bool)
## The glow's line ends, its three seconds out or a thought that asks a move taking the line from it: `cross` as
## in `glow_line_said`, `seconds` how long it was shown (the seconds it stood under the run lesson and under a pause are not
## shown), and `given_back` whether it was shown too briefly to count and its show went back to the run's
## ledger. Said once for each `glow_line_said`: a line standing when the day ends is ended then.
signal glow_line_ended(cross: bool, seconds: float, given_back: bool)
