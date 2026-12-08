# Round 1, the Fable planner (policeman-warning; gentle-tapir, the policeman's stop lands with no caret before it)

Read whole: `critique-of-fable-by-opus.md`. Figures are from `probe-fable/peak-analysis.txt` and
`probe-fable/officer-analysis.txt` (my probes, as built at ba760f89b; nothing new was run for this round)
and from the source, read again for point 4. "He" is the policeman a patrol car lets out at high heat,
who raises his hand for 1 s, runs at her and stops her: 40 points land in 1 s.

## 1. The real fork: careted whenever he is about to stop her, or only where what she nets reaches 40

**Pick: whenever he is about to stop her.** That is the design both critiques ended on; what follows is
what each answer does, where mine is wrong by the rim, and why I still pick it.

What his stop does on each ground (tall-otter's nine walks, she walks on at 92 px/s; decay is what her
walking gives back there, `Tuning.EXCITEMENT_DECAY_WALKING` 6 a second times the ground's multiplier):

| Ground (decay) | Bar's rise over his stop | His top rim from a calm bar; walks where it reaches 40 | His top rim from a bar of 30; walks at 40 |
|---|---|---|---|
| main road (0.12/s) | +41.1 to +41.4 | 46.4 to 82.3; 9 of 9 | the same; 9 |
| ordinary street (6/s) | +35.3 to +35.6 | 37.4 to 59.4; 7 | 33.9 to 54.8; 4 |
| precinct (9/s) | +32.5 to +32.9 | 34.1 to 48.4; 4 | 27.7 to 40.9; 1 |
| calm ground (12/s) | +29.9 to +30.3 | 30.8 to 37.6; 0 | 21.5 to 27.5; 0 |

What each answer shows, walks of nine with an amber caret before the stop:

| Ground | Whenever he is about to stop her | Only where she nets 40: the best any build could do (amber exactly where his rim then reaches 40), calm bar / bar of 30 | Only where she nets 40, as measured: the withdrawn prototype / the peak as designed (gain above what lands now) |
|---|---|---|---|
| main road | 9 | 9 / 9 | 9 / 9 |
| ordinary street | 9 | 7 / 4 | 8 / 3 |
| precinct | 9 | 4 / 1 | 3 / 0 |
| calm ground | 9 | 0 / 0 | 0 / 0 |

- **The caret's arithmetic as it is built can never show him on an ordinary street**: it nets five seconds
  of decay (30 points) against a 40-point stop, and my first probe got a top net of 10.2 to 29.2 with the
  stop written into the projection. So "only where she nets 40" needs a new arithmetic (the peak, now
  withdrawn) or his course (forbidden by the entry), and even a perfect one leaves him uncareted in 2 of 9
  ordinary-street walks from a calm bar and 5 of 9 from a bar of 30.
- **What "only where she nets 40" leaves unwarned** is the same stop: 30 to 36 points on the bar in one
  second. From a bar of 60 it takes the bar to the cap (100) in 4 of 9 walks on an ordinary street and to
  93.9 to 99.3 in the other five, to 87.7 to 100 in the precinct, to 81.5 to 87.5 on calm ground. The
  player's own description of his catch is a substantial cost that ends the day only from a meter already
  high (inbox #669 in coral-lark), and a high meter is where this answer drops the caret first (4 of 9 on
  an ordinary street from a bar of 30).
- **Where "whenever" is wrong by the rim**: an amber caret (amber means 40) followed by a rim that never
  reaches 30.
  - From a calm bar: 0 of 9 on every ground. Every rim passes 30, which is the standard lilac-hare's
    measurement used.
  - From a bar of 30: 0 on the main road and the ordinary street, 3 of 9 in the precinct (27.7, 27.9,
    28.8), 9 of 9 on calm ground (21.5 to 27.5). The same from a bar of 60.
  - The caret says 40 and the bar rises 30 to 33 there. That is the whole of the error: 7 to 10 points on
    the two fastest grounds.

**Why "whenever", read against the player's words** (PLAYTEST-115 7: the caret is what she very likely
nets if she keeps doing what she is doing, and the halo afterwards roughly matches):

1. **The entry asks how, not whether.** It reads PLAYTEST-115 7 as: she very likely takes his stop, so it
   is careted. An answer that leaves the stop with no caret in 2 to 9 of 9 walks, depending on the ground
   and the bar, answers whether.
2. **What she nets from him is 40 wherever she is; what differs is what her own walking gives back in the
   same second.** A mother who stands on calm ground nets the whole 40 (standing gives nothing back,
   `Tuning.EXCITEMENT_DECAY_IDLE` 0.0). From a raised bar on calm ground, where his rim reads lowest, the
   bar ends about 42 points above where it would have stood without him (it would have fallen 12 in that
   second and rose 30). The rim reads low there because it charges him, the only thing landing, with all
   of the ground's return.
