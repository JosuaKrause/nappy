# curly-trout, the glow line runs under the pause: the Opus plan

Planner: Opus. Design only. The entry: `docs/todo/2026-12-07-curly-trout/README.md`. The player's words: the player must *learn* that a halo marks a source of noise and that noise is the reason to cross (inbox #2041 in dappled-hawk); the player is not showered with information (inbox #2040 in dappled-hawk).

## 1. The pick: reading (2), a paused second is not a second shown

**Pick (2)**: while the tree is paused, every HUD line's clock stands still. A line the pause covers is there, with the seconds it had left, when play comes back. Built on the pick and open to the player's overturn. It does not go to the board, because it narrows nothing the player asked for:

- **#2041 asks that the player *learn* what a halo means.** Under (1) the run's only glow line can be counted as shown with no second of it seen: a pause opened during the up-to-2 s its thought waits (`WORDS_FIRST_SECONDS`) lets the line go up *behind* the pause screen (`HudLines.step()` keeps calling `_look_for_the_glow()` and counting `_stood` while paused), and it runs its 3 s there. Each text is said once a run (`GLOW_SHOWS_A_RUN` = 1), so that run is never told. (2) closes that hole.
- **#2040 (no shower of information)** is not touched: (2) adds no line and no show. A covered line comes back for only the seconds it had left.
- Under the pause the line is not readable anyway: the pause screen (layer 90) lays a dim at 0.78 alpha over the HUD, and the day summary (layer 10) one at 0.86.

## 2. What was measured, and what could not be

