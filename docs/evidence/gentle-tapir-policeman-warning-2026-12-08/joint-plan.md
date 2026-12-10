# The joint plan: gentle-tapir, the policeman's stop lands with no caret before it

For a builder; the Opus planner reviews the build against this file. It is the one plan of the two
planners (their plans, critiques, round-1 files and probes are beside it in
`/Users/krause/workspace/nappy-claude/.claude/briefs/designs/policeman-warning/`). Where this file and those differ, this file holds.

**The things named here.**
- **He** is the policeman a patrol car lets out (a guardsman from day 9): when an investigating patrol
  car stops near her at high heat he gets out, stands with his hand raised for 1 s
  (`Tuning.WARNING_ALONE_MAX`), runs at her at 130 px/s and, on reaching her, **stops her**: his field
  lands 40 points (`EventCatalogue.OFFICER_STOP_EXCITEMENT`) over 1 s (`Tuning.OFFICER_STOP_SECONDS`), and
  he walks back. His row is the copy `EventCatalogue.man_out_of()` makes for the patrol car; his catch does
  not end the day.
- The **amber caret** is the mark over a thing projected to net her 40 points
  (`Tuning.EXPECTED_IMPACT_POINTS`) over the next 5 s (`Tuning.EXPECTED_IMPACT_HORIZON`) if she keeps doing
  what she is doing (PLAYTEST-115 7). It is drawn hollow and flashing while the thing is still in its
  warning (his raised hand) and filled after.
- The **doubled red caret** is the mark over a thing whose own course ends the day
  (`ExcitementSource.will_be_lethal()`). The **mark over her head** is the exclamation mark
  `WarningBoard` raises for a thing that ends the day and for a closing car.
- The **rim** is the glow round a thing, colored by what it netted over the last 5 s, full red at 40.
- The **bar** is the baby's excitement meter (0 to 100).

## 1. The decision

**His stop becomes part of what his amber caret reads: he carries the amber caret whenever he is about to
stop her.** Today no caret and no mark is up before his stop in any walk; his only warning is the car
stopping and his raised hand.

One rule is added, in two files under `src/`. Nothing new is drawn, no number changes, and
`docs/COSTS.md` is not regenerated.

Do not build any of these. Each was weighed and rejected (section 9 says why):
- a mark over her head or a doubled red caret for him;
- a longer raised hand, or a smaller, slower or later stop;
- a course model: his turning, a catch time, anything that projects her along her street or route;
- the stop written into `ExcitementSource.projected_series()`;
- any change to `ExcitementHalo`, `set_expected_horizon()`, `Baby`, `WarningBoard`, `EventOfficer`,
  `EventPursuit`, `EventLook`, `Tuning` or a catalogue row;
- a caret that reads the peak of the running net, for him or for anything.

**If a number you measure differs from one this plan states as expected, stop and report it. Do not adjust
the plan's number, and do not change code to make it match.** Figures marked "report" were not measured
by the planners: write down what you get.

## 2. Order of work

1. Write the new probe (section 6b) and run every "before" measurement (section 7) at the base, before
   any edit under `src/`.
2. The rule (sections 3 and 4).
3. The tests (section 5), each shown failing with the change undone.
4. The probe change (section 6a) and every "after" measurement (section 7).
5. The documents (section 8), the record, the evidence folder, the queue move and the review item
   (section 9).
6. The checks (section 10). One commit, one pull request, as the **committing** skill says.

The hook names the skills each path needs at the first edit there; read each whole when it is named.
Read the **events** and **cues** skills in any case: the change is to a cue of an event, and section 8
edits the cues skill. Run Godot as your brief says (one at a time).

## 3. The rule

**A pursuer whose catch is a stop is counted as landing his stop, whole, while the gap between them is
closing fast enough to shut inside the caret's horizon.**

- **Whose.** A row whose pursuit has `PursuitSpec.stop_excitement()` above 0. Today that is only the man
  out of the patrol car. Every other source answers 0.
- **Not while** he is gone, on his way out, waiting, or has already stopped her
  (`EventInstance.has_stopped_her()`), or while she is held at a district door
  (`WhereSheIs.is_held_at_a_door()`: he does not stop her inside a hold), or while another source is
  charging in his place (`ExcitementSource.is_outranked()`; it cannot happen to him, see section 4).
