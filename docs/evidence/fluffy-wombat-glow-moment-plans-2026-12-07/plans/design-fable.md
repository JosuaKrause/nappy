# fluffy-wombat, the glow line has no moment on a crossing walk: Fable's design

Scope: `docs/todo/2026-12-07-fluffy-wombat/`. The glow line is the HUD sentence that says what the glow
round a thing means (`Texts.GLOW_LESSON`, "A glow means its noise is reaching her.", and
`Texts.GLOW_LESSON_CROSS`, the same with "That's why we cross."), each said once a run by `HudLines`
while a thought about passing a loud thing stands and that thing's rim is drawn. Everything below is at
`15a22b815`; the outputs are in `probe-fable/` beside this file, `commands.txt` there says how each was made.

## 1. Seen in play

Two runs of the real game (`tools/shot.sh --walk`, `--invincible`, bursts), with scratch prints in
`HudLines` and in the dawn's tutorial phase (`scratch-measurement.patch.txt`):

- **Seed 28, the probe's crossing walk** (`s28-crossing.out`, two sheets). The run log's plan lines read
  "day 1's tutorial: homeless_yeller has no tile of its slot the day's rules allow": the man shouting,
  lesson (6), who paces her sidewalk on the last street before the park, is not stood; the calm rule
  (`UnusedCalmRule`, nothing makes noise onto a park she has not used) refuses all 16 tiles of his slot.
  No glow line goes up in the 32 s. The dog walker's thought ("That's loud. Let's cross at the
  crosswalk.") stands 1.85 s and his rim is never drawn.
- **Seed 63, the route's line** (`s63-line.out`, two sheets). The cross text goes up 2.0 s after the dog
  walker's thought, as built. Then a second man shouting, one the day's ordinary draw stood on a street
  off the route, 389 px from her, gets the *not that way* thought; 5 s later she walks past lesson (6)'s
  own man shouting with his rim lit for 3.8 s and **no thought over her and no words**
  (`s63-line-burst-2-sheet.png`). The prints show him sorted *between* and then *keep away*, never shown.

**Limit of the in-play check:** the probe's crossing walk cannot be replayed blind. It walks the far
sidewalk through the market stall of lesson (2), which is solid in play (the probe has no bodies), so
on seed 28 she is held at the stall ("The sidewalk is blocked. Let's cross the street.") and the later
steps leave the probe's path. What the run does show holds without the path: no man shouting, no rim on
a thing a passing thought is about, no line.

## 2. What the 42 are

The 42 crossing walks of 450 with no moment (`tests/probes/dotted_hare_glow_cross.gd`, seeds 1 to 150 and
1000 to 1299, bare), each seed looked at:

| seeds | cause |
|---|---|
| 29 | **Lesson (6)'s man shouting is not stood at dawn.** His slot's tiles are refused by the calm rule on 22 seeds and mostly by the route's-line rule (`RouteLineRule`, her line must stay free at the junction) on 7. `docs/EVENTS.md` and the record grassy-beaver-golden-puffin already hold this as day 1's known limit. |
| 11 | **He stands, and gets no thought.** A second man shouting off the route was seen first and sorted *not that way*, and a thought is counted once a run under hint and row (`walk_wide/homeless_yeller`, `SeenThingWatcher.counted_as()`), so the lesson's own man is silent. |
| 2 | The same, with the second man sorted *between* near the doorstep for 1.1 s before the dog walker's thought replaced it (38, 1149). |

