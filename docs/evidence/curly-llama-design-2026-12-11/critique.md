# curly-llama, a thought where the noise reaches the corner she turns at: the Opus critique

One critique of `design.md` (Fable), under the lighter path's debate rule: the designer revises once and there is no reply round. Everything here was rerun or recounted on 2026-12-11; the commands are at the end.

**Verdict.** *None* holds for the cafe tables (a cafe's tables and chairs out on the sidewalk) and the market stall (a market trestle taking the sidewalk), and the measurements of those two rows reproduce exactly. But the design draws its scope round the line walker. The branch this item exists for, the box test refusing a thing whose noise reaches the junction box her route turns in, also silences the leaf blower (the worker whose blower roars across a whole box) on 40 walks of the two walkers who obey the dog walker's *cross* thought. There it lands up to 29 to 33 points of the baby's excitement meter, and the far-lane reading the design rests on is 7.7 to 19 a second, not 0.0. The pick should be scoped to the two rows, and the leaf blower stated as the open part. Five smaller corrections follow, and the player's fork should be rewritten or not asked at all.

## 1. Are the measurements right

**Rerun.** Main has changed nothing under `src/` or `tests/` since 648fb22c4 (`git log 648fb22c4..main -- src tests project.godot` is empty), and the scratch worktree's diff equals `probes/experiments-curly-llama.patch`. On it, one Godot at a time, I reran:
- `diag` day 1, line walker, seeds 2, 121, 148, 1001, 1093, 1163, 1228, 1265;
- `diag` day 2, seeds 26, 147, 1158, 1232;
- `keepway` day 1, seeds 148, 1163, 1196, 1288;
- `keep` day 1, seeds 2, 17, 121, 148.

On all 20 walks `gate-compare.js` reports the same thoughts at the same seconds as the kept runs, and every CORNER line is the same to the hundredth.

**Recounted from the kept runs, all as the design states:**
- the 19 grazed line walks (10 on day 1, 9 on day 2);
- *keep* speaks on 35 day-1 walks, *keepway* on 9 day-1 and 8 day-2 walks;
- 12 corners where the square beside the thing is the one she enters by, 7 where it is the one she leaves by;
- 166 silent landings on 139 walks (day 1) and 208 on 167 (day 2);
- the leaf blower's 74, 153 and 82 silent landings, of which 24, 48 and 30 are over 10 points.

**"The far lane reads 0.0" holds for the 19 line-walker corners, with three qualifications.**

1. **It is not the game's measure.** The probe's `+16` reading is the walker's own path with each leg moved 16 px away from the thing (`Walk._moved_from()` in the patch). The sorter's test of whether noise reaches her way is different. `SeenThings._case_of()`, in its first branch, reads the thing's top-of-beat noise at `FarSidewalk.farthest_lane_from()`, the middle of the lane of her sidewalk farthest from the thing, and says *keep away* or *cross* when that is over the walking decay (6.0 a second). Nothing prints that reading on these walks. All that is known is that main raises no thought there, so at every look it is at most 6.0. Pick reason 3 should say the true and stronger thing: **the game's own test for "its noise reaches her way" already answers no at this corner.** The probe's moved way reading 0.0 is a confirmation, not the game's measure.
2. **0.0 sits exactly at the edge of the field.** Her route turns 48 px short of the thing, and both rows' fields fall to nothing 64 px from their bodies, so 48 + 16 is the whole reach. A few pixels of placement or body width turn the 0.0 into a small positive number. The design's "what would overturn it" should say the margin is zero, not imply a safe one.
3. **It fails for the walkers who obey the first lesson.** On the crossing walker's and the his-side walker's CORNER lines (`runs/d1-mid-instant-xh-diag-*`), the flagged leaf blower's `+16` reads 18.9 to 19.0 on seeds 40, 49, 65, 93, 136, 1001, 1126, 1132, 1134, 1162, 1198 and 1220, and 16.9 on 1036. It reads 7.7 on a further 19 crossing and his-side walks. That meets the design's own first overturn condition, a thing standing so that the far lane she must pass reads over the decay. And the sentence "0.0 on every walk today" is false of the probe's own runs. One caveat cuts both ways: for these two walkers the lanes are moved from `_path` at the moment of the flag, which may be the route's line and not their own way. On seeds 121, 1078, 1087, 1159 and 1164 the his-side walker takes 32.8 points from a leaf blower whose `+16` reads 0. So the lane readings of these two walkers are unproven either way, and the design should say so before relying on any of them.

**"1.2 or 2.0 points" is the middle of the sidewalk, not the worst.** The probe's own `-18` lane (18 px toward the thing, where a person cutting the corner walks) reads 2.6 to 4.9 points for the cafe tables and 4.0 to 7.2 for the market stall. What the stall really lands on her, before decay, is 4.8 to 5.6. The table has these numbers; the pick and the fork drop them.

**The silent landings are padded.** `silent-grazes.js` counts a landing as silent when no thought named that thing, even when the same row's thought was said about another thing of it on the walk. On day 1 that is the man shouting 35 times (median 31.5 points), the market stall 17 and the leaf blower 8: 60 of the 166. On day 2 it is 3. Counted by the row (no thought of that row on the whole walk), the silent landings are 106 on day 1 and 205 on day 2, 311 in all, not 374. Reason 6's "293 of the other 355 at least as large" leans on the man shouting's 35, which the player was told about. The conclusion survives, since the leaf blower and, on day 2, the ice cream van carry the row-silent landings, but the number should be the row-silent one.

## 2. Is *none* honest

**Against the player's rule (inbox #2066 in velvet-kestrel), yes.** The rule is about which bubbles appear. It asks for no bubble where a cost lands, and *none* says nothing false.

**Against the cues rule on a rim with no thought, yes, though the design never checks it.** The rim, the thin glow traced round a thing while it is charging her meter, is "for the cost being charged right now" (**cues**, "A glow, not a field"). "No text says what a rim means" says the rim stands beside her thought and that the player learns the connection by matching bubble and halo (inbox #2086 in merry-bison). That describes how the rim is learned; it does not require a thought for every rim, and the walk already has some 311 row-silent rims on 900 walks. The two-channel rule (inbox #1976 in dotted-heron) is met too: "this is costing you now" reaches the player as the rim on the thing (a colour and a shape) and the meter climbing (a motion). The revision should say this in a sentence, since the critique was asked whether the rim alone is allowed and the design does not answer it.

**But *none* is honest only for the cafe tables and the market stall.** "No thought at that corner teaches one true lesson" reads as covering everything the box test refuses. The leaf blower is refused by the same test, and on the obeying walkers it is no graze (§4, finding 1).

**"False three times in four" is true of the line walker only.** On the line seeds where *keep away* keyed on the box hears nothing or stays under the decay:
- the his-side walker takes 32.8 points from the same flagged leaf blower on seeds 121, 1078, 1087, 1159 and 1164;
- the crossing walker takes 29.3 from it on seeds 65 and 1001;
- on most of the cafe-tables seeds the his-side walker takes the same 1.16 points as the 19 corners.

Box-keyed *keep away* is still rightly set aside. It goes up about a second before the dog walker's *cross*, the tutorial's first lesson, and pushes it 0.2 to 1.0 s later; it is about a whole box the sorter deliberately does not read as her way; and it is said where the same sentence means something else (§3). The reason should be "true or false by which side she walks, which the sorter cannot know", not "false".

**Teal-gecko cuts both ways.** Pick reason 4 cites the player's note that the tutorial should say ahead of time which obstacles to avoid (inbox #2045 in teal-gecko) as support. On these walks no thought ever names the cafe tables (seed 148: the stall's *fine, far*, the dog walker's *cross*, the man shouting's *keep away*, the way to the park). The rim at the corner is the cafe's only appearance as a cost. The revision should say it read the note and why it does not apply: the cost is too small to be the failure the note means to spare her. It should not cite the note as being on its side.

## 3. The walker's-own-way *keep away*: in scope, and how big

**"Not builder-ready" understates it: it is a second meaning of the sentence, not a missing reader.** The probe's `keepway` asks whether the noise is over the decay anywhere on the line she walks, which is a near-lane test. Everywhere else the game's *keep away* is a far-lane test: said only when even the lane of her sidewalk farthest from the thing is loud. A cafe whose noise reaches only her near lane on a straight street gets no thought at all; olive-yak's audit took *fine, with room* off these two rows (record `olive-yak-velvet-beaver`). A box reader consistent with that, one that speaks when every way through the box, or its far lane, is loud, speaks on none of the 19 by the design's own `+16` readings. Building `keepway` therefore means building the near-lane meaning on purpose, in the same words. That is a design decision, not a step a builder takes. The design's reason 3 already holds the argument, and the "If the pick is overturned" section should open with it.

**"True on 17" is established for the line walker only.** `exp_way` is the probe's `_path`. On the crossing and his-side walkers `keepway` spoke on 9 and 3 walks, and whether that path was their own is unverified (§1).

**Size if built.** A value object for the ways through a junction box (entering edge to leaving edge, by either crosswalk, two lanes), derived once per look and handed to `SeenThings` (**designing-classes**). Beside it:
- a declared answer on `ThoughtSpec`, set on two rows with their `# **Thought**:` comments;
- a branch in `_case_of()`;
- a row in `docs/EVENTS.md`, "What each thought teaches";
- three or more cases in `tests/test_seen_things.gd` and a suite for the new object;
- the gates again: 450 walks × three walkers on day 1 plus 450 on day 2, at three places and with two readers.

That is about one structural step, comparable to olive-yak's "Not that way only where that way is open", for 17 walks at 1 to 2 points. Out of scope for this item unless the player overturns *none*. I agree with the design's pick here.

## 4. The extra findings

**1. The leaf blower: true, the most serious finding, and partly inside the item.** Recounted: 74, 153 and 82 silent landings on the line, crossing and his-side walkers, 24, 48 and 30 of them over 10 points. The 40 walks after the dog walker's *cross* are 25 crossing and 15 his-side, 18 of them over 10 points (13 and 5). Three corrections:
- **The cause is partly sorted already.** All 40 carry `flagged yes`: the box test (`SeenThings._is_quiet_where_her_route_turns()`) refused them, the branch this item is about. On all 40 the dog walker's *cross* holds the bubble anyway. On seed 40 crossing, *cross* stands 5.3 to 9.3 s and the leaf blower is over the decay 6.9 to 9.5 s. The `keep` run adds no leaf-blower thought on seeds 40 or 49. So no corner thought can reach these walks, and the fix lies elsewhere. Either the dog walker's *cross* checks what stands on the far side at the box she crosses into (`_crossing_answers()` reads the far sidewalk abreast of the dog walker only), or the leaf blower is announced before the dog walker.
- **"Up to 28 points" mixes measures.** By the design's own measure (points over the decay at the top of the beat) it is up to 29.3 on the crossing walker and 32.8 on the his-side walker; 27.7 is the landed figure.
- **Check the crossing walker before filing.** On seed 40 the crossing walker also takes 32.5 points from the dog walker it crossed to avoid (over the decay 9.1 to 10.6 s). Either the probe's crossing walker is not what an obeying player does, or the *cross* lesson is false on that walk. Whoever files the entry reads that walker's trail on seed 40 first.

Severity: high. The tutorial's first lesson leads into a cost the size of the walk's biggest lesson, unannounced, on 40 of 900 obeying walks. It deserves an entry of its own, and the curly-llama record should name it as the reason the corner question is the small one.

**2. Day 2 seed 147 not being the shape: true, low severity.** Its CORNER line has the cafe tables at tile (104, 85), flagged 5.2 to 6.8 s, never over the decay on her, no rim. The box test took a true *not that way* about tables she never hears. The ruling accepted that over-refusal ("errs to silence"), and one walk in 450 does not reopen it. The record olive-yak-tawny-walrus says the nine day-2 walks, 147 among them, "get no thought while the noise still lands on her". That is false for 147, and the list omits 1158, which is grazed. Records are history and are not rewritten, so the curly-llama record states the correction. The item's "eighteen" is 17 of the shape, plus 1093 and 1158.

**3. The committed gate runs no longer match main: true, and slightly worse than stated.** Against today's `diag` runs, day 1's line walks show 419 with other thoughts, 31 differing only by 0.1 s, and none identical. Day 2 shows 29 with other thoughts, 411 differing by 0.1 s and 10 identical. The causes: the man shouting's "pass between the bursts" case is gone (recount: 415 walks then, 0 now), and most thoughts end 0.1 s off. Consequences:
- **One of olive-yak's gates reads as failing on main with no real change.** The market stall's "we're fine" standing 3.8 s or more (limit 407 in the record) reads 325 today, because 98 walks stand 3.7 s instead of 3.8. The day-2 crash gate still holds: 419 walks, none under 2 s.
- **The evidence cannot be rerun as written.** The README's recipe names `tests/probes/dotted_hare_glow_cross.gd`, which #2094 removed (the probe is now `walk_thoughts_by_seed.gd`), and it names no commit for the `ruling-1001` runs. They are of 62897a18c (#2076), by git log.

Is olive-yak's evidence stale? As evidence of its own step, no: it describes the commit it ran on, which is what a record's evidence does. As a baseline for anything today, yes, and the curly-llama item itself tells the design to count against those 54 runs. The design was right not to. Severity: none for this pick, medium for process. The curly-llama record should say its own runs are of 648fb22c4 and olive-yak's of 62897a18c. Whether to fix olive-yak's README and the 3.8 s threshold is the orchestrator's call.

## 5. The fork for the player

**It should probably not be asked.** CLAUDE.md says an open point the player's recorded words already answer is stated as a reading, not put back to them. The note on bubbles (inbox #2066 in velvet-kestrel) and the one against showering the player with alerts (inbox #2040 in dappled-hawk) answer it. The pick builds nothing and drops nothing the player asked for. Under **playtest-feedback** (inbox #1831 in dotted-raven), such a pick goes into the record named open to overturn. If the orchestrator does ask, the message as written does not carry what the player needs:
- **"1 to 2 points of 100 at worst" is not the worst.** Say "about 1 to 2 points walking the middle of the sidewalk, up to about 7 cutting the corner close".
- **"Her meter" is the baby's excitement meter.** Name it the way the player knows it.
- **The *keep away* option omits what she would think, and when.** Give the sentence ("That cafe is noisy. I'd better keep away.") and say it goes up about 1.3 s before she rounds the corner.
- **The strongest reason is missing.** Everywhere else in the game, *keep away* means even the far side of her sidewalk is loud. Here it would mean one lane of a corner that a step aside avoids completely. The player cannot weigh the option without that.
- **"It is true" is true only for a walker on the middle of the sidewalk or nearer the thing.** For one on the far lane or the other crosswalk it is false. Say so.
- **Name the larger gap the teal-gecko collision points at:** the leaf blower at the first junction, up to about 30 points just after the dog walker's *cross* thought, with no thought. That is the question the player may want to answer instead.

## What the revision changes

1. Scope the pick to the cafe tables and the market stall, and state the leaf blower at the first box as the open part of the same refused branch, handed to an entry of its own.
2. Reason 3: the game's own far-lane test already declines at the corner (at most 6.0 at every look); the probe's moved way reads 0.0, at the very edge of the 64 px reach.
3. "What would overturn it": "0.0 on every walk today" holds for the line walker only. The crossing and his-side walkers read 7.7 to 19 on the flagged leaf blower, with the caveat on how their lanes are drawn.
4. "False three times in four" becomes "true or false by which side she walks".
5. The silent landings counted by the row: 311, not 374.
6. The cues and two-channel check on a rim with no thought, in a sentence.
7. Finding 1: 29.3 and 32.8 points, the box-test flag as part of the cause, the seed-40 caveat. Finding 2: the tawny-walrus sentence it corrects. Finding 3: the stall gate's 325 on main, the removed probe, and both commits.
8. The fork: a reading in the record, or the message rewritten as in §5.

## How this was checked

From `probes/`:
- `node corner-count.js corners` on the line, `xh` and `/tmp` runs;
- `node gate-compare.js` for keep, keepway (both days), the samples against the kept runs, and `docs/evidence/olive-yak-not-that-way-open-2026-12-09/gates/ruling-1001/d{1,2}-mid-instant-line-*` against the `diag` runs;
- `node silent-grazes.js` on day 1 LINE, CROSSING and HIS and day 2 LINE;
- `node <evidence>/recount.js` days 1 and 2 on both sets of runs.

The Godot sample was run as `EXP_CORNER=<variant> WALK_DAY=<d> WALK_MODES=LINE WALK_SEEDS=<list> tools/test.sh probes/walk_thoughts_by_seed.gd` in `.claude/worktrees/curly-llama`, output under `/tmp/cl-critic/`, one Godot at a time. No file in the repository was changed.