- **When.** With
  - `gap` = his distance to her less his catch's reach (`EventDef.lethal_reach()`, 26 px for him), and
  - `closing` = his chase speed (`EventDef.chase_speed()`, 130 px/s) less her velocity as
    `ExcitementHalo` told it (`set_her_motion()`) along the line from him to her. He turns to her on
    every tick, through his raised hand too, and runs straight at her (`EventPursuit._chase()`), so from
    his first step this is his course (`EventInstance.caret_velocity()`) less hers along that line. Only
    on the tick he is set down, before his first step, does he still face the way the spawner put him
    (`EventSpawner.create()`'s default, `Vector2.RIGHT`); his chase speed needs no step to have turned him:

  his stop is counted when `gap <= 0`, or when `closing > 0` and
  `gap <= closing * Tuning.EXPECTED_IMPACT_HORIZON`. This is the test the mark over her head uses for a
  closing car, over the caret's 5 s. It holds the present closing rate, as the projection holds present
  velocities. It is not a course and it computes no catch time.
- **How much.** `stop_excitement()` times her sensitivity as the halo told it (1.0 awake, 0.55 asleep,
  `Baby.SLEEPING_SENSITIVITY`). No decay is netted against it.
- **Where it enters.** `ExcitementSource.expected_impact_at()` answers the larger of today's net and this.
  `caret_strength()` is unchanged, so amber is still "40 or more" and the doubled red caret is still asked
  first.

**What follows from it, and is expected:**
- Awake, his caret is amber from the frame he gets out (hollow and flashing through his raised hand,
  filled while he runs) until the frame he stops her. From then on his caret is today's net, which is
  under 40, and his rim reports the stop.
- Asleep, the count is 22 and there is no caret; his rim then tops near 22.
- A mother running straight away from him has no caret: the gap is not closing.
- **The amber line and the stop are both 40 today.** Awake her sensitivity is exactly 1.0, so
  `40.0 * 1.0 >= 40.0` holds with no tolerance. A stop tuned under the amber line loses his caret; a test
  holds that relationship (section 5).

## 4. The code

Two files. Layer: `ExcitementSource` is the world's; `EventExcitement` is the events' simulation, which
already overrides its private hooks (`_projection_velocity()`, `_projects()`, `_may_mark()`). The new
hook follows that pattern: private, overridable, no new public member.

**4a. `src/world/excitement_source.gd`.**

A new hook beside `_projection_velocity()`:

```gdscript
## What this source's catch lands on her, whole, if it is about to catch her and the catch is a cost
## rather than the end of the day; 0.0 for a source with no such catch. ...
func _expected_catch_at(_player_position: Vector2) -> float:
	return 0.0
```

Its docstring says, in the present tense: what it is for (a cost that lands in a second and that no
projection of the source's field contains); that `expected_impact_at()` answers the larger of its net and
this; and that the answer is after her sensitivity.

`expected_impact_at()` keeps asking `expected_gross_at()` first on every call, exactly as today (the
projection's series and its cache depend on that call). It then answers the larger of the net and the
hook, and the hook is asked whatever the gross answered:

```gdscript
func expected_impact_at(player_position: Vector2) -> float:
	var gross := expected_gross_at(player_position)
	var net := 0.0
	if gross > 0.0:
		if _player_expected_total_landing >= 0.0:
			net = net_landed(gross, _player_expected_total_landing, _player_expected_decay_taken)
		else:
			net = maxf(gross - player_decay_rate * Tuning.EXPECTED_IMPACT_HORIZON, 0.0)
	return maxf(net, _expected_catch_at(player_position))
```

Its docstring gains one paragraph: a source whose catch is a cost adds it whole
(`_expected_catch_at()`), and why the net alone cannot show it (the net charges five seconds of decay
against a cost that lands in one). `caret_strength()`'s docstring gains the same clause.
`expected_gross_at()`, `projected_series()`, `will_be_lethal()` and `caret_strength()`'s body do not
change.

**4b. `src/events/simulation/event_excitement.gd`.** The override, beside `will_be_lethal()`, with the
file's `## Overrides ExcitementSource._expected_catch_at.` line:

```gdscript
func _expected_catch_at(player_position: Vector2) -> float:
	var chase := _row.pursuit()
	if chase == null or chase.stop_excitement() <= 0.0 or is_outranked():
		return 0.0
	if _event.is_gone() or _event.is_on_its_way_out() or _event.is_waiting() \
			or _event.has_stopped_her() or _where.is_held_at_a_door():
		return 0.0
	var to_her := player_position - _event.global_position
	var gap := to_her.length() - _row.lethal_reach()
	if gap > 0.0:
		var closing := _row.chase_speed() - _player_velocity.dot(to_her.normalized())
		if closing <= 0.0 or gap > closing * Tuning.EXPECTED_IMPACT_HORIZON:
			return 0.0
	return chase.stop_excitement() * _player_sensitivity
```

Its docstring states the rule of section 3 in its own words, with these four reasons:
- **why whole:** a stop lands in a second, and the caret asks whether she is hit;
- **why the closing rate:** her movement counts (PLAYTEST-115 7), so a mother running away has no caret,
  and it is the mark's own test for a closing car; and **why his chase speed, not his heading:** he turns
  to her on every tick and runs straight at her, so the two agree from his first step; on the tick he is
  set down he still faces the way the spawner put him, and his chase speed does not depend on that;
- **why not at a door:** `EventOfficer` does not stop her inside a hold;
- **why outranked answers 0:** an outranked source promises nothing. It cannot happen to him:
  `EventManager._tell_them_where_she_is()` outranks only a row whose field counts as one barrier
  (`FieldSpec.as_one_barrier()`: the held-street row and the checkpoint's hut, gate and post).

It does not ask for a clear line between them, as `will_be_lethal()` does not.

**4c. `src/events/data/event_catalogue.gd`, docstrings only.**
- `OFFICER_STOP_EXCITEMENT` gains one sentence: his amber caret before the stop stands only while this,
  times her sensitivity, is at least `Tuning.EXPECTED_IMPACT_POINTS`
  (`EventExcitement._expected_catch_at()`), and `tests/test_event_carets.gd` holds it.
- `man_out_of()`'s paragraph that ends "his warning is the car stopping to let him out and his raised
  hand" gains: and the amber caret over him from the moment he is about to stop her.

**What you check in the code before you finish:**
- `rg -n "expected_impact_at\(" src` shows one caller, `caret_strength()`.
- `rg -n "stopping_her_for\(|HuntSpec.pressing\(" src` shows the stop is given only in
  `EventCatalogue._out_of()` for a vehicle whose hunt presses, and `HuntSpec.pressing()` is used by the
  patrol car's row alone and lets out one man. If either is not so, stop and report.

## 5. The tests

Each new check is run once with the change undone and its failure message kept for the pull request
(the **writing-tests** skill: a test that cannot fail holds nothing). "Undone" is named per check.
Nothing asserts 40, 26 or a lead in seconds.

**5a. `tests/test_event_carets.gd`** (the suite of the mark a live event carries). One new test, added to
`run()`. The man is the shipped row,
`Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(8))`, a real `EventInstance`
hearing a `WhereSheIs` the test tells before every step, as
`tests/test_excitement_source.gd`'s `_test_the_raised_hand_alone_holds_the_doubled_caret_down` steps the
van's man. She starts at the origin. Each tick the test tells the source her motion the way the halo
does (`set_her_motion(velocity, decay, sensitivity)`, the decay being `Tuning.EXCITEMENT_DECAY_WALKING`
while she walks, `Tuning.EXCITEMENT_DECAY_IDLE` while she stands and `Tuning.EXCITEMENT_DECAY_RUNNING`
while she runs), steps him, moves her by her velocity, and asks `source().caret_strength()`.

| Case | Setup | Holds | Fails with this undone |
|---|---|---|---|
| The relationship | the row alone | his `pursuit().stop_excitement()` is at least `Tuning.EXPECTED_IMPACT_POINTS`; the message says that if it fails the caret or the number is to be decided, and the test is not to be changed | the constant lowered |
| 1. She walks past | he 96 px beside her line, set up facing `Vector2.RIGHT` as `EventSpawner.create()` sets him, she walks along it at `Tuning.WALK_SPEED`, baby awake | strength is 1 on his first tick with his hand up (`is_telegraphing()`), 1 on every tick until `has_stopped_her()`, never 2; 0 on the tick he has stopped her and on every tick after, through his walk back | the override returning 0.0 |
| 1b. She stands | he 96 px beside her, she stands | 1 on every tick until he has stopped her, never 2 | the override returning 0.0 |
| 2. Asleep | as 1, sensitivity told as `Baby.SLEEPING_SENSITIVITY` | 0 on every tick before the stop | the `* _player_sensitivity` removed |
| 3. She runs away | he 100 px straight behind her, her velocity `Tuning.RUN_SPEED` away from him, told running | 0 on every tick, and he never stops her | her velocity not subtracted (his course alone) |
| 4. She walks away | he 60 px straight behind her, her velocity `Tuning.WALK_SPEED` away from him | 1 on every tick until he has stopped her | the override returning 0.0 |
| 5. Held at a door | as 1b, `WhereSheIs.tell()` with `held` true from the first tick through his raised hand | 0 on every tick of his raised hand; told not held, 1 on the next tick | the door clause removed |

Case 1 also holds what is drawn, with the suite's own helpers (`_carets()`, `_is_hollow()`, as
`_test_a_caret_is_hollow_while_its_thing_warns_and_filled_once_it_starts` uses them): one caret, amber
and hollow, on a frame with his hand up; one caret, amber and filled, on a frame while he runs.

The suite's header sentence that lists what it holds gains this case.

**5b. `tests/test_event_parts.gd`** (the warning board's rule). No new check. That he raises no mark over her head (PLAYTEST-05 3: a mark raised for a cost is ignored)
is held by `_test_only_a_lethal_thing_puts_the_mark_over_her_head`: its dog walker goes through the same
skip in `WarningBoard` (`if instance.is_gone() or not instance.ends_the_day(): continue`), so a check for
him would be a duplicate (the **writing-tests** skill), and this build does not touch the board. The pull
request names that check.

**5c. Existing checks.** Run the whole suite. If an existing check fails because it states that he
carries no caret before his stop, change only that statement and name the check in the pull request. Any
other failure: stop and report.

## 6. The probes

Probes print and assert nothing. Both are run before and after.

**6a. `tests/probes/tall_otter_follow.gd`: its check learns the counted stop.** The probe compares its
own figure of the net (`own_net`) with the source's `expected_impact_at()` and counts the ticks that
differ (`ZFCHECK|mismatches|<count>`). For a row whose catch is a stop the source's answer is now the
larger of the net and the whole stop. In `_walk()`, a tick is a mismatch only if the source's net is
neither `own_net` nor the larger of `own_net` and the row's `pursuit().stop_excitement()` (times the
sensitivity the probe told, 1.0), each within `CHECK_TOLERANCE`. The probe keeps no copy of the closing
test. Its header gains two sentences: the policeman's net column carries his counted stop while he is
about to stop her, and what the check allows for him. The `ZF` line, its columns, the nine officer walks
and every other walk are unchanged; `follow.js` is not edited.

**6b. A new probe, `tests/probes/gentle_tapir_stop.gd`.** It walks him only, with the walk loop of
`tall_otter_follow.gd`'s `_walk()` (the instance on open ground hearing a `WhereSheIs`, in the tree,
no warm-up, `STEP` 0.05, the bar stepped by a copy of `Baby`'s rule, the caret read from the source in
the halo's order: gross asked, series read, horizon told, `expected_impact_at()` asked). The planners'
probes are the model for what it adds, and are not copied whole:
`/Users/krause/workspace/nappy-claude/.claude/briefs/designs/policeman-warning/probe-fable/gentle_tapir_peak.gd` for the ground and the starting bar,
`/Users/krause/workspace/nappy-claude/.claude/briefs/designs/policeman-warning/probe-fable/gentle_tapir_officer.gd` for the sensitivity and the running walks. Leave out every
planner's copy of a rule in them (`A`, `I`, `B`, the spliced series, the peak, the catch time).

What a walk takes: where he starts, her velocity, whether she runs (told to `WhereSheIs.tell()`), her
sensitivity (told to `set_her_motion()` and applied to what lands on the bar, as `Baby` applies it; the
baby told asleep to `WhereSheIs` when it is under 1), the bar's decay in points a second, the bar at the
start, the seconds walked.

The walks, she starting at the origin:

| Set | Walks | Geometry |
|---|---|---|
| Grounds | 4 grounds x 2 bars x 9 = 72 | decay = `Tuning.EXCITEMENT_DECAY_WALKING` x 0.02 (main road), 1.0 (ordinary street), 1.5 (precinct), 2.0 (calm ground); the bar starts at 0 and at 30; he starts `ahead` of her along +x by 0, 80, 160 px and `side` of her line by 48, 96, 144 px; she walks +x at `Tuning.WALK_SPEED`, 16 s. Tags `ground<m>|bar<b>|ahead<a>|side<s>` |
| More, ordinary street, calm bar, `d` = 48, 96, 144 | 15 | `away|d`: he at (-d, 0), she walks +x. `runaway|d`: the same, she runs at `Tuning.RUN_SPEED`. `toward|d`: he at (d + 80, 0), she walks +x. `still|d`: he at (0, d), she stands, 8 s. `runacross|d`: he at (0, d), she runs +x. 16 s unless said |
| Asleep, ordinary street, calm bar | 1 | he at (0, 96), she walks +x, sensitivity `Baby.SLEEPING_SENSITIVITY`. Tag `asleep|ahead0|side96` |

It prints one `GS` line per walk, no per-tick lines:

    GS|<tag>|stops her at|hand down at|first amber|amber ticks before the stop/ticks before the stop|
       amber ticks from the stop on|doubled red ticks|bar before the stop|bar at its top|rise|
       top rim|rim 30 at|rim 40 at|top net before the stop

- **amber** is a tick where the source's `expected_impact_at()` is at least
  `Tuning.EXPECTED_IMPACT_POINTS`; **doubled red** is `will_be_lethal()`.
- For a walk where he never stops her, "before the stop" is the whole walk and the stop columns print `-`.
- The rim is `tall_otter_follow.gd`'s: what landed in the last 5 s less the decay the bar took in them.

Its header states what it is for (the record gentle-tapir), the command
(`tools/test.sh probes/gentle_tapir_stop.gd`), and its limits: open ground, no walls, no crowd, no patrol
car, one source; the bar's decay is the walking decay times the ground's multiplier on every walk, the
standing and running ones included (in the game standing gives nothing back and running 0.5 a second);
her own running noise is not on the bar; she keeps walking through the stop.

## 7. What is measured, before and after

Keep every output in a scratch directory outside the repository until section 9 says what is kept.

**7a. The nine walks, as the entry measured them.**
`tools/test.sh probes/tall_otter_follow.gd > <raw> 2>&1`, then
`node docs/evidence/tall-otter-caret-geometry-2026-12-07/built/follow.js <raw>` and the same with
`--walks officer`.

| The nine officer walks | Before (expected) | After (expected) |
|---|---|---|
| he stops her at | 2.65, 3.15, 3.75, 1.20, 1.80, 2.50, 1.30, 1.55, 2.00 s (ahead 0, 80, 160 by side 48, 96, 144) | the same |
| top rim | 51.3, 55.4, 59.4, 37.4, 43.2, 49.2, 38.6, 40.7, 44.3; 40 or more in 7 | the same |
| first amber | none | 0.05 s in all nine |
| amber ticks before the stop / ticks before the stop | 0 of 52, 62, 74, 23, 35, 49, 25, 30, 39 | every one: 52, 62, 74, 23, 35, 49, 25, 30, 39 |
| amber before the stop, before rim 30, before rim 40 | none | 1.15 to 3.70 s, 1.65 to 3.75 s, 2.30 to 3.90 s (rim 40 in 7 walks) |
| top net | 7.6, 1.9, 1.9, then 0.0 six times | 40.0 in all nine |
| amber from the stop on; doubled red | 0; 0 | 0; 0 |
| `ZFCHECK|mismatches` | 0 | 0 |
| every other group's lines in the summary | | identical: a diff of the two summaries without the officer lines is empty |

The two tick-count rows (amber ticks before the stop; amber from the stop on and doubled red) are read
from 7b's `GS` lines for the same nine walks (ordinary street, bar 0); the rest from `follow.js`.

**7b. The four grounds and the extra walks.** `tools/test.sh probes/gentle_tapir_stop.gd`.

The nine walks per ground. He stops her at the same nine times on every ground. "After" is expected;
"before" is expected on the ordinary street and reported elsewhere.

| Ground (decay a second) | Bar's rise over his stop | Top rim, calm bar; walks at 40 | Top rim, bar of 30; walks under 30 | After: walks amber before the stop, on every tick | Before: walks with any amber tick |
|---|---|---|---|---|---|
| main road (0.12) | +41.1 to +41.4 | 46.4 to 82.3; 9 | 46.4 to 82.3; 0 | 9 of 9, both bars | report |
| ordinary street (6) | +35.3 to +35.6 | 37.4 to 59.4; 7 | 33.9 to 54.8; 0 | 9 of 9, both bars | 0 of 9 |
| precinct (9) | +32.5 to +32.9 | 34.1 to 48.4; 4 | 27.7 to 40.9; 3 (27.7, 27.9, 28.8) | 9 of 9, both bars | report |
| calm ground (12) | +29.9 to +30.3 | 30.8 to 37.6; 0 | 21.5 to 27.5; 9 | 9 of 9, both bars | report |

On the main road from a bar of 30 the bar reaches the cap (100) in two walks, and their rise reads lower
(28.8, 35.6); that is expected. "Amber, then a rim under 30" from a bar of 30 (3 of 9 in the precinct,
9 of 9 on calm ground) is the rule's stated limit: **report it, it is not a failure.** Amber ticks from
the stop on and doubled red ticks: 0 expected on the ordinary street, report elsewhere.

The extra walks, ordinary street, calm bar. Stop times and rims are measured (the same before and
after); the amber column is the expectation after, and "report" where no planner measured this geometry
under the built rule. Before, no walk has an amber tick except the `away` walks, which today show a few
at the start from his field's own net (keep them in the before column).

| Walk | He stops her at | Top rim | After: amber before the stop |
|---|---|---|---|
| `still|d` 48, 96, 144 | 1.15, 1.50, 1.90 s | 37.6, 41.0, 44.2 | every tick: 22, 29, 37 |
| `toward|d` 48, 96, 144 | 1.05, 1.30, 1.50 s | 36.3, 38.5, 40.3 | every tick expected; report the counts |
| `away|d` 48, 96, 144 | 3.75, 5.00, 6.25 s | 60.4, 67.2, 67.4 | amber at the first tick and at the stop in all three; at 144 it is off for a stretch round the end of his raised hand, while the catch is more than 5 s away at the present closing rate; report the counts |
| `runaway|d` 48, 96, 144 | never | report (the planners measured under 1) | 0 ticks expected; report |
| `runacross|d` 48, 96, 144 | never | report (the planners measured under 5) | only while his hand is up (to 0.95 s; the planners measured 9 ticks, to 0.45 s, at 96), none after; report the counts |
| `asleep|ahead0|side96` | 3.15 s | 22.2 | 0 ticks; top net 22.0 |

**7c. Nothing else moves: the excitement fingerprint.** As its header says:
`tools/test.sh probes/excitement_fingerprint.gd > before.txt`, the `^XF` lines without `XF_COST`, and
the same after. **Expected: identical**, except lines of a source whose row is a man whose catch is a
stop, if the walks hold one (then list his lines). Any other differing line: stop and report.

**7d. Nothing else moves: the tutorial rig's 22 walks.** The rig's route on days 1, 5, 8 and 11 with the
crowd is walked by `tests/probes/curly_puffin_sight.gd` with lilac-hare's kept probe edit, which applies
cleanly at `ba760f89b`:

    git apply docs/evidence/lilac-hare-caret-plans-2026-12-07/built/probe-instrumentation-built.patch.txt
    ZZ_DAYS=<day> tools/test.sh probes/curly_puffin_sight.gd > day<day>-raw.txt     # days 1, 5, 8, 11
    git apply -R docs/evidence/lilac-hare-caret-plans-2026-12-07/built/probe-instrumentation-built.patch.txt

Before and after. Compare the `ZT|` and `ZP|` lines of each day. **Expected: identical**, since the rig
walks at no heat and no patrol car lets a man out. Then `rg "giving_chase" day*-raw.txt`: if a man out of
a car is there, list his first caret, his stop and his rim. **The edit is never committed**: check
`git status` shows `tests/probes/curly_puffin_sight.gd` unmodified before you commit. If the edit does
not apply at your base, do not repair it: say so in the report, and 7c stands as the check.

**Not run:** the cost probe (`tests/probes/misty_raven_cues_cost.gd`). The hook's first line answers 0
for every row with no stop.

## 8. The documents

Present tense, no history, the player's words cited and never quoted, every name said with what it does
(`CLAUDE.md`). Skills state the rule; the record holds the figures.

**8a. `.claude/skills/cues/references/halo-and-projection.md`.** In the bullet "She is projected
straight on", replace the sentence "The policeman a patrol car lets out carries neither caret before his
stop, which is not in any projection of his field." with: "The policeman a patrol car lets out is the
one thing whose caret counts something outside its projection (the next bullet)." Then add this bullet
after it:

> - **A catch that is a stop is counted whole.** A pursuer whose catch costs her points instead of ending
>   the day (`PursuitSpec.stop_excitement()`: the man a patrol car lets out) is about to stop her when
>   the gap between them, less his catch's reach, closes at its present rate fast enough to shut within
>   `Tuning.EXPECTED_IMPACT_HORIZON`: his chase speed less her velocity along the line from him to her
>   (he turns to her on every tick and runs straight at her), the
>   test the mark over her head uses for a closing car. Then
>   `expected_impact_at()` answers the larger of his net and his stop times her sensitivity
>   (`EventExcitement._expected_catch_at()`), with no decay netted against it: the net charges five
>   seconds of decay against a cost that lands in one, and never reaches the amber line for him. Nothing
>   is counted while he waits, leaves or has stopped her, or while she is held at a door, where he does
>   not stop her. Her velocity counts, so a mother running away from him has no caret
>   (PLAYTEST-115 7). The stop is not written into the projected series, so no other caret's share of
>   the decay moves. He is amber on every ground; where the ground gives much back (a precinct, calm
>   ground) and the bar is not calm, his rim then reads under the caret. He never carries the doubled
>   red caret and raises no mark over her head, since his catch does not end the day.

**8b. `.claude/skills/cues/SKILL.md`.**
- The caret bullet of the vocabulary ("amber at `Tuning.EXPECTED_IMPACT_POINTS`") gains: or when a man
  whose catch is a stop, the one a patrol car lets out, is about to stop her
  (`references/halo-and-projection.md`).
- "Proposed, not asked for" gains a bullet: **the amber caret over the man a patrol car lets out counts
  his stop whole, on every ground**, the planners' pick, open to the player's overturn. The words it
  extends are PLAYTEST-115 7 (the caret is what she very likely nets, and the halo roughly matches) and
  inbox #669 in coral-lark (his catch is a substantial cost that ends the day only from a meter already
  high); neither says what the caret shows where the ground gives part of the stop back. The alternative
  is a caret only where what she nets reaches the amber line, which leaves most of his stops on an
  ordinary street with no caret.

A sentence in a skill that stops being true is a skill fix: the pull request's description names the
skill, the sentence, and what it says now, for the player.

**8c. `docs/EVENTS.md`.** In substance, each where the document speaks of it today:
- the caret's "Its colour" row: amber also stands over a man whose catch is a stop while he is about to
  stop her, his stop counted whole, with the function's name;
- "The pursuer on foot": after the sentence that his catch out of a patrol car is a stop, that the
  amber caret is over him from the moment he is about to stop her, hollow through his raised hand;
- the heat section's paragraph on the patrol car's man, the same clause once.

Then `rg -n -i "neither caret|no caret before|raised hand" docs/*.md .claude/skills CLAUDE.md src` and
correct any other current sentence that says his only warning is the car and his hand. Records, playtest
files and evidence folders are not current documents: leave them.

**8d. Comments under `src/` that state the old rule.** `Tuning.EXPECTED_IMPACT_POINTS`' comment and
`EventLook._wants_a_mark()`'s comment say the caret is the gain above what a thing lands now; each gains
the one exception, in a clause. No code changes in either file.

## 9. The record, the evidence, the queue and the review item

**9a. The record, `docs/decisions/<the build's date>-gentle-tapir.md`** (the **committing** skill and
`docs/DECISIONS.md` say what a record owes). Heading:
`# gentle-tapir — The policeman's stop is in his amber caret · <the build's date>`. In this order:

1. **The player's words.** PLAYTEST-115 7 (the caret is the net gain she very likely gets if she keeps
   doing what she is doing, and the halo then roughly matches). Inbox #669 in coral-lark (his catch is a
   stop: a substantial cost, ending the day only from a meter already high). PLAYTEST-05 3 (a mark raised
   for a cost is ignored). Read as: he is careted, and by the caret that means a cost.
