# The joint plan: tall-otter, the caret's projection geometry

For a builder; the Opus planner reviews the build against this file. It is the one plan of the two
planners (their round-1 files, critiques and probes are beside it in `/Users/krause/workspace/nappy-claude/.claude/briefs/designs/caret-geometry/`). Where this file and
those differ, this file holds.

**The things named here.** The **amber caret** is the mark over a thing projected to net her 40
points on the baby's excitement bar (`Tuning.EXPECTED_IMPACT_POINTS`) over the next 5 s
(`Tuning.EXPECTED_IMPACT_HORIZON`) if she keeps doing what she is doing (PLAYTEST-115 7). The
**doubled red caret** is the mark over a thing whose own course reaches the reach that ends the day
(`ExcitementSource.will_be_lethal()`); it is asked before the amber one. The **rim** is the glow
round a thing, colored by what it netted over the last 5 s, full red at 40. A thing's **ledger** is
`ExcitementSource.landed()`, what it landed on her in the last 5 s.

## 1. The decision

**No course model is built and nothing under `src/` changes.** The entry said the caret reads low
on things that turn toward her or stay with her because it projects on a straight line. Measured,
the disagreement between the caret and the rim comes from two things in the measuring rig: its
route turns inside the caret's 5 s, and it never retires a finished thing, so that thing's ledger
never drains. The build corrects the documents that state the old finding, fixes the probes, puts
the straight-walk probe in the tree, walks one more man on it, and closes the entry with a record.

Nothing here overturns the player's words, so nothing goes to the board and no review item is
filed. Do not build any of: a course model, a projection of her along her street or route, a caret
that counts what a thing already lands, a played walk or a review item for the wreck's caret.

**If a number you measure differs from one this plan states, stop and report it. Do not adjust the
plan's number, and do not change code to make it match.**

## 2. Order of work

1. Probe output "before" runs (section 3), before any edit.
2. The probe fixes (section 3) and their output check.
3. The straight-walk probe with the policeman's walk (section 4); run it; read the result.
4. The evidence folder (section 5).
5. The documents (section 6), then the queue move and, if section 4 says so, the new entry (section 7).
6. The checks (section 8). One commit, one pull request, as **committing** says.

The hook names the skills each path needs (`tests/**`: verify, writing-tests, godot;
`docs/evidence/**`: verify, session-captures; `docs/todo/**`: playtest-feedback;
`docs/decisions/**`: committing). Read each whole when it is named. Run Godot as your brief says
(one at a time).

## 3. The probe fixes

**The fault.** The game's tick (`EventManager._tick_the_events()`) runs
`EventManager.step_the_repeats(delta)` first: it retires every finished instance
(`EventStreaming.retire_finished()`) and brings back what repeats. Three probes tick the events by
hand with `step_what_is_ahead()` and `step_the_encounters()` only, and then net each rim from
`landed()` summed over every source. A finished instance's clock has stopped, so its ledger stays at
its last value: it sits in the total the decay is shared over and raises every live rim.

**3a. `tests/probes/curly_puffin_sight.gd`: the line goes in, whatever the output check shows.**
In `Walk`'s tick, directly before `_events.step_what_is_ahead(CurlyPuffinSight.STEP)`:

```gdscript
		# As the game's tick does first (`EventManager._tick_the_events()`): the finished are retired and
		# what repeats comes back, so no finished thing's ledger stays in the total a rim's net is shared over.
		_events.step_the_repeats(CurlyPuffinSight.STEP)
```

