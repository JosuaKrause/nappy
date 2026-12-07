# dotted-hare, the glow line's cross half: the Fable planner's design

2026-12-07. Design only. The glow line is the sentence on the HUD's teaching line that says what a
glow (the rim drawn round a noise source while its noise is being charged) means; its cross half is
the second sentence, "That's why we cross.", said only when the thing is one her thought told her to
cross for.

## 1. What was measured

The probe `probe-fable/dotted_hare_glow_first.gd.txt` is `tests/probes/sunny_tapir_sight_two.gd` with
the game's own seeding: the city of the run seed, and the day's streams drawn as
`RunCalendar.day_rng()` draws them (`hash("<run seed>:<day>:<stream>")`, streams `closures` and
`events`). Game seed 4400 comes out as the record describes it (a man shouting across her first
street, his keep-away thought at 1.2 s, the plain line at 2.5 s), so the probe walks the game's
worlds. Day 1, run seeds 1 to 150, two walks a seed, the real `HudLines` and the halo's own
selection; never two texts in one frame in 300 walks. Outputs: `probe-fable/sweep-1-150-bare.txt`,
`sweep-1-40-crowd.txt` (seeds 1 to 40 with the crowd stepped: every walk identical to the bare one),
`seed-4400-verbose.txt`.

| Walk | The run's line is the cross text | the plain text | never said on day 1 |
|---|---|---|---|
| The route's line (she walks at the dog walker), 150 seeds | 149 | 1 (seed 44) | 0 |
| The crossing walk (she crosses at the crosswalk when the dog walker's thought goes up), 150 seeds | 2 (seeds 27, 119) | 132 | 15, and 1 more where a plain line stood 0.1 s and was refunded (seed 16) |

- **The filed gap is rare: 1 seed of 150 on the route's line** (0.7 %, under 4 % at 95 %). On seed 44 a
  second man shouting, not the lesson's, is 126 px from her at 1.7 s (a *between* thought), and the
  plain line stands 1.7 to 4.4 s. On seed 16 another one's plain line goes up at 4.9 s, the dog
  walker's thought takes the line 0.1 s later, the show is refunded and the cross text is said at
  6.9 s as on any seed. Seed 4400 is a third case, outside the sample. **The row is
  `homeless_yeller`, the man shouting's own**, in all three; which dawn phase places a second one is
  not measured.
- **In all three the dog walker's moment still comes**: his cross thought goes up at 4.4 or 5.0 s and
  the line's conditions hold at him 1.9 s later (6.3 or 6.9 s, his rim drawn and her words two seconds
  old), which is 1.9 s after the plain line ended on seeds 44 and 4400. Today nothing is said there,
  because the run's one line is spent.
- **Who hears the cross half is decided by how she walks, not by the seed.** A player who crosses
  as the dog walker's thought says hears it on 2 seeds of 150: his rim is first drawn after his
  thought is down. On 132 seeds her run's one line is the plain text, about a man shouting (125
  seeds: at 21.6 to 24.7 s on 124, the seconds at which she reaches the lesson's own, read from the time
  alone, and seed 44's stray one at 1.7 s)
  or a leaf blower on the far sidewalk (7, at 15.4 to 16.3 s); the median is 22 s. That run can never
  say "That's why we cross." again.
- **The reason to cross is read at sight on every walk**: the dog walker's thought, "That's loud.
  Let's cross at the crosswalk.", goes up on 150 of 150 seeds on both walks and stands 4.0 s (2.0 s at
  the least).
- **A side finding, not this entry's**: on 15 crossing walks of 150 no glow line is said on day 1 at
  all. On those seeds no man shouting raises a cross, between or keep-away thought (on 4 one is sorted
  *not that way*, on 11 no thought names one). Not investigated here; it wants an entry of
  its own.

## 2. Whether it matters

The gap as filed does not: 1 run in 150, and that run has read the dog walker's own words.
What the count shows instead is that the line is spent on the plain text in most runs of a player who
does what the thought says (132 of 150), and then the half built for inbox #2041 in dappled-hawk
(noise is the reason to cross) is gone for the rest of the run, including the later day on which she
first walks at a thing she was told to cross for. That is the loss worth a rule: it is the same
mechanism as the filed one (a plain line spends the cross half), with the tutorial's own man shouting
in the place of a stray one.

## 3. The rule

**Two things are taught, each once a run: what a glow means, and why she crosses.** A moment
(section 5.4 of the plan: a cross, between or keep-away thought stands, its thing has a rim drawn, her
words have stood 2.0 s or the thought is obsolete) raises the line when it has something still owed:

| The moment's case | Raises the line when | Text | Counts |
|---|---|---|---|
| cross | the reason is still owed | `Texts.GLOW_LESSON_CROSS`, both sentences | the reason, and the meaning if still owed |
| between, keep away | the meaning is still owed | `Texts.GLOW_LESSON` | the meaning |