2. **What the entry said, and who filed it:** the build of tall-otter, as that plan's result (A); nine
   walks, a stop in all, a rim at 40 in seven, no caret in any.
3. **The rule built** (section 3), and that nothing new is drawn.
4. **Why the caret's own arithmetic cannot show him.**
   - His stop written into his projected series and netted as built: a top net of 10.2 to 29.2 (the
     Fable planner), 0 to 33.8 (the Opus planner), never 40.
   - Even what really landed, read forward, reaches 40 before the stop in 3 of 9
     (`probe-opus/perfect-forward.txt`). The rim gets there by adding the approach already landed.
5. **The measurements:** section 7's tables with your figures, before and after, and the rig's limits.
6. **The pick, open to the player's overturn: he is careted whenever he is about to stop her, on every
   ground.** The four-ground table of 7b. The stated limit: from a bar that is not calm, on ground that
   gives much back, the amber caret is followed by a rim under 30 (from a bar of 30: 3 of 9 walks in a
   precinct, 9 of 9 on calm ground, rims 21.5 to 28.8), while the bar itself rises 30 to 33 points in the
   second. Why it is built this way:
   - the entry asks how, not whether;
   - the alternative, a caret only where what she nets reaches 40, even built perfectly (amber exactly
     where his rim then reaches 40) shows him in 9, 7, 4 and 0 of 9 walks on the four grounds from a calm
     bar and 9, 4, 1 and 0 from a bar of 30;
   - from a bar of 60 his stop takes the bar to the cap in 4 of 9 walks on an ordinary street.

   **What reopens it:** the player says his caret stood over a stop that did little, or overturns the
   pick. The way back is then a caret only where what she nets reaches the amber line, or counting what
   a thing already landed in its caret, which the record tall-otter sends to the board first.