The second row is not only a crossing-walk matter: **on the route's line, lesson (6)'s man gets no thought
on 10 of the 450 seeds** because a *not that way* thought took it (61, 63, 67, 103, 1049, 1079, 1108, 1191,
1245, 1284), which is a lesson of the tutorial lost, glow line or not. The third row is a different thing:
there she *was* given the passing thought about a man shouting, by the one near her door (on the route's
line that happens in the walk's first 5 s on about 14 seeds), so once a run per row does what it was picked to do.

**What 42 of 450 measures.** On the route's line the cross text is said on every walk measured (150 of 150
and 59 of 59 here), 2 s after the dog walker's thought. Only a player who leaves his sidewalk inside those 2 s misses it (the probe's crossing
walker turns in the tick the thought goes up), and such a player can only get the line from the man
shouting, whose 210 px field no sidewalk of his street avoids. So 42 of 450 is the share of *seeds* on
which a prompt crosser hears no line on day 1; the share of *players* is that times the unknown share who
cross that promptly. The line is once a run, not once a day, so on those runs it waits for the first
passing thought with a rim on a later day; nothing measures yet when that comes (section 3, C).

## 3. Decision

**A. Build: a *not that way* thought no longer spends the row's passing thought.** Layer: simulation.
`SeenThingWatcher.counted_as()` (`src/player/hints/seen_thing_watcher.gd`) counts a thing sorted *not
that way* under `walk_wide/not_that_way/<row>`, once a run; *cross*, *between* and *keep away* stay under
`walk_wide/<row>`, and *fine, quiet* under its case. Reason: *not that way* is about a thing she will not
pass, and it now silences the thought for the one she does pass. It only ever adds a thought; nothing
that goes up today is lost, and an old save reads as before (an old `walk_wide/<row>` count still blocks
the passing thought, which is what it does today).

**B. Not built: the 29 seeds where the man shouting does not stand.** What a lesson's street holds is the
player's (gentle-owl #1253, minty-dolphin #834), and each way to stand something there (a second slot, a
fallback thing, an exemption from the calm rule) overturns a rule the player set or approved. The gap is
a delay of a once-a-run line, on 6.4 % of seeds, for prompt crossers only. Its measure goes to the open
review item on day 1's lessons (`docs/review/2026-10-24-grassy-beaver-calm-newt.md`, which already asks
which of the man shouting's limits to give up) as one more cost of the same choice, not as a new question.

**C. Build, small: the run log says when the glow line is said.** Today only thought bubbles are `cue`
lines, so no played run can show whether or when the line came, which is why this entry had to be found
by a probe, and why the entry's own next step (later days) cannot be measured: days 3 and on have no
tutorial route for a probe to walk. `HudLines` writes a `cue` line when a text goes up ("glow line:
cross text" / "plain text"; the thought's own `cue` line just above names the thing) and when it is given
back under a second. No roll, no state read by play (**telemetry**).

## 4. Files and tests

- `src/player/hints/seen_thing_watcher.gd`: the key, and its doc comment. `src/player/hints/hint_watch.gd`
  only if the listing in the run log's `plan` line ("walk_wide spent dog_walker 1, ...",
  `_spent_under()`) needs care for a three-part id; it prints what follows `walk_wide/`.
- `tests/test_hint_watchers.gd` (beside `_test_a_seen_things_thought_is_counted_named_and_spent`): a thing
  sorted *not that way* is counted `walk_wide/not_that_way/<row>`, once a run; with that spent, a second
  thing of the row on her sidewalk is still asked for and counted `walk_wide/<row>`; the reverse order;
  the passing cases' key is unchanged.
- `tests/test_hint_watch.gd`: a *not that way* thought replaced inside its first second gives back the key
  it spent, also when the watcher's candidate has changed meanwhile (the key is the one taken at the show);
  the `plan` line's listing with both keys.
- C: `src/ui/hud_lines.gd` and whoever hands it the `RunTrace` (`Hud`, from `main`), `tests/test_hud_lines.gd`
  (a fake trace gets one line per text said, one per give-back, none otherwise), `tests/test_telemetry.gd`
  stays green (plans identical with and without a trace).