3. **The caret is the mark of what she can still avoid** (lilac-hare's own reason for reading the gain).
   His stop is avoided the same way on every ground: running for 0.35 s once his chase is 1.5 s old shakes
   him off, and a door's hold keeps him out. Under "whenever" the caret then goes down (0 ticks to a
   mother running straight away), so it answers what she does. A warning that is up on the street and
   missing in the park teaches her that the park makes him harmless, and the bar says otherwise.
4. **The caret already holds her ground out of the projection and errs high** (lilac-hare, a planners'
   call: walking onto calm ground makes the caret read slightly high, the safe side). One rule with no
   ground in it is the same call.
5. **The two errors are not the same size.** "Whenever" at its worst shows amber and then a rim half to
   three-quarters red, on the two grounds that give the most back. "Only where she nets 40" at its best lets a
   30-to-36-point jump land with no caret, a full-red rim among them (the withdrawn prototype in the
   precinct: `ahead80|side144`, rim 42.0, top reading 37.3).

**Does the pick need the board?** No. The player's words leave open whether a counted catch is "what she nets";
nothing the player said is dropped or narrowed, and undoing the pick is one condition in one function. Under the
board skill's "Build first, ask only where building cannot" it is built on the pick and named open to
the player's overturn in the brief, the pull request and the record, with one Review-tab line saying what to
play: let him stop her in a park with the bar a third full.

**If the orchestrating session reads it as neither answer being clean, the question would be:**

- Question: On park and precinct ground, should the policeman a patrol car lets out show the amber caret
  before he stops her, as he does on a street?
- Context: He gets out when a patrol car stops for her at high heat, raises his hand for a second, runs
  at her and stops her: 40 points land in one second on every ground. On an ordinary street the bar
  rises about 35 and his rim then tops 37 to 59 (40 is full red and is what amber promises). In a
  precinct, where walking gives back 9 points a second, the bar rises about 33 and his rim tops 34 to 48
  from a calm bar, 28 to 41 from a bar a third full. In a park (12 a second) the bar rises about 30 and
  his rim tops 31 to 38 from a calm bar, 21 to 28 from a bar a third full. PLAYTEST-115 7: the caret is
  what she very likely nets, and the halo afterwards roughly matches. Careted everywhere: in a park the
  amber caret is followed by a rim half to two-thirds red. Careted only where his rim will reach 40: no
  caret before any stop in a park and before 5 of 9 in a precinct, and from a bar of 60 the uncareted
  stop still takes the bar to 82 to 88 in a park, 88 to 100 in a precinct and 94 to 100 on a street.
- My pick: careted everywhere he is about to stop her.

## 2. The peak for every caret: its own entry, not built here

Agreed. Nothing in this build touches `ExcitementHalo`, `set_expected_horizon()` or the per-sample decay.
The record gentle-tapir lists it under what was rejected, with the three figures that a later planner
would otherwise measure again:
- on the rows other than his, the prototype's peak differs from today's net on 15,377 of 53,618 ticks
  and puts a caret on things she is already inside (98 ticks: the pigeon flock 53, the wreck that seals a
  street 45);
- the peak as designed (gain above what lands now) shows him in 3 of 9 walks on an ordinary street;
- either form shows him in 0 of 9 on calm ground.

No queue entry is opened by this build: no measurement asks for it. Fork, not blocking: if the
orchestrating session wants it filed, it is filed as "measure first", with the gain above now subtracted,
on the 179 straight walks, the tutorial rig's 22 and a two-source case.

## 3. The catch test: the closing rate, no pure pursuit

Agreed, as `design-fable.md` states it:
- his stop is counted when `gap <= 0`, or `closing > 0` and `gap <= closing * Tuning.EXPECTED_IMPACT_HORIZON`
  (5 s);
- `gap` is his distance to her less his catch's reach (`EventDef.lethal_reach()`, 26 px);
- `closing` is his course (`EventInstance.caret_velocity()`, his heading at 130 px/s, through the raised
  hand too) less her velocity as the halo told it, along the line from him to her: the test the mark over
  her head uses for a closing car, over the caret's horizon.

No closed form of his turning, no catch time, nothing about her street. Her held still is not picked by
either of us and would need the board (it shows a caret for 29 ticks to a runner he never catches).

Known and accepted, both in `probe-fable/officer-analysis.txt`:
- 9 ticks (to 0.45 s) when she runs past him from beside him, all inside his raised hand, so hollow and
  flashing;
- off while a tail chase is more than 5 s from the catch (walking away from 140 and 200 px behind), and
  up once it is within 5 s.

One line from Opus's plan joins it, conceded in my critique: **nothing is counted while she is held at a
door** (`WhereSheIs.is_held_at_a_door()`), since he waits outside a hold and stops her once she is let out
(`EventOfficer._stop_her_if_he_has_reached_her()`). The clear line he also needs is not asked, as the
doubled red caret does not ask it.

## 4. Opus's four build checks

All four are taken. What I found for each, in the source at ba760f89b:

1. **The knife-edge: agreed.**
   - The stop is `EventCatalogue.OFFICER_STOP_EXCITEMENT` (40.0) and amber is `Tuning.EXPECTED_IMPACT_POINTS`
     (40, `METER_MAX` times 0.4), compared with `>=`. Awake, her sensitivity is exactly 1.0
     (`Baby.current_sensitivity()` returns the literal), so the product is exactly 40.0 and the comparison
     holds without a tolerance.
   - The constant's docstring gains one sentence: his amber caret stands only while this is at least the
     amber line, and `tests/test_event_carets.gd` holds it.
   - The test states the relationship (the shipped man, awake, is amber before his stop), not either
     number.
2. **The early returns: agreed, and each has an answer.**
   - `expected_impact_at()` asks `expected_gross_at()` first on every call, as today, so the projection's
     series and its cache are as they are. It then returns the larger of the net (0 where the gross is 0)
     and the catch hook. The hook is asked whatever the gross answered.
   - Out of reach, both still, never within the silent distance: the hook does not depend on them. Those
     three are about his field; the catch test is about his gap. A tail chase can start beyond his field's
     reach (270.3 px) and the closing test alone says when it is within 5 s.
   - Outranked (another source charging in this one's place): the hook answers 0, said in its comment.
     It cannot happen to him. `EventManager._tell_them_where_she_is()` outranks only a row whose field
     counts as one barrier (`FieldSpec.as_one_barrier()`), which is the held-street row and the checkpoint's
     hut, gate and post; he is a copy of the policeman or guardsman giving chase, and neither is one. So no
     test steps it for him; `tests/test_excitement_source.gd` already holds that an outranked source
     projects nothing.
   - `_may_mark()` (for an event: not gone, not leaving, not ambient) still gates it, since
     `caret_strength()` asks it before `expected_impact_at()`, and `caret_strength()` is the only reader of
     `expected_impact_at()` in `src/`. The hook repeats gone and leaving for the three probes that ask the
     net directly.
   - The caret's cache key for an event is his age and where she is (`EventExcitement._caret_key()`); his
     age changes every physics tick, so the hook's other inputs (her velocity, the hold, his stop) are at
     most one tick old, as the net's are today.
   - Where the hook is called from is the builder's call. Inside `expected_impact_at()` (the pick in
     `design-fable.md`) the straight-walk probe's net column and `follow.js` read the caret with no new
     column, and the probe's own figure takes the larger too so its mismatch count stays meaningful. Called
     from `caret_strength()` instead, the net stays bit for bit and the probe needs a caret column. Either
     passes every test named here.
3. **The tutorial rig: agreed, run before and after, expected identical.**
   - The rig's 22 walks (days 1, 5, 8, 11) hold no man out of a car: tall-otter's kept analysis of them
     names the police patrol and no policeman or guardsman on foot, and `tests/tutorial_walk_rig.gd` names
     no heat.
   - A cheaper form of the same check is added: `tests/probes/excitement_fingerprint.gd` before and after,
     every line identical except a stopping man's net and caret, if it prints one.
   - If either differs anywhere else, the build stops and says so.
4. **One man per car: checked, it holds.**
   - A man's catch is a stop only out of a vehicle whose hunt presses (`EventDef.presses_by_its_men()`),
     which is `HuntSpec.pressing()`, used by the patrol car's row alone, and `pressing()` lets out one.
   - The unmarked van lets out one and the night raid two (`HuntSpec.letting_out()`); their catch ends the
     day, `stop_excitement()` is 0 for them, and the hook answers 0.
   - `EventCatalogue.man_out_of()` has one caller in `src/`, `EventsAhead.let_the_officers_out()`.
   - Two patrol cars would give two men, each with his own caret and his own 40; each caret is true of its
     man, so no rule sums them.

## The joint plan, one line per difference from `design-fable.md`

1. Nothing is counted while she is held at a door (from Opus's plan).
2. The hook answers 0 when outranked, and is asked whatever the gross answered (Opus's check 2).
3. `OFFICER_STOP_EXCITEMENT`'s docstring names the caret's dependence; the test holds the relationship
   (check 1).
4. The probe gains Opus's fifteen officer walks and my asleep walk, in place of my six.
5. Measured before and after, besides the officer walks: the tutorial rig's 22 walks and the excitement
   fingerprint, both expected identical outside him (check 3).
6. The record and the pull request carry the four-ground table of point 1 and name the pick "careted
   whenever he is about to stop her" as open to the player's overturn, with the Review-tab line.
7. The peak for every caret is in the record's rejected list with its three figures; no entry is opened.

Everything else is `design-fable.md` as written: the amount is `stop_excitement()` times her sensitivity
with no decay netted (asleep 22, no caret), nothing written into `projected_series()`, hollow and flashing
through the raised hand, off from the stop on, no doubled red caret, no mark over her head, no change to
his hand, his catch or any number.

## Still disagreed

Nothing.