7. **The planners' own calls, not for the player:**
   - the closing rate, not his course with her held still;
   - scaled by her sensitivity;
   - inside `expected_impact_at()`, so one number decides the caret;
   - the stop kept out of the projected series;
   - hollow and flashing through his raised hand;
   - nothing counted at a door's hold;
   - no clear-line test.
8. **Rejected**, each with its figure:
   - **The peak of the running net for every caret.** As prototyped it differs from today's net on
     15,377 of 53,618 ticks of the other rows and puts a caret on things she is already inside (98
     ticks: the pigeon flock 53, the wreck that seals a street 45). As designed (gain above what lands
     now) it shows him in 3 of 9 walks on an ordinary street. Either form shows him in 0 of 9 on calm
     ground. No entry is opened for it.
   - **A catch time by pure pursuit:** a course model, which the entry rules out.
   - **Her held still:** a caret for 29 ticks to a runner he never catches; it would need the board.
   - **The projection's two straight lines:** up only 0.05 to 1.25 s before the stop in eight of nine
     walks and never in one.
   - **The mark over her head** (it means the day ends; PLAYTEST-05 3), **the doubled red caret** (his
     catch does not end the day), **a longer hand or a changed stop** (neither gives a caret).
9. **What each planner conceded and held.**
   - The Opus planner withdrew the peak, the pure-pursuit catch time and the per-sample horizon
     interface, and took the Fable planner's rule.
   - The Fable planner took the Opus planner's door clause, its fifteen walks and its build checks, and
     conceded that a number following the rim's top is closer than a flat 40 (3.4 against 7.5 points
     apart over the nine walks, on the prototype's arithmetic).
   - Both hold the limit of item 6.
