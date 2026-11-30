# A windowed run and its capture

Part of **verify**. Read it before planning a capture (`tools/shot.sh`, a windowed `tools/run.sh`,
a movie) and when a capture fails: it says why a rig's window is bounded, how a covered window is
still photographed, what a movie needs on top, and which failure each closing line names. The rule
itself, headless unless the picture is the question, is in `SKILL.md`.

## A rig's window is bounded, not free

**Working beside a windowed run is not free** (woolly-finch 1): the window opens on the player's
screen and loses focus the moment they do something else. A rig's own window carries three
defences against a run that never ends (`tools/decisions.sh M195`): it never takes the OS focus in
the first place (`DisplayServer.WINDOW_FLAG_NO_FOCUS`), its main loop runs at full speed while
covered or unfocused rather than throttling to about once a second the way an ordinary window's
does on macOS (`--disable-vsync`, both scripts' own launch; running is not drawing, see "A hidden
window is not drawn" below), and it always closes — the game's own wall-clock timer (a rig's
`--after` plus 15 seconds; "A windowed measuring walk" below), backstopped
by `tools/shot.sh`'s (and a rig-flagged `tools/run.sh`'s) outside kill. None of that makes a
windowed run *free*, only bounded: it is still slower than a headless check by however long Godot
takes to boot a window and draw a frame, and a run left to its outside kill still costs the whole
of that wait before it says so.

**Several rigs may run at once**, windowed or headless, from different worktrees: each is its own
Godot process with its own window, and parallel agents capture side by side.

## A windowed measuring walk is run headless first

**A measuring walk (`--frame-record` or `--frame-trace` with `--walk`) is run headless first with the
same flags, and its run log is read for `blocked ... without moving` lines before any window opens.**
A walk script is blind: a step that presses into a curb, a wall or a body holds her still while the
script's clock runs on, and a window opened on it shows a stopped mother for the rest of the run.
A walk that wedges is fixed (another step, another seed, another spawn) before it is measured; the
position and time of a wedge are the same headless and windowed.

**`--quit-when-still [seconds]` is the guard that ends a wedged run.** `StillWatch` arms the first
time she moves more than 4px from where she started, which a walk does in its first second, and
ends the run, frame record written, once she has then stayed put for the given seconds. So a
measuring walk carries `--quit-when-still 2` beside its `--after`, and a walk that wedges ends at
its first wedge instead of running out the clock. It is not a substitute for reading the log: it
stops at a wedge, it does not say the walk is a good one. It also ends a script at any `p` stand of
that many seconds or more, and it does not fire while she is detained, held at a checkpoint, or a
main-road red light is on screen (`StillWatch._held()` restarts the count every such frame), so a
wedge in sight of a red light ends the run only after the light changes. `run.sh` refuses a `--walk` with no
carrier, so the flag always sits beside `--after` or `--screenshot`.

**`--after N` is the backstop: the walk's own length plus about a second.** Without a screenshot
nothing else ends a measuring run on its walk's account, so every second of `N` beyond the time the
walk keeps her moving is a window open with nothing happening in it. The walk's length is the sum of
its steps' durations (`p` steps count; README.md's "Dev flags" gives the syntax), and `N` is never a
number copied from another brief. A lowercase step walks at `Tuning.WALK_SPEED` and an uppercase one
runs at `Tuning.RUN_SPEED`, so a step's distance is not the same per second, and a wedge shortens the
time she moves. A bare `--walk east` has no length: it holds the direction for the whole run, so it
carries `--after` and `--quit-when-still` and nothing but them ends it. `--after` is
`AutoScreenshot`'s own clock, started once the rig is in the tree after boot. The game's wall-clock
timer (`RigLock`, `RunConfig.rig_quit_seconds()`) is `--after` plus 15 seconds
(`RIG_QUIT_MARGIN_SECONDS`), and it is the backstop to that, itself backstopped by the outside kill.

**A window is never raised to be seen or to be drawn.** Nothing a run needs takes the player's
focus: not `osascript`, not `open -a`, not anything else that activates the app. A rig's window
opens with `DisplayServer.WINDOW_FLAG_NO_FOCUS` on purpose, and raising it takes the focus from
whatever the player is doing. What a covered window costs a measurement depends on the recorder:

