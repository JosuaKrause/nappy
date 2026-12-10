# Ruling on seed 1001: a "not that way" raised in a junction box

Opus, 2026-12-09, on PR #2076 at 2d683fa18 (the Opus review's finding on seed 1001). Fable signs or writes conditions at the end.

## Ruling

**Not a true lesson, on all nine remaining day-1 walks.** The fix: **the thought "That's loud. Let's not go that way." is said only if the thing's noise, at the top of its beat (`EventInstance.loudest_at()`), is at or under the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`, 6.0 a second) everywhere on the junction box where her route's line turns off the street straight on.** No new number. This is "the rim's reach decides", measured on the box where she turns rather than along the route's line.

## Why it is false (measured, probe-opus/ruling-1001/diag*)

- **All nine remaining walks share one shape, not just the five the review names** (148, 1001, 1099, 1130, 1163, 1196, 1217, 1265, 1288; six distinct maps). She is in a junction box: on every one of them her tile is a box tile, where no street runs along it. On five of them (148, 1099, 1130, 1163, 1217) the route's line only changes side, crossing her own street diagonally (148: from (99.6, 98.6) to (103.0, 104.5)) and going on along it. So "straight on", read from her heading, points across, into the cross street. The thing (cafe tables or a market stall) stands 2.4 to 4.9 tiles past the route's corner, one or two tiles inside the cross street's mouth, beside the corner she lands on.
- **What it does to her when she obeys:** as she rounds that corner on her own route, the thing lands up to **10.2 a second (cafe tables) or 11.9 a second (market stall)** on her, over the decay for about 0.4 to 0.5 s (`EXPONHER`, in the diag2 file). The rim on her 0.2 to 1.3 s later is this: her meter climbing from the very thing she was told to avoid.
- **The cues rule's test fails:** doing what the thought says (keeping to the route) does not keep her out of that thing's noise over the walking decay. And it asks for no move, since her route never went that way. The rim then undoes it.
- **Day 2's crash is the same box-corner shape, and true.** The crash stands 8.5 tiles past the corner, its loudest anywhere on the box is 0.0, and no rim lights. The cross street is loud right across its width (the branch's own test), and the corner she turns at is quiet.

## Candidates measured

| Rule | These nine | Day 2's crash | Verdict |
|---|---|---|---|
| No "not that way" while her tile is in a junction box | gone | **refused on all of seeds 1 to 6** (she stands on box tile (98, 89) at 7.2 s) | rejected |
| The thing beyond the cross street's mouth by a tile count | 2.4 to 4.9 tiles past the corner | 8.5 tiles | separates them, but the count stands in for each row's reach; rejected for the next row, which measures reach itself |
| The thing's loudest along the route's line, or that line widened by half a sidewalk (32 px) | 0.0 on seven walks; 12.0 and 14.0 only on 1001 and 1265 (the band) | 0.0 | misses: the line crosses the box diagonally, away from the corner she walks |
| **The thing's loudest on the junction box where the line turns off** | **12.0 (cafe), 14.0 (stall): all refused** | **0.0: kept** | **picked** |

## Results of the picked rule (line walker, instant reader, middle of her sidewalk)

- **Day 2, 450 walks:** the crash's "not that way" stands on **419, the same seeds as the PR**, none lost and none gained. The nine other day-2 "not that way" walks (cafe tables or a market stall at 10.9 to 11.7 s, seeds 26, 42, 147, 1027, 1051, 1151, 1189, 1219, 1232) go: the same false shape. None stands under 1 s or under 2 s.
- **Day 1, 450 walks:** "not that way" on **0** walks (the PR has 9). Exactly those nine walks change, and only by losing that thought. On 1196 and 1288 the way-to-the-park thought now stands its full 4 s, where the "not that way" cut it off after 1.1 s. Unchanged from the PR: the market stall's "we're fine" 432 (423 standing 3.8 s or more), the dog walker's "cross" 445, frames with two texts 0, and the gate of zero (nothing under 1 s).
- **Not run:** the wall, the curb, the one-second reader, the crossing walker and his walker. The rule only takes a "not that way" away and never adds one.

## What the builder builds