10. **What this changes in an earlier record, which is not rewritten:** tall-otter's result (A), that he
    carries no caret before his stop, held until this build.

**9b. The evidence folder, `docs/evidence/gentle-tapir-plans-<the build's date>/`**, as the **verify**
skill's evidence reference says (compact, a README with the claim, the limits, the revisions and the
commands). Copy in from `/Users/krause/workspace/nappy-claude/.claude/briefs/designs/policeman-warning/`:

| File | What it is |
|---|---|
| `plan.md` as `joint-plan.md`; `design-fable.md`, `plan-opus.md`, the two critiques, `discussion/` | The plan and the planners' working (working, not instructions). |
| `probe-fable/`: the two `.gd` files as `.gd.txt`, `analyze.js`, `analyze-peak.js`, `officer-analysis.txt`, `peak-analysis.txt` | The Fable planner's probes and analyses. |
| `probe-opus/`: `summary.txt`, `perfect-forward.txt`, `peak-summary.txt`, `prototype.patch.txt` | The Opus planner's prototype and analyses. |

Write into `built/`: the `GS` lines before and after, the officer listing of `follow.js` before and
after with the `ZFCHECK` line, the fingerprint's verdict, the rig walks' verdict per day, and the failure
message of each test with its change undone. **Not kept:** raw lines (`officer-raw.txt`,
`peak-raw.txt`, the `raw-*.txt` files, your `ZF`, `XF`, `ZT` and `ZP` output).