So a run hears one line when a cross moment comes first (the route's line: 149 of 150), and at most two
when a plain one does: the plain text, then the cross text at her first cross moment, the same day or
a later one. Nothing else of 5.4 changes: one line of text at a time, 3.0 s, a thought that asks a
move takes the line, never under the run lesson, none in an authored scene with the lessons learned.

- **Counted in the hint ledger under two ids**: `glow_line` (the meaning, as today) and a sibling,
  `glow_line_cross` (the reason), each with a limit of one. A line cut short under 1.0 s refunds
  exactly the ids that showing counted; a lost attempt gives both back and a save keeps both, with no
  change to `HintLedger` (its counts are by free id).
- **The follow-up is the whole cross text, not a third line.** Days apart the first sentence is a
  reminder; no new text, no new fit test. Both texts stay drafts.
- **A run saved before the build** has `glow_line` spent and no `glow_line_cross`, so it hears the
  cross text once at its next cross moment, also if its line was already the cross text. Accepted; no
  migration.

**Cost**, against inbox #2040 in dappled-hawk (less shown at once): at most one more 3 s line in a
run, never beside another text, and only while a thing she was told to cross for is charging her. On
day 1 it adds a line on the 1 seed of 150 (and 4400) where a plain line came first; on the crossing
walk it adds none on day 1 (0 of 133 plain-first walks meet a cross moment that day).

## 4. Files

- `src/ui/hud_lines.gd`: a second id constant beside `GLOW_HINT`; `_look_for_the_glow()` asks what the
  moment's case still owes (the table) before the words-first test, records those ids and keeps
  them for this showing; `_end_the_glow()` refunds those ids. The class doc and the constants' docs
  say the rule in the present tense. No new class, no new dependency, nothing in the HUD.
- `src/ui/texts.gd`: the comment over the two texts (each said once a run).
- `tests/test_hud_lines.gd` (the real `HintLedger`, as its header says): the once-a-run test becomes
  three cases: a cross moment first, then a cross and a keep-away moment are both silent; a plain
  moment first, then a keep-away moment is silent and a cross moment says the cross text, then all
  are silent; a lost attempt gives both back. The refund test: a first cross line cut short gives
  back both counts, a follow-up cross line cut short gives back only the reason.
- `tests/test_hud.gd`: unchanged (no new text; its ledger check still holds).
- `tests/probes/dotted_hare_glow_first.gd`: the probe parked, typed and commented to the rules, with a
  `SAID` line per walk listing every line the real `HudLines` said (second, case, row, text) in place
  of the scratch copy's second `HudLines`.
- Docs: every sentence that says the line is said once a run (`rg -n "glow" docs/*.md
  .claude/skills/cues`); a record `docs/decisions/` with section 1's table; the plans and the probe
  outputs under `docs/evidence/`; the entry's folder removed.

## 5. Numbers to measure after the build

`tools/test.sh probes/dotted_hare_glow_first.gd` on run seeds 1 to 150 and 4400, bare:

- the route's line: the cross text said on 151 of 151; two lines on seeds 44 and 4400 only (plain at
  1.7 and 2.5 s, cross at 6.3 s), one line on every other, seed 16 included;
- the crossing walk: as section 1 (2 cross, 132 plain, 15 never, seed 16's refund), no walk with
  two lines, 4400 plain at 2.5 s only;
- frames holding two texts: 0 in every walk; the longest unbroken stretch of text on seeds 44 and
  4400 beside its figure before the build.

How often the follow-up is said on a later day is not measured by this probe, which walks day 1.

## 6. Forks, with picks

1. **Measure first, or pick the rule?** Measured here; the rule is picked on the numbers.
2. **Close with the number, or keep the cross half owed?** Pick: owed (section 3). Closing costs
   nothing to build and leaves 132 of 150 obedient runs unable to hear the reason beside a glow;
   owing it costs at most one more line a run.
3. **The follow-up's text**: the whole cross text (pick), or a third, shorter text for "the meaning
   was said already", which is one more draft and one more fit test for a case of 1 in 150 on day 1.
4. **Where it is counted**: a sibling id (pick), or a limit of two under `glow_line`, which cannot
   tell which half was said.
5. **Hold the plain line back until the cross lesson is behind her** (the entry's other example):
   rejected. `HudLines` would need the tutorial's route, the dog walker is sent at her and not
   planned, and it does nothing for the 132 crossing runs.
6. **The probe**: parked under `tests/probes/` (pick), since the next change to the line is measured
   with it.
7. **The 15 crossing walks with no glow line on day 1**: its own entry, filed by the orchestrator;
   nothing here depends on it.

## 7. For the board

No pick overturns the player's words; fork 2's pick is built and open to the player's overturn, since
it adds a line where inbox #2040 in dappled-hawk asks for care. One answer would need the player
first and is not picked: saying the plain text only, in every case, which drops the reason to cross
from the glow line and so narrows what was built for inbox #2041 in dappled-hawk.