- **Where:** in `SeenThings._case_of()`'s "not that way" branch, after the open-street test (`OpenStreet`). Where the box test fails, the case is NONE (no thought), not another case.
- **The corner:** where the route's line turns off her straight-on way, the end of `straight.until_it_turns_off(way, CrossStreetWatcher.ALONG_COSINE)`. The box is the junction box holding the corner's tile (`CityMap.junction_box_at()` names it). With no corner within the way's ten tiles, the box her own tile stands in is used, and on a street tile with no box the test passes.
- **One reader for the box's rectangle** (designing-classes: a fact derived once). `TutorialRoute._box()` already derives it privately, so the builder makes one public reader on the map and does not write a third copy.
- **Sampling:** the experiment read the box's 36 tiles on a grid of points a quarter tile apart. A cheaper read (the box's point nearest the thing) is allowed only if a run shows the same refusals on the gate seeds.
- **Tests (writing-tests):** a thing whose field reaches the corner's box gets no "not that way", and the same thing beyond reach gets one. The test fails with the box test removed.
- **Docs:** the record drops "true lesson" for 1001 and cites this ruling. `docs/EVENTS.md`'s "What each thought teaches" row for "not that way" adds the condition: the street straight on is loud, and the corner she turns at is not.

## Gates for the builder

1. Day 2's crash "not that way" on at least 419 walks at the middle, the wall and the curb, with both readers. At the middle, the PR's own seeds.
2. Day 1 "not that way": 0 walks at the middle. Any walk where it remains at the wall or the curb is named, with the thing's loudest on the box.
3. The gate of zero: no "not that way" stands under 1 s or under 2 s.
4. Every other count in the PR's description holds as committed (the stall, the dog walker, the man shouting, REACHPEAK, two texts, the stall never first).

## Files

`probe-opus/ruling-1001/`:
- `experiments-ruling-1001.patch`: the switches for the experiment, reverse-applies to 2d683fa18. `EXP_NTW_RULE` takes a comma list of `box`, `mouth`, `reach`, `bandnear`, `bandgrid`, `boxreach`; `EXP_DBG=1` prints `EXPNTW`, `EXPLINE` and `EXPONHER`.
- `diag*`: the diagnostics.
- `box-plain-rule-fired-by-substring-d2-1-6.txt`: the plain box rule taking the crash. It fired through a substring match in the switch, which is fixed in the patch.
- `boxreach-d2-mid-line-*` and `boxreach-d1-mid-line-*`: the 450-walk runs.

## Fable

**Signed, with six conditions. None changes the rule.** Fable, 2026-12-09.

I tallied `boxreach-d2-mid-line-*` and `boxreach-d1-mid-line-*` against the PR's own gate files at 2d683fa18 and read the diagnostics and the patch. They give what the ruling says: day 2's crash on 419 walks, the same seeds; the nine other day-2 walks gone; day 1 on 0 walks, exactly the nine changed and only by losing that thought; none under 2 s; the dog walker's *cross* 445, his *keep away* on the same five seeds, another thought before the stall's on 20. The ruling is right that it is no true lesson: the noise on her is 10.2 or 11.9 a second against a decay of 6.0, not a rim at its floor.

1. **One figure.** The market stall's "we're fine" stands on **430** walks under the rule, as at the PR's head (423 for 3.8 s or more), not 432.
2. **Gate 2 is for all three walkers**, at the middle, the wall and the curb (the PR has the thought on 9 / 9 / 3 walks at the middle and 9 / 11 / 5 at the wall). Gates 1 and 3 run with both readers and on both crossing walkers. Everything in the ruling's "Not run" is the builder's before the merge.
3. **The record says what she gets instead: nothing.** On these eighteen walks (nine a day) no thought names the thing, and it still lands 10.2 or 11.9 a second for 0.4 to 0.5 s on a walker who rounds that corner squarely. A thought for a thing whose noise reaches the box she turns in ("That's loud. Let's keep our distance.") is a new lesson and an entry of its own. Pick: not built here; reported to the orchestrator to file.
4. **The record says what is left of the thought.** On the 900 measured walks only the crash's (419). The test reads the whole box, so it can refuse a true *not that way* where the thing is loud on a part of the box she never walks; that errs to silence and is accepted.
5. **Built as the patch measured**, or the difference is stated: the corner is the route's line's (`_corner_off()` in the patch), and a corner tile that is no box tile is still read as that one tile, where the ruling's text says the test passes. A cheaper sampling stays only if it refuses the same eighteen walks and keeps the same 419.
6. **Two more tests.** The thing that is itself the seal, far past the corner and quiet on the box, keeps the thought with the box test in place. And the mutation "the box test reads the route's line in place of the box" fails, since the line reads 0.0 on seven of the nine.

Nothing goes to the board: no word of the player's is overturned, the thought is only said less.