- **No played run log holds a glow line yet.** The newest logs in `~/Library/Application Support/Godot/app_userdata/Nappy/telemetry` are from 2026-12-04, and the `cue` lines arrived on 2026-12-08 (#2065). **The run log has no pause line**, so how often a player pauses cannot be read from any log.
- **But the log can show the fault after the fact, with no new line**: a log stamp is the day clock (`Telemetry.set_clock()`), which stops under the pause. A glow line that ran under a pause therefore writes `glow line gone: … after 3.0s` stamped less than 3.0 s after its `up` line. When nothing pauses, the two always agree. That gap is the before/after check on played runs (section 5).
- **How long a pause can cost the line (from the saved sweep** `docs/evidence/fluffy-wombat-glow-moment-plans-2026-12-07/build/probe/after-day1.txt` and `after-day2.txt`, the dotted-hare probe on the merged code): 887 day-1 glow lines go up at 1.7 to 27.6 s into the walk to the park (median 6.9 s), and 86 day-2 lines at 2.3 to 25.3 s (median 11.4 s). For each line, a pause opened at any point in a window of up to 5 s (the up-to-2 s wait plus the 3 s it stands) spends it today. Any pause in that window counts the line as shown, since `_glow_stood` counts paused seconds and passes `GLOW_COUNTED_AFTER_SECONDS` (1 s) whatever was seen. A pause opened in the first 2 s and held 5 s spends it with nothing seen at all. The focus-loss pause (`main._pause_on_focus_lost()`: a tab switch or a phone notification) opens the same pause without the player choosing it.
- **The day summary almost never covers one**: the day ends at home after the park and the return leg, and `DaySpec.keeps_the_home_streets_clear()` keeps every event off her own street and the home block. No line in the saved sweep was still standing when its walk reached the park (the lines that stood under 3 s, 2.1 to 2.3 s, are dog-walker lines at 6 to 7 s that a thought asking a move cut short). The return leg is not in the probe; the played batch in section 5 measures it.

## 3. Which clocks share the fault

| Clock | Where | Runs under the pause today? |
|---|---|---|
| The glow line's 3 s, and its shown seconds (`_glow_left`, `_glow_stood`) | `HudLines.step()` | yes: **the fault** |
| Her words' wait before the glow line may take the line from them (`_stood`) | `HudLines.step()` | yes: lets the line be *born* under the pause |
| Her words' fade (`_fade_left`) | `HudLines.step()` | yes, while the cloud's own fade (`HintWatch`) stands still, so the two part |
| Every teaching line: the day-1 walking lesson, the pause lesson, the run lesson (the chaser's telegraph + 5 s), the escape's section titles (`say_once`, 7 s) | `HudLines.step()` (`_teach_left`) | yes: a pause during a chaser's telegraph spends the run lesson while the chaser stands frozen |
| The status line's announcement, "The loudspeakers cut out mid-sentence." (`_announcement_for`, 7 s) | `HUD._process()` | yes |
| The pause lesson's 3 s stand (`_stood_for`) | `HUD._teach_the_pause()` | no: it already resets while paused |
| Her thought bubbles: show, obsolete second, fade, rest (`HintWatch._physics_process`) | `src/player/hints/` | **no**: `HintWatch` stands under the world's `WorldSimulation`, which `main` pauses with the game (`_pauses_with_the_game(city)`, `(_interior)`) |
| The save indicator (`SaveIndicator`) | `src/ui/save_indicator.gd` | yes, **deliberately**: the save it reports is made while the summary stands; left alone |

**One fix covers all the faulty rows**: `HUD._process()` is the one place that hands the HUD's line clocks their seconds (`_lines.step(delta)` and the announcement's decay). The thought bubbles need nothing.

## 4. The change

**`src/ui/hud.gd`, `_process(delta)`**: work out the played seconds once, `var played := 0.0 if get_tree().paused else delta`, and hand `played` to `_lines.step()` and to the announcement's decay. `_teach_the_pause(delta)` keeps its own rule (reset while paused). The doc says: a line's clock counts played seconds; a second the tree is paused for (the pause screen, the summary, the title, the loss hold, the escape's walk-in) is not a second a line was read in, and the HUD still runs then for what it draws. Change the pause-lesson doc's "keeps running behind the title, the pause and the summary" to say the lines' clocks do not. No branch is keyed on one line (designing-classes: the fix in the shared mechanism). `HudLines` stays clock-agnostic and is handed played time.

**`src/ui/hud_lines.gd`**: doc only. The class doc's "every frame's time" becomes "every played second (the HUD hands none while the tree is paused)", and `step()`'s doc says the same.

**`docs/TELEMETRY.md`**, the `cue` row: the seconds after `gone` are played seconds, leaving out those under a pause, as they leave out those under the run lesson.

Rejected:
- **Reading (1)**: it lets the once-a-run lesson be spent unseen (section 1).
- **Making the whole HUD pausable** (`_pauses_with_the_game(_hud)`): it freezes everything else the HUD's frame does (the status line's group lookup, anything a child animates) for a fault that lives in the clocks alone.
- **Handing `HudLines` the pause state**: that is a second place to ask what pauses.

### Forks that do not block, each with my pick

- **F1, the pause lesson after unpausing.** It says "press [pause] to pause". If the player pauses at its second 2, it stands its last 5 s after they come back. Pick: keep it, with no branch for one line.
- **F2, a glow line the summary freezes.** `begin_day()` drops it without a refund, as now, so a line seen under 1 s before the summary stays counted. Pick: no change. It measured at about 0 (section 2), and the day-over save (`main._save_now()`) already holds it counted, so a refund at `begin_day()` would make the run in memory differ from its save.
- **F3, a pause line in the run log.** Pick: not added. The stamp gap in section 2 shows the glow line's case, and after the fix the two agree by construction.

## 5. Tests, the probe and the numbers

Tests go in `tests/test_hud.gd`, beside `_test_the_glow_line_takes_the_line_from_her_words`. Each sets `t.get_tree().paused = true` as `test_pause.gd` does, puts it back to false at the end, and calls `_process()` as the suite already does:

1. **A teaching line stands through paused frames**: `say_once("x")`, pause, ten `_process(1.0)`, the teaching label still says "x" at alpha 1; unpause, `_process(6.5)` still shows it, `_process(1.0)` more and it is gone. *Mutation*: `_lines.step(delta)` in place of `played` makes the label empty after the paused frames, so the test fails.
2. **The glow line is neither born nor spent under the pause**: on `EventBus`, `thought_put_up(walk_wide, …, cross case, 7)` and `rim_drawn(7, true)`, then `_process(1.0)`, pause, five `_process(1.0)`: no `glow_line_said`. Unpause, `_process(1.0)`: said. Pause, ten `_process(1.0)`: still standing. Unpause, `_process(3.0)`: `glow_line_ended(true, 3.0, false)`. *Mutation*: the same as test 1, so it is said under the pause and fails on the first check.
3. **The announcement stands through paused frames**: `EventBus.city_went_quiet.emit()`, pause, ten `_process(1.0)`, and the status label still says `Texts.CITY_WENT_QUIET`. *Mutation*: the announcement decays by `delta` while `_lines` gets `played`, so the test fails. This proves the gate covers both clocks.

`tests/test_hud_lines.gd` is unchanged, since `HudLines` does not change.

**The probe (Haiku, a fixed table, before and after on one detached checkout)**: played runs that read speckled-gecko's `cue` lines, `tools/run.sh --seed S --day D --route calm,home` (not `--invincible`, which stands the clock still) for S in 8, 63, 103, 4400, 5152 and D in 1, 2. For each glow line it records the `up` stamp, the `gone` stamp, the shown seconds, and whether the day ended with the line standing. **Before and after must read the same**: the same lines on the same seconds, the stamp gap equal to the shown seconds, and the summary-covered count (expected 0). That is the check that the fix changes nothing when nothing pauses. The pause case itself is tests 1 to 3, since no dev flag opens the pause on a schedule. Outputs go to `.claude/briefs/designs/glow-line-pause/probe/`.

Gates: `tools/test.sh test_hud test_hud_lines test_telemetry_observer test_pause`, `tools/check.sh`, `tools/lint.sh`, `uv run python tools/check_layers.py`.

## 6. The record, the queue, the review

- **Record** `docs/decisions/2026-12-08-curly-trout.md`: the player's words; reading (2) as the pick, open to overturn; the measures of section 2; the clock table; what was rejected; F1 to F3.
- **Queue**: delete `docs/todo/2026-12-07-curly-trout/` in the same PR. The signed plan and the evidence go where **orchestrating** says.
- **Build**: Sonnet (one gate, three tests, docs).
- **Review line**: a fresh Opus reviewer, because the change alters what every HUD line does under the pause. It checks the reading against #2041 and #2040, that the gate is the one place both clocks are stepped, that each test fails with its mutation, and that the probe's before and after tables match.