- A **frame trace** records no frames at all while the window is covered, since its post-draw
  callback never fires (docs/TELEMETRY.md, "A trace needs its window drawn"); it needs its window in
  view for the whole interval, so it is measured where the window is in view, which is the
  orchestrator's to arrange, and `summary.intervals` is read first.
- A **frame record** still fills the buckets of the work the covered window runs
  (`physics_rest_usec`, `process_rest_usec`, `scenery_usec`, `crowd_usec`, `influence_usec`,
  `events_usec`, `cues_usec`), but a frame that is never drawn (headless, or a covered window
  whose draw step is skipped) gets no draw callbacks, so its `render_usec` and `wait_usec` are 0
  and its `draw_usec` holds everything after the last `_process()`: the game's own `_draw()` calls
  and the idle until the next frame together. Neither is a draw cost, a row with `drawn` 0 is a
  frame that was not drawn, and `frame_usec` is shorter by the renderer's work, so the percentiles
  of a covered record and an uncovered one are not comparable. Read the other buckets for the
  simulation's cost and report that the draw cost needs a window in view, rather than lifting it.

## A measurement is read with the machine's load

**A frame time moves with what else the machine is doing**: the tick-frame mean of one measured
walk moved about 4 ms with the load alone, so a run is read together with the state of the machine
it ran on, and a run taken while the machine was busy is not compared with one taken quiet as like
for like. `tools/machine-quiet.py` reads the 1-minute load per core, the memory pressure level and
the busiest processes (Godot ones marked), prints a WARNING when either is high, and never blocks
a measurement (the player was not sure it should; inbox #1829 in misty-bison). `tools/run.sh` and
`tools/shot.sh` run it before and after every `--frame-record` or `--frame-trace` run and keep
both readings beside the record as `<record>.machine-before.json` and `.machine-after.json`;
`tools/measure-ground-frames.sh` keeps one beside each capture. A measurement that does not go
through them (a probe whose time is the result) runs `tools/machine-quiet.py --record <file>`
before and after by hand.

- **Read the warning and the recorded load when comparing runs.** Two runs whose loads differ
  (another agent's Godot run is the commonest cause, named in the reading) are not like for like;
  take the comparison again, quiet, or compare ratios of buckets the load moves together, and say
  so in the report.
- **`--wait [--timeout S]` waits a bounded time for a quiet machine** and then carries on with the
  warning; `QUIET_MACHINE_WAIT=S` asks `run.sh` and `shot.sh` for it, and `QUIET_MACHINE=off`
  takes no reading. A quiet machine is no proof of a fair run, only a reading to hold it against.

## A hidden window is not drawn

**A hidden window is not drawn, so a still or movie draws its own current frame.** On macOS the main loop skips its
draw step while no window of the process passes the system's occlusion test — covered by another
app's opaque window, or minimized, and by the same test on another Space or behind a locked screen
— and the game runs on in real time underneath: the walk goes on, the HUD's fps readout still shows
a healthy number, and not one frame is drawn. A rig's window takes no focus and `shot.sh` hands
focus straight back, so it opens *behind* whatever the operator has in front, and whether that
covers it depends on the window in front: an ordinary opaque window over it does, one the desktop
shows through may not. A capture that only waited for the render loop's next frame would wait for
ever there, and the run would end on `[Main] a rig's own wall-clock limit ... passed` however
often it was retried.
`DrawnFrame.wait()` (`src/drawn_frame.gd`) is what every still and burst under
`src/` waits on — `shot.sh`'s still, `--quit-when-still`, and the telemetry's stills and `snapshot_burst`
bursts, which `tests/test_auto_screenshot.gd` holds by failing on a bare wait for the render loop's
frame anywhere under `src/` — and when the window cannot be drawn it draws that frame on demand
with `RenderingServer.force_draw()`. Of the probes, `tests/probes/scenery_animation_runtime.gd`
waits on it too, and `scenery_shader_warmup_runtime.gd` keeps the render loop's own frame on
purpose, since the engine's warmup draw is what it measures, so it wants its window in view. A
forced still shows the same frame an uncovered window gives — the same scene and moment, not a
pixel-identical file, since two ordinary runs of one seed already differ — and its
`[AutoScreenshot] wrote` line ends "(window not visible, so this frame was drawn on demand)".

**A timed Godot movie carrying `--after` needs that answer on every covered frame, not only at the
final capture.** The simulation and a scene-recipe manifest keep advancing while an occluded movie
window repeats its last viewport texture, so a complete manifest cannot prove that recorded action
is visible. Its recording `AutoScreenshot` node calls `RenderingServer.force_draw(false)`
synchronously from `_process()` when `DisplayServer.window_can_draw()` is false. That draw must
finish before the movie writer captures the viewport texture; a deferred call can miss that
boundary and leave stale frames in the movie. Visible recordings and non-recording runs use the
ordinary render path. A trailer shot that promises visible action marks `motion: true`;
`tools/trailer.sh` rejects a selected cut with more than half a
second of identical consecutive PNGs before it encodes or deletes them. Check those raw-frame hashes
as well as the manifest when a movie is evidence of motion.

**So a capture needs a display server from the machine, and not a visible window.** Covered and
minimized windows are the two cases photographed through the forced frame; another Space and a
locked screen go through the same test and the same path and are not photographed that way.
A display that sleeps with the window visible keeps drawing. **`caffeinate -d -u` is not a remedy
for a covered window**: it keeps the display from idle-sleeping and marks the user active, which
neither uncovers a window nor stops a covered one from being skipped. What it does guard is the
one case with no photograph of its own — a display sleeping into a locked screen — so a long
capture run may still keep it on.

## When a capture fails

**The line a failed capture ends on says which failure it is.**

- `[AutoScreenshot] nothing to photograph: this run is headless` — no display server; see "A
  screenshot needs a display" below. No retry will change it.
- `[Main] a rig's own wall-clock limit ... passed` with no `[AutoScreenshot] wrote` line — the run
  never reached its capture in time, which a hidden window does not cause. Read the run back with
  `./tools/telemetry.sh` to see how far it got, and run it once more. A second identical failure is
  a bug in the rig or the capture path to report with that log, not bad luck to retry past.
- `shot.sh: killed Godot after ...` — the game's own limit did not fire either: the process
  stopped running, which is a hang to report, not a capture problem.

## A rig never pauses on focus and hears no stray key

**A rig never pauses on focus, unlike the game itself, and never hears a real key or pointer
press while it drives a run.** The game opens the pause screen on
`NOTIFICATION_APPLICATION_FOCUS_OUT`, the same notification a window loses the moment it opens
behind whatever the operator is doing — so left alone, every windowed run here would
capture a picture of the pause screen rather than the day it was sent to look at. `--screenshot`
carries `--no-focus-pause` on its own, so `shot.sh` needs nothing extra; a `run.sh` session with no
screenshot passes `--no-focus-pause` itself. A stray key typed into the operator's own foreground
window does not reach the rig either way — see README.md's "Dev flags" section,
"A rig's window and its wall-clock limit".

## A screenshot needs a display

**A screenshot cannot be taken at all without a display**, which is worth knowing before
planning a verification around one. `shot.sh` runs Godot *without* `--headless` on purpose, so a
process with no window server to open a window against falls back to the null display server, where
no frame is ever drawn and there is no viewport texture to save. `AutoScreenshot._capture()` says so
and quits non-zero rather than waiting — `_capture()`'s check of `DisplayServer.get_name()` is the guard,
and `"headless"` is the name Godot gives that null server.

**Whether a sub-agent can take one is a property of its environment, not of being a sub-agent** —
some background worktrees reach a display and photograph the game perfectly well. So do not assume
either way: **the guard is what answers it**, because a run with no display says so and exits
instead of sitting there. If an agent reports that capture "stalls" or hangs, that is the message it
should have got, and the branch is worth pulling and photographing from a session that does have a
display. A missing screenshot from an agent is a missing check, never evidence that the change is
wrong.