- Docs: `docs/EVENTS.md` (the thought bubble's row, how a thought is counted), `docs/TELEMETRY.md` (the
  `plan` line's listing, the new `cue` sentence), the events skill if it states the count. A record under
  `docs/decisions/` with section 2's table, the measurements and the rejected options; the two sheets and
  the sweeps under `docs/evidence/` (**session-captures**).

## 5. Numbers, before and after

Probe `tools/test.sh probes/dotted_hare_glow_cross.gd`, bare, the same 450 seeds. "After" is measured with
A as a two-line scratch change (`count-key-change-*.txt`); the builder repeats it on the full 450.

| | before | after |
|---|---|---|
| crossing walks with no moment, the 42 seeds | 42 | 30 (measured; the 12 gain the plain text) |
| crossing walks with no moment, seeds 1 to 150 | 15 | 11 |
| route's-line walks that say the cross text, seeds 1 to 150 | 150 | 150 |
| route's-line walks where lesson (6)'s man stands and gets no thought, 450 seeds | 10 | 0 on those 10 (measured) |
| her thoughts, 150 route's-line walks | 679 | 684 (5 walks gain one) |
| her thoughts, 150 crossing walks | 827 | 836 (9 walks gain one) |
| most thoughts one walk gains | | 1 |
| frames holding two texts | 0 | 0 |

The thought count is the guard against a shower of thoughts (inbox #2040 in dappled-hawk): the builder
reports it for all 450. A row can gain one thought a run at most, by construction. Day 2 is not measured:
the probe's walk has a day-2 branch and no switch to reach it, and adding the switch (`GLOW_DAY`) to
report day 2's count is the builder's to do if the reviewer asks for it. Of the 14 thoughts added in seeds
1 to 150, 7 are lesson (6)'s man, 5 a leaf blower she passes after one she was told not to walk toward,
and 2 the reverse order (fork 2). The 30 left are 28 of B's 29 (seed 20 gains the plain text at a leaf
blower), and 38 and 1149.

## 6. Forks that do not block, with my pick

1. **The key for *not that way*:** per row, once a run (pick), or per case alone, three a run as *fine,
   quiet* is. Per case caps the thoughts lower, but a fourth loud thing off her way gets none, which
   narrows the thought at sight the player asked for (inbox #2045 in teal-gecko), so it would go to the
   board; per row does not.
2. **A passing thought after a *not that way* of the same row, and the reverse:** both allowed (pick; one
   rule, one key). The reverse (*keep away*, then *not that way* about the same kind later) is 2 of the 14
   added thoughts in seeds 1 to 150, both seed 53's leaf blower; closing it needs the watcher to read the
   ledger for a second key, which is more machinery than 2 thoughts in 300 walks earn.
3. **Who writes C's line:** `HudLines` through a `RunTrace` it is handed (pick; `HintWatch` writes its
   `cue` lines the same way), or a bus signal the run log's observer writes from. No GoatCounter event:
   nobody asked for telemetry on the line.
4. **One pull request or two:** A and C together under this entry (pick), since C is how A's effect and
   B's delay are read in a played run.

## 7. Would overturn the player's words: not picked, the board's if wanted

- Standing something else on lesson (6)'s street, widening his slot, or exempting him from the calm rule
  (what a lesson holds and the rule about an unused park).
- Keeping other men shouting out of day 1's ordinary draw, or counting the tutorial's own things apart
  (an aid that exists only in the tutorial, merry-wombat #1841).
- Saying the line with no thought standing, or after it is down (rejected in the record dotted-hare, and
  on seed 28 in play the dog walker's rim is never drawn at all).

None of my picks needs the player before building. One line goes on the board as context for the open
question B names.

## 8. Found beside the question, not designed here

On 372 of the 450 probe crossing walks the thought that the sidewalk is blocked (`cross_street`) goes up
between 8 and 11 s into the walk, 3 to 6 s after the dog walker's thought, and seed 28 in play shows her
there: on the far sidewalk, standing at the market stall of lesson (2), which blocks it, told "The sidewalk
is blocked. Let's cross the street.", and next told to cross for the dog walker. Whether lessons (2) and (3) are meant to meet like this is the player's; it wants a note
of its own in the queue, with `s28-crossing-burst-1-sheet.png`.
