# olive-lark — olive-lark — The frame-profile launcher's day lasts the profile, and a day that ends is named · 2026-12-04

The entry (filed 2026-11-22 from pull request #1636's baseline reading after row 4b) said the unmodified
`tests/probes/entity_frame_profile.gd` launcher is rejected by its analyzer on every run, because the day
ends under it: the placed leaf blower and homeless yeller on her line north make her cry and lose the day
at about 7.5 s, `lost_crying`, long before the 20 s window.

## What was built

- **The launcher's game flags carry `--invincible`.** The day lasts the whole window on any placement. The
  flag stands the day's clock and the nerve meter still, so a frame of this profile leaves out their
  per-tick work and the numbers compare only with another run of this launcher; the launcher's header says
  so. This is the entry's own answer (the evidence README says it is the `--invincible` copy's numbers
  that are comparable).
- **A day that ends anyway is named.** The observer connects to the day's `day_finished` signal and writes
  the result (`lost_crying`, `lost_timeout`, `lost_hard_fail`, `won`) as `day_end` in the scene file. The
  analyzer rejects such a run with one line, `day ended before the window closed: lost_crying`, and no
  longer adds the three lines that a short walk leaves behind (north movement, north input, physics
  callback counts). A scene file with no `day_end` (an older run) keeps `paused or ended day`.
- **`tools/test_entity_frame_profile_analyze.py`** (in `tools/pycheck.sh`) holds three analyzer cases (a
  day that lasts is accepted; a crying day is rejected by its cause alone; an old scene file keeps the
  generic line) and one that the launcher's flags hold `--invincible`. Run against the old analyzer the
  cause case fails.
- **`project.godot` raises the remote debugger's limits** (`network/limits/debugger/max_queued_messages`
  to 32768, `max_warnings_per_second` to 2000). Found on the way: on today's tree even the launcher with
  `--invincible` was rejected. The tree's scripts compile about 400 warnings through the debugger at boot
  (the baseline's accepted runs counted 379), which hits the default 400 a second (the analyzer's "native
  debugger errors" line is the engine's `TOO_MANY_WARNINGS` notice), and the profiled run's function
  signatures (4623 now, 3844 then) overflow the default 2048 queued messages: about 170 never arrive and the
  analyzer stopped with a `KeyError` on the first frame naming one. Debug builds only; a release build has
  no debugger.

## Measured

On this tree (seed 4242, day 1, arterial spawn, walking north, 20 s window, engine 4.7.2): the launcher
with `--invincible` and the two limits is accepted by the analyzer profiled and with the profiler disabled.
With only the queue limit raised the profiled run is rejected for `native debugger errors`; with neither,
the profiled run crashes the analyzer and the disabled run is rejected the same way. The launcher without
`--invincible` (disabled mode) is rejected with `day ended before the window closed: lost_crying` alone.

## Open to the player's overturn

- `--invincible` in the launcher, rather than a launcher that stops cleanly when the day ends: the entry's
  "what the fix must hold" asks the day to keep running, and the evidence README says the flag's copy is the
  comparable one.
- The two debugger limits in `project.godot`, rather than an analyzer that tolerates dropped messages: a
  profile with missing signatures cannot be read, so tolerating them would accept a run that is wrong.
  The numbers are the plainest that clear today's tree with room (the warnings are 400 now).
- The analyzer names the cause with one line and drops the three consequence lines; it keeps
  `truncated window` and the rest, which a day that ended does not explain.
