# Round 1, Opus (policeman-warning, gentle-tapir)

Read whole: `critique-of-opus-by-fable.md` and `probe-fable/peak-analysis.txt` (the four grounds
and the bars of 0, 30 and 60, the nine walks and three standing). Figures below are from that file,
Fable's `officer-analysis.txt`, and my `probe-opus/`.

Fable is right on every point of its critique I can check:
- my design's arithmetic gives 3 of 9, not 8, when built as written;
- the prototype's sum keeps carets on things she is already inside (53 flock ticks, 45 wreck ticks);
- pure pursuit is a course model, and 56.9 is the missing stop, not a course error;
- a runner coming at him is stopped.
I made those withdrawals in my critique already.

## 1. The real fork: careted whenever he is about to stop her (A), or only where she nets 40 (B)

**What each does, the nine walks, awake.** A is the stop counted whole against the closing test (Fable).
B is a net reaching 40: my peak as prototyped, then as designed.

| Ground (her decay a second) | The bar's rise over his stop | Top rim from a calm bar; walks at 40 | A: amber before the stop | A: rim then under 30, calm bar / bar of 30 | B as prototyped (keeps carets on things she is inside) | B as designed |
|---|---|---|---|---|---|---|
| main road (0.12) | +41.1 to +41.4 | 46.4 to 82.3; 9 | 9 | 0 / 0 | 9 | 9 |
| ordinary street (6) | +35.3 to +35.6 | 37.4 to 59.4; 7 | 9 | 0 / 0 | 8 | 3 (full-red rims with no caret: 5 of 7) |
| precinct (9) | +32.5 to +32.9 | 34.1 to 48.4; 4 | 9 | 0 / 3 (27.7, 27.9, 28.8) | 3 (1 full-red rim with no caret) | 0 (4 full-red rims, no caret) |
| calm ground (12) | +29.9 to +30.3 | 30.8 to 37.6; 0 | 9 | 0 / 9 (21.5 to 27.5) | 0 | 0 |

Asleep (her sensitivity 0.55), A reads 22 and shows no caret, and the rim tops at 22.2. B is the same.

**Neither reads PLAYTEST-115 7 cleanly.** The words: the caret is the net gain she very likely gets if
she keeps doing what she does, and the halo, once she does, roughly matches it.

- **B under-warns.** The caret's forward window cannot honestly reach 40 before a stop on an ordinary
  street.
  - Even the landing that really happened, read forward, reaches 40 first in only 3 of 9
    (`probe-opus/perfect-forward.txt`).
  - The rim gets to 40 by adding the approach that has already landed, and counting what a thing
    already landed in its caret is what the record tall-otter sends to the board first.
  - So B, built honestly, leaves the entry's own case (a full-red rim with no caret before it) standing
    in 5 of the 7 street walks.
- **A over-reads.** On ground that gives back fast, from a bar that is not calm, the halo after an amber
  caret reads 21.5 to 28.8, not "roughly" 40.
  - It does so on calm ground (9 of 9 from a bar of 30) and in a precinct (3 of 9).
  - The bar itself still jumps about 30 there in one second.

**Pick: A**, with its limit written in the record and in the cues skill's "Proposed, not asked for".
- **B does not deliver the entry.** The entry was filed because a stop that turns the rim full red
  comes with no caret. B leaves that true on the ordinary street, the ground the entry measured.
- **The two errors are not equal.** A misses no stop. Where it over-reads, the hit is still the
  biggest she takes on that ground in one second (a 30-point jump of the bar). A caret over a 30-point
  hit says something true at the wrong size; a 40-point hit with no caret says nothing at all.
- **The limit is narrow.**
  - From a calm bar, A is followed by a rim of 30 or more on every ground (0 under 30 on all four).
  - The over-read needs fast ground and a raised bar together.
  - It never happens asleep: the caret scales with her sensitivity as the rim does.

**The board.** Building A does not have to wait for the player. It is a reading of PLAYTEST-115 7, not an
overturn of it. CLAUDE.md says such a reading is stated, not asked, so it goes on the board as a
statement the player can overturn:

> The policeman a patrol car lets out now carries the amber caret, the hollow chevron over him while his
> hand is up and the filled one while he runs at her, from the moment he is about to stop her. His stop
> lands 40 points on her in one second. How much stays on the bar depends on the ground: 41 on a main
> road, 35 on an ordinary street, 33 in a precinct, 30 on calm ground. So on calm ground, from a bar
> already at 30, the halo after his caret reads 21 to 28, less than the caret promised.
> The alternative is a caret only where what she nets reaches the amber line. With it, on an ordinary
> street most of his stops (5 of the 7 that turn the halo full red) come with no caret, as now.
> We picked the caret whenever he is about to stop her. Say if the caret should only show the full
> amount.

If the coordinator reads A's calm-ground over-read as against "roughly matches" rather than a reading
of it, the same text becomes the question instead, with A as the pick. The build still goes ahead with
A, since nothing else delivers the entry.

## 2. The peak for every caret: its own entry, not built here

**Agree.** It has no agreed arithmetic:
- raw arrival keeps carets on things she is already inside;
- arrival above what lands now gives 3 of 9;
- the two-source frame and the tutorial rig are not measured.

Nothing but this man needs it. It may be filed as the planners' proposal with those three questions
open, or not at all. **My pick: file it**, since it is the general answer to "a short sharp hit reads low
on a forward window", and the next row with a spike meets the same fault.

## 3. The catch test: the gap closing at the present rate (the mark's), no pure pursuit

**Agree:** the gap to his catch (26 px) shuts within 5 s at the rate it closes now.
- No board, and no course model.
- **No stop is projected while she is held at a door** (`WhereSheIs.is_held_at_a_door()`; Fable adopted
  it). The test then needs no "as fast as him" clause: running at him closes fast and he does stop her;
  running straight away does not close.
- **Its one false caret is acceptable:** 9 ticks to 0.45 s when she runs past him from beside him, all
  inside his raised hand, while the caret is hollow.

## 4. My four build checks: kept, with three added

1. **The knife-edge.** Amber needs the whole stop times her sensitivity at or over
   `Tuning.EXPECTED_IMPACT_POINTS`, and today both are 40.
   - `EventCatalogue.OFFICER_STOP_EXCITEMENT`'s docstring says the caret depends on it.
   - Fable's test 1 holds the relationship, not the setting.
2. **The early returns.** With `expected_impact_at()`'s zero-gross return gone, the catch hook states and
   tests its own answer in each of these cases:
   - outranked (another source charging in his place);
   - out of reach;
   - never within his silent distance;
   - `_may_mark()`.
3. **The tutorial rig's 22 walks** (days 1, 5, 8, 11, finished events retired), before and after.
   Expected identical; if a patrol car lets a man out there, list his caret, stop and rim.
4. **One man who stops her per car.** Check `man_out_of()`'s callers; the hunting raid's men end the
   day and are not this rule's.
5. **Added: her sensitivity scales the whole stop.** No caret asleep, as measured.
6. **Added: the probe walks the four grounds and the bars of 0 and 30** (Fable's
   `gentle_tapir_peak.gd` set), beside the fifteen extra officer walks and the asleep walk.
   - The before and after table is the one in section 1, A's columns.
   - "A: rim then under 30" is reported, not gated: it is the stated limit.
7. **Added: the record states the limit and its reopen line.** The rule is reopened if the player
   reports his caret over a stop that "did little", or the board statement is overturned. Then B,
   or counting what already landed (the record tall-otter's board item), is the way back.

## Still disagreed