**9c. The queue.** The entry closes with this pull request: its folder
`docs/todo/2026-12-07-gentle-tapir/` is removed and its record is the file of 9a (`docs/TODO.md` and the
**committing** skill say how an entry closes). First `rg -n "gentle-tapir" docs .claude CLAUDE.md src tests`
and correct each current document that points at the open entry; records and evidence are left.

**9d. The review item, `docs/review/<the build's date>-gentle-tapir.md`**, in the form of
`docs/review/2026-12-06-sunny-tapir.md` (the **playtest-feedback** skill governs the folder). It asks one
thing and needs the game:

- **What to do.** On a day where the heat has a patrol car stop for her, let the policeman it lets out
  stop her: once on an ordinary street from a calm bar, and once in a park or a precinct with the bar
  about a third full. Say how to reach such a day with what `src/dev/dev_flags.gd` and the **verify**
  skill offer; add no flag.
- **The line to play.** His amber caret is up from the moment he gets out, hollow while his hand is up.
  On the street his rim then goes full red. In the park, with the bar a third full, his rim reads about
  half to two-thirds red after the same caret, while the bar jumps about 30. Is the caret right there, or
  should it show only where the full amount stays on the bar?
- **The pick open to overturn:** careted whenever he is about to stop her; the record gentle-tapir.