Its header gains one sentence saying the tick runs `step_the_repeats()` first, as the game's does,
and why (the comment's reason).

**3b. `tests/probes/sunny_tapir_sight_two.gd` and `tests/probes/dotted_hare_glow_cross.gd`: the
same line only where the output check allows.** Each has the same two calls in its own tick and
nets rims the same way. Add the line (with that probe's own `STEP` constant) only if the probe's
output is the same with it as without it. If the output differs, take the line back out of that
probe, leave the probe as it is, and name it in the record and in your report.

Then run `rg -n "step_the_encounters" tests/probes` and, for any other probe that also reads
`landed()` and never calls `step_the_repeats()` or `retire_finished()`, name it in your report. Do
not edit it.

**The output check, per probe.** Before any edit run the probe twice
(`tools/test.sh probes/<file>.gd > <scratch>/<probe>-before-1.txt 2>&1`, and `-before-2`) and diff
the two: the lines that differ between two runs of the same code (instance ids, timings) are noise;
note the pattern. After the edit run it once (`-after.txt`) and diff against `-before-1` ignoring
that noise. Keep the three diffs' verdicts (and, where lines differ, the differing lines) for the
evidence folder and the record.

**What the planners measured**, for comparison: with the retirement step, on `curly_puffin_sight`'s
walks with the crowd, day 1 is the same on every tick (six seeds), and the caret's net is the same
on every tick of days 5, 8 and 11; only rims on days 5, 8 and 11 move, downward. The unpatched
probe walks days 1 and 2, so its output is expected not to change. If it does, keep the line in
`curly_puffin_sight.gd` anyway (3a) and say in the record which printed figures moved.

**3c. `tests/tutorial_walk_rig.gd`: one header sentence, no code.** After "No crowd and no meter:
what is walked is what the director sends and where she meets it." add, in substance: *It does not
retire the finished (`EventManager.step_the_repeats()`), which changes nothing it reports; a probe
that reads a source's ledger (`ExcitementSource.landed()`) on a walk stepped this way runs that step
first in its own tick, as the game's tick does.*

## 4. The straight-walk probe, `tests/probes/tall_otter_follow.gd`

Start from `/Users/krause/workspace/nappy-claude/.claude/briefs/designs/caret-geometry/probe-fable/tall_otter_follow.gd.txt` (copy it to that path, unchanged, and run it
once first: section 8 gives what it prints). Then three changes.

**4a. It reads the caret from the source, as the game draws it.** In `_walk()`, after the loop that
sums `whole` and `given_back` from `source.projected_series()`, tell the source the horizon and read
the caret back, in the halo's order (gross asked, series read, horizon told, caret asked):

```gdscript
		source.set_expected_horizon(whole, given_back)
		var net := source.expected_impact_at(her)
```

Keep the probe's own figure beside it as a check and count the ticks where the two differ by more
than 0.05 (`ExcitementSource.net_landed(gross, whole, given_back)` against `net`); after all walks
print one line, `ZFCHECK|mismatches|<count>`. **Expected: 0.** The `ZF` line keeps its columns and
their order (the reader `follow.js` depends on them); the net it prints is the source's.

**4b. Its header states its limits:** open ground with no walls and no crowd, one thing at a time,
a calm bar at the start, walking pace only, and the bar stepped by a copy of `Baby`'s rule (walking
decay, awake) because one source needs no world.

**4c. The policeman a patrol car lets out is walked.** He is the one pursuer whose catch does not
end the day, so he never carries the doubled red caret: when he reaches her he stops her and his
field lands 40 points (`EventCatalogue.OFFICER_STOP_EXCITEMENT`) over 1 s
(`Tuning.OFFICER_STOP_SECONDS`). The question: **is any caret up over him before his rim reads 40?**

- His row: `Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(8))` (the
  policeman, whose catch is a stop). Assert nothing; if `ends_the_day()` is true for it, stop and
  report.
- He is set up directly, with no car (a car that lets a man out needs the manager), on open ground,
  with no warm-up: he exists from the walk's first tick, stands with his hand raised for 1 s
  (`Tuning.WARNING_ALONE_MAX`), then chases. She walks straight on at `Tuning.WALK_SPEED` from the
  origin along +x for 16 s. Nine walks: he starts `ahead` of her along her line by 0, 80 or 160 px
  and `side` of it by 48, 96 or 144 px (a patrol car lets him out once she is within 150 px,
  `EventDef.HEAT_INVESTIGATE_WITHIN`). Tags `officer|ahead<a>|side<s>`.
- The probe moves her as it does in every walk. Read `EventOfficer.stand_with_her()` and
  `EventOfficer._stop_her_if_he_has_reached_her()` first: if the game holds her in place through a
  stop, the probe holds her the same way and tells `set_her_motion()` a zero velocity for those
  ticks; if it does not, she keeps walking. Say which in the header.
- The phase column gains `s` on ticks where `instance.has_stopped_her()`, and the walk does not end
  when he stops her (he is not lethal; `is_lethal_at()` stays false).
- `follow.js` needs no change for the summary (`node follow.js <raw> --walks officer` lists his
  walks: top rim and when, first amber, first red, when the rim reaches 30 and 40).

**Reading his result.** He must stop her in at least three of the nine walks (a phase with `s`); if
he does not, widen nothing, report. In the walks where his rim reaches 40:

- **(A) No caret is up before it in any of them** (no tick with a net of 40 or more and no
  `will_be_lethal` tick before the first tick at a rim of 40): the build files an entry (section 7)
  and the record and the cues reference say so. This does not block closing tall-otter.
- **(B) A caret is up before it in every one:** no entry; the record states the lead in seconds.
- **Mixed:** treat as (A) and give the per-walk list in the record.

Also record, for each walk, how long before the stop his raised hand was up: his warning is his
raised hand and the mark over her head, which he keeps (`EventCatalogue.man_out_of()`'s doc).

## 5. The evidence folder, `docs/evidence/tall-otter-caret-geometry-<the build's date>/`

As **verify**'s evidence reference says: compact, a README with the claim, the limits, the
revisions and the commands. Copy in, from `/Users/krause/workspace/nappy-claude/.claude/briefs/designs/caret-geometry/`:

| File | What it is |
|---|---|
| `plan.md` as `plan-final.md`; `design-fable.md`, `plan-opus.md`, `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md` | The plan and the planners' working (working, not instructions). |
| `probe-opus/analysis.txt`, `analyze-geo.js`, `probe-geo.patch.txt` into `probe-opus/` | The decomposition: each thing's projected landing with her real course, its real course and rate, or both put in. |
| `probe-fable/probe-geometry.patch.txt`, `geometry.js`, `geometry-retired.txt`, `geometry-not-retired.txt`, `ghost-compare.js`, `ghost-compare.txt`, `lilac-hare-analyzer-retired-vs-not.txt` into `probe-fable/` | The same 22 walks with the finished kept and retired. |
| `probe-fable/follow.js` into `built/` | The straight-walk probe's reader. |

Write into `built/`: `follow-summary.txt` (`node follow.js <raw>`) and `follow-walks.txt` (the
`--walks` listing for yeller, loosedog, dog, flock, wreck, patrol, officer) from **your** run of the
final probe with `ZZ_PATROL=1`; the `ZFCHECK` line; and `probe-output-check.txt` with section 3's
three verdicts. **Not kept:** raw lines (the `.gz` files, the `zg-day*.txt` files, your scratch).

The README: **Claim** (the decision's first paragraph in two sentences). **Limits**: the 22 walks
are the tutorial rig's route on days 1, 5, 8 and 11 with the crowd, seeds 4400, 5152, 71717, 4431,
5165 and 71808 (day 11 has no path on 5152 and 71808); the straight rig's limits (4b); the
policeman is set up without his car; the planners' patches apply to `tests/probes/curly_puffin_sight.gd`
at `15a22b8159487f07b681294f9c00cef7e203adb6` and were never committed. **Revisions and commands**:
the planners' runs at that revision (the commands are in `/Users/krause/workspace/nappy-claude/.claude/briefs/designs/caret-geometry/probe-fable/README.md` and section 2
of `plan-opus.md`), yours at the build's head.

## 6. The documents

**6a. `.claude/skills/cues/references/halo-and-projection.md`.** Replace the last bullet of "The
amber caret moves her too" ("**What it does not fix is the projection's geometry.** ...") with these
two (no figures: a skill states the rule, the record holds the numbers):

> - **She is projected straight on, because the caret is what she gets if she keeps doing what she
>   is doing** (PLAYTEST-115 7), and each thing along a straight line at its present velocity. Where
>   she turns, the rim then reports a walk the caret was not asked about: a wreck down the street she
>   turns out of reads high, a flock or the man shouting round the corner she turns into reads low,
>   and each cue says a true thing. Her turns are nearly all of the disagreement between the two;
>   the things' own courses are a few points, and a pursuer whose catch ends the day carries the
>   doubled red caret before any amber one. The projected rate reads a little high for a thing still
>   warning and for a flock whose burst fades inside the horizon, on the careful side.
> - **The agreement of the caret and the rim is measured only where she keeps her line**
>   (`tools/test.sh probes/tall_otter_follow.gd`), and **a rig that reads a thing's ledger
>   (`ExcitementSource.landed()`) retires the finished first, as the game's tick does**
>   (`EventManager.step_the_repeats()`): a finished thing's clock has stopped, so its ledger never
>   drains, it reads as a rim from anywhere, and it sits in the total the decay is shared over, which
>   raises every other rim.

Under result (A) of section 4 the first bullet gains: "The policeman a patrol car lets out carries
neither caret before his stop, which is not in any projection of his field." Then
`rg -n "straight line|turns toward her|stays with her" .claude/skills CLAUDE.md docs/*.md` and
correct any other current sentence that states the old finding (records and evidence are not
current documents; leave them).

**6b. The record, `docs/decisions/2026-12-07-tall-otter.md`** (the entry's name; **committing** and
`docs/DECISIONS.md` say what a record owes). Heading:
`# tall-otter — The caret's projection stays a straight line · <the build's date>`. It holds, in
this order, with these figures:

1. **The player's words:** the caret is the net gain she very likely gets if she keeps doing what
   she is doing, and the halo, once she does, roughly matches it (PLAYTEST-115 7). Nothing else of
   the player's is cited.
2. **What the entry said, and that the planners proposed it:** the caret reads 10 to 40 low on
   things that turn toward her or stay with her and 35 to 51 high on the wreck, and 5 of 8 full-red
   rims had no caret first.
3. **Her turns, not the things' courses** (the Opus planner's decomposition; mean absolute
   difference between the projected landing and what landed, points over 5 s, before the decay,
   ticks before the thing is on her):

   | Row | Ticks | As built | Her real course | Its real course and rate | Both real |
   |---|---|---|---|---|---|
   | car accident | 390 | 58.9 | 0.0 | 58.9 | 0.0 |
   | loudspeaker | 266 | 25.7 | 0.9 | 27.3 | 2.0 |
   | leaf blower | 615 | 17.0 | 1.5 | 16.8 | 1.3 |
   | pigeon flock | 482 | 24.8 | 8.0 | 24.7 | 5.8 |
   | man shouting | 2004 | 11.5 | 6.1 | 10.7 | 3.0 |
   | charging dog | 131 | 13.1 | 1.9 | 12.3 | 1.1 |
   | police patrol | 56 | 10.9 | 7.1 | 9.8 | 4.8 |
   | loose dog | 85 | 10.9 | 9.2 | 5.7 | 5.8 |
   | cat dash | 67 | 10.8 | 7.4 | 2.9 | 0.1 |

   Five seconds of walking is 460 px against a block's 256; her real course is within 16 px of her
   straight line on 1,491 of 13,553 measured lines. Where it is, the man shouting reads 6.2 as built
   against 4.4 with his course and the loose dog 8.4 against 6.5. These figures read no ledger and
   no rim, so the fault below does not touch them.
4. **The rig kept the finished** (section 3's fault, in the record's own words), and the same 22
   walks both ways:

   | | finished kept | retired as the game does |
   |---|---|---|
   | thing-ticks with a rim of 5 or more from a thing that landed nothing in the last 5 s | 4470 (none on day 1) | 0 |
   | thing-ticks at a full-red rim | 470 (293 from finished things) | 139 |
   | things whose rim reaches full red; of them with no amber caret first | 8; 5 | 5; 2 |
   | things that go amber on days 1, 5, 8, 11; amber ticks on days 5, 8, 11 | 0, 11, 13, 1; 164, 206, 22 | the same |
   | the caret's net on every tick where a thing lands | | identical |
   | day 1, every figure | | identical |
   | a live rim on days 5, 8, 11 | higher by 1.3, 2.2, 2.3 on average, by up to 20.2 | |

   The 5 are all pigeon flocks; 3 had the amber caret 3.4 to 4.5 s before full red; in the other 2
   she turned toward the flock inside its 150 px notice radius, 183 and 191 px off her line of 5 s
   before. The 25 things that go amber are 19 wrecks, 3 flocks, 2 leaf blowers and 1 loudspeaker.
5. **Where she keeps her line** (the straight-walk probe; take the figures from **your**
   `follow-summary.txt`, which section 8 expects to equal these): the table of section 8 with the
   policeman's row added, the sentence "for the rows walked, no rim reaches full red without a caret
   before it and no amber caret is followed by a rim under 30" with the policeman named as the
   exception under result (A), and the rig's limits.
6. **The wreck's caret is kept and nobody is asked:** walked into, it is amber 5.2 s before the
   rim is full red, top net 66.6 against a top rim of 66.0; on the route all 19 wreck carets are
   followed by nothing landing because the route turns off the sealed street. The player's words
   answer whether it should show (PLAYTEST-115 7), so it is not put back to them; it reopens if the
   player says that mark was noise.
7. **What this corrects in earlier records**, which are not rewritten:
   - lilac-hare, the caret reads what will land from a calm bar: its claim stands (the caret's net
     and day 1 are untouched). "5 of the 8" is 2 of 5; "the 470 full-red thing-ticks" are 139 and
     its sentence about them still holds; the signed difference to the rim 5 s on for a thing not
     yet on her, days 5, 8, 11, kept then retired: all things -7.2, -8.7, -11.8 then +17.2, +15.7,
     +9.1; the loose dog -23.7, -19.9, -10.7 then +0.7, +11.7, +6.9; the pigeon flock -16.8, -27.9,
     -32.0 then +4.1, +4.5, +23.0; the man shouting -2.5, -3.0, -9.8 then -0.5, +0.7, -4.5; the
     wreck unchanged at +48.5, +44.8, +51.3. Top rims on day 8: the charging dog 39.9 is 29.5, the
     patrol car 29.3 is 26.9. Its busy-day comparison of the built rule with the one before was not
     recomputed.
   - bouncy-walrus, a rim shows the noise that landed: its claim, its day-1 figures, its stills and
     the calm-bar flock passes (57.3 and 42.2) hold; the day-8 rim nets of its summary can read high
     (the same two top rims), and its day-8 share of "21 pairs before and 46 after" was not
     recomputed; day 2 and the bare walks were not re-run.
   - the rim figures of the four other evidence folders of 6d: stated with section 3's verdict for
     their probe, and not re-measured.
8. **The projected rate reads high, on the careful side, and is not an entry:** the projection
   undoes a warning's or a quiet wait's damping for the whole horizon
   (`EventInstance.caret_intensity_over_horizon()`, on purpose: without it a thing ridden at her
   through its warning reads at 15%). Both real against both real at the rate it really had, signed:
   the dog walker 6.4 against 0.6, the pigeon flock 5.7 against 0.9, the police patrol 4.8 against
   0.3. On the straight rig the flock's projected landing is over what landed by 10.3, 13.5, 15.4
   and 7.6 at 0, 30, 60 and 100 px off its middle; the nearest it comes to a caret nothing follows
   is 30 px off (caret 48.9, rim 37.0). It reopens if the straight-walk probe shows an amber caret
   followed by a rim under 30, or the player reports a caret nothing followed.
9. **The policeman:** your result, (A) or (B), with the per-walk figures and, under (A), the new
   entry's name and title.
10. **Rejected, and what reopens it.** A course model for the things (it moves none of the 2
    uncareted full-red rims, and every pursuer whose catch ends the day shows the doubled red caret
    first: the waiting charging dog's is up 1.75 to 3.75 s before it catches her); folding the man
    shouting's turn-around into his course (a mean-zero error of 8.2 that changes no caret: his rim
    tops at 31.3 in 136 walks); a suite test for the flock (it would hold the row's balance
    numbers); smoothing her told velocity (the staircase is the rig's route follower). Reopened if
    the player reports a thing that followed her while she walked straight on and came with no
    caret, or the straight-walk probe shows a row's course error over 10 points mean; then the
    decomposition on a generated city is the instrument.
11. **Would go to the board before anyone designs it** (neither is picked): projecting her along
    her street or route, and counting what a thing already lands in its caret.
12. **The probes:** section 3's edits and verdicts, and the evidence folder's path.

**6c. One pointing sentence in each of two records.**
`docs/decisions/2026-12-07-lilac-hare.md`: at the end of the paragraph that begins "The larger
disagreement between the caret and the rim is the projection's geometry", add: *The record
tall-otter measured these walks again with the finished things retired as the game's tick retires
them: the rim figures of this paragraph and of the busy days above came from a probe that kept
them, and that record states what they are.* `docs/decisions/2026-12-07-bouncy-walrus.md`: at the
end of the paragraph that gives "21 reached half strength before the fix and 46 after", add: *The
probe behind the day-8 figures kept finished things in the world, which can only raise a live
rim's net; the record tall-otter says which figures that touches.*

**6d. One limit line in each of six evidence READMEs**, appended to the README's limits (or as its
last paragraph where it has no limits sentence), opening "**Limit, found by the record
tall-otter:**":

| README under `docs/evidence/` | The line says |
|---|---|
| `lilac-hare-caret-plans-2026-12-07/` | The probe kept finished things in the world where the game's tick retires them, so the rim columns of days 5, 8 and 11 read high and count finished things as lit; the caret's figures and day 1 are unaffected. |
| `bouncy-walrus-halo-rim-2026-12-07/` | The same cause; day 8's rim nets can read high, never low; day 1, the stills and the claim are unaffected; day 2 and the bare walks were not re-run. |
| `curly-puffin-sight-and-beat-2026-12-06/`, `sunny-tapir-sight-two-2026-12-07/`, `sunny-tapir-glow-plans-2026-12-07/`, `dotted-hare-glow-cross-plans-2026-12-07/` | The same cause, then section 3's verdict for the probe that folder's figures came from: either "the probe's output is the same with the finished retired, checked <date>" or "a rim's strength here can read high, never low; not re-measured". |

Three more READMEs name these probes (`sunny-tapir-dog-walker-earlier-2026-12-07/`,
`sunny-tapir-glow-line-2026-12-07/`, `lilac-hare-caret-plans-2026-12-07/probe-fable/`): they report
sight, stills or the caret, not a rim's net from a probe, and get no line. If you find one of them
does report such a figure, report it; do not edit it.

## 7. The queue

- **tall-otter leaves the queue** in the same commit as its record: delete
  `docs/todo/2026-12-07-tall-otter/` (its README and two items). Before deleting,
  `rg -n "tall-otter" --glob '!docs/decisions/**' --glob '!docs/evidence/**'` and fix any link or
  `after:` line that pointed at the folder.
- **Only under result (A) of section 4: one new entry**, as **playtest-feedback** and
  `docs/TODO.md` say: `tools/new-name.sh todo "The policeman's stop lands with no caret before it"`
  (band `later`). Its README says: where it comes from (this build's walk, with its figures); the
  words it rests on (PLAYTEST-115 7, read as: a caret before a rim that goes full red); the fact
  (his stop is 40 points in 1 s from `EventInstance.current_intensity()` once
  `has_stopped_her()`, which no projection of his field contains, and his catch does not end the
  day, so he has no doubled red caret); that he does warn (his raised hand for 1 s and the mark over
  her head); **proposed by the planners, not asked for by the player**, the plainer alternative
  being to leave it; that it is not a course model and needs a design by two planners before a
  build. One item file beside it, named by what it does.

## 8. The numbers the build checks

| Check | Expected |
|---|---|
| `tools/test.sh probes/tall_otter_follow.gd` before 4a to 4c, read by `node follow.js` | the table below, to the tenth |
| the same after 4a, with `ZZ_PATROL=1` | the same table; `ZFCHECK|mismatches|0` |
| every group's "amber, rim never 30" | 0 |
| every group's "rim>=40 ... neither", the officer's apart | 0 |
| the officer's walks | he stops her in 3 or more of 9; result (A) or (B) stated |
| the three probes' output, before against after | `curly_puffin_sight`: expected the same (the line stays either way); the other two: the line stays only if the same |
| `./tools/lint.sh`, `tools/queue.sh --check` | clean |
| the suites, as **verify** says for a change under `tests/` | green |

The straight-walk table (she walks a straight line at 92 px/s from a calm bar; 170 walks):

| Group | Walks | Top rim | Top caret net | Rim reaches 40 | Caret first |
|---|---|---|---|---|---|
| `yeller`, the man shouting pacing his beat | 136 | 31.3 | 23.9 | 0 (9 reach 30) | none owed |
| `loosedog`, the loose dog running her sidewalk | 12 | 26.1 | 7.7 | 0 | none owed |
| `dogwaits`, the charging dog that waits | 4 | 12.5 | 13.1 | 0 | doubled red at 3.8, 3.9, 4.3 s; it catches her at 5.55, 6.10, 8.05 s |
| `dogsent`, the day-3 charging dog | 6 | 2.0 | 0.0 | 0 | doubled red from 0.1 s |
| `flock`, the pigeon flock | 5 | 45.0 | 52.9 | 1 | amber at 3.0 s, rim 40 at 8.2 s |
| `wreck`, the wreck that seals a street | 3 | 66.0 | 66.6 | 3 | amber at 2.6 s, rim 40 at 7.8 s |
| `patrol`, the patrol car (`ZZ_PATROL=1`) | 4 | 18.5 | 4.3 | 0 | none owed |

Mean absolute difference of the projected landing to what landed, for the record's reopen
threshold: 8.2, 7.7, 4.2, none, 11.8 (the flock, all over: its rate), 2.4, 0.4.

## 9. The report

One message: result (A) or (B) with the officer's per-walk figures, and the entry's name if one was
filed; the three probes' verdicts and which got the line; the `ZFCHECK` count; any other probe
found reading ledgers without retiring; any figure that differed from this plan; the pull request.

---

**Fable planner:** signed, 2026-12-07.

**Opus planner:** signed, 2026-12-07 (`discussion/r1-opus.md`).