## 10. The checks

- The suite and the project's checks as the **verify** skill says, and `./tools/lint.sh` for the governed
  documents (it runs the citation check).
- `git status`: no `override.cfg` change, `tests/probes/curly_puffin_sight.gd` unmodified, nothing from
  the scratch directory.
- The pull request's description carries: the rule in three sentences; section 7's tables with your
  figures; each new test's failure with its change undone; the pick named open to the player's overturn
  with its limit; the skill sentence that changed; and what was reported rather than expected.

## For the player

No fork needs the player before the build. The one pick open to their overturn is section 9a item 6: he
is careted whenever he is about to stop her, on every ground. It reads PLAYTEST-115 7 and overturns
nothing they asked for, so it is built and played, not asked (the **board** skill, "Build first, ask only
where building cannot"). The review item of 9d says what to play.

## Still disagreed

Nothing.

## Signed

- The Fable planner: signed, 2026-12-07; the wording corrections of `discussion/r3-fable.md` applied (why his chase speed, case 1's undone column, a stray line in 5b; no rule and no code line changed).
- The Opus planner: signed, 2026-12-07, with the edits of `discussion/r2-opus.md` (closing from his chase speed; 5b replaced); re-signed 2026-12-07 on the wording corrections of `discussion/r3-fable.md`, confirmed in `discussion/r3-opus.md`.
