# Critique of the Fable planner's design (design-fable.md), by the Opus planner

Read whole against `src/ui/hud_lines.gd`, `src/run/hint_ledger.gd`, the record sunny-tapir-downy-magpie, both probes and
their outputs. One new run: my probe (`probe/zz_glow_cross_game.gd.txt`) on Fable's seeds 1 to 150, both walks, bare,
on `origin/main` c0ca89765 (`probe/sweep-1x150-bare.txt`, `.full.txt`).

## (a) The two measurements agree; the seeds differ

- **Same probe, same answers.** On seeds 1 to 150 my probe gives the same glow line (thing and case) as Fable's on
  **300 of 300 walks**: the route's line 149 cross text and 1 plain (seed 44); the crossing walk 2 cross text, 133
  plain, 15 never. The one difference between the probes (mine hands `EventManager.start_day()` her doorstep as the
  focus, as `DayDirector._plan_the_walk()` does; Fable's leaves the default) changes nothing on day 1:
  `_take()` does not read the focus. Both reproduce seed 4400.
- **The difference is the sample.** Seeds 1 to 150 lose the cross half on 1 route's-line walk; seeds 1000 to 1299 lose it on
  8 (1023, 1120, 1173, 1242, 1264, 1266, 1279, 1280). With seed 4400, 10 losses are known. **Pooled: 9 of 450 (2.0%,
  about 1.1% to 3.8% at 95%).** So Fable's "1 of 150 (0.7%)" and "rare, does not matter" are too low, and my "one in
  37" is too high. Both of us should quote the pooled rate.
- **What counts as lost.** Both count a walk as lost when its spent line is the plain text and its dog walker's
  *cross* moment still comes. Both count a plain line refunded under 1.0 s (Fable's seed 16; my 1176 and 1273) as not
  lost on the route's line. **My crossing-walk tally was wrong in one way:** my `SUMMARY` printed the *last* line that
  went up, so a plain line refunded at 0.1 s with nothing said after it (1176, 1273) counted as "plain". Corrected,
  seeds 1000 to 1299 on the crossing walk are 4 cross, 267 plain and 29 with nothing counted. Fable's `MOMENTS`/`SAID`
  lines do not make this mistake. **Pooled, the crossing walk is 6 of 450 cross text, 400 plain and 44 nothing (9.8%).**
- **A correction to Fable's sample-bound claim:** "the row is `homeless_yeller` in all three" holds only on its seeds.
  Seed 1279 loses the cross half to a **leaf blower** (*keep away*, at 0.7 s). There the plain line stands its full
  3.0 s, because the dog walker's thought comes at 9.4 s, so a lost run's plain line is not always cut short.
- **Seed 4400's cross moment is at 6.3 s** (Fable's `MOMENTS` line, measured with a second `HudLines`), not my
  predicted 6.4 s. I take 6.3.

## (b) The second count: settled

Both plans pick a sibling id, `glow_line_cross`, each id once a run, at most one line on screen. On each point:

- **When.** Only at a moment as the plan's 5.4 defines it: a *cross* thought stands (its obsolete second included,
  so she may be on the stripes), its thing wears a rim, and her words have stood 2.0 s or the thought is obsolete.
  Never once the thought is down, so never as a comment after she has crossed (my fork d stays not picked; Fable does
  not propose it).
- **Same day or later.** Any day, the same day included. Both picks agree. On day 1 the follow-up only comes after a plain line that
  came first (seeds 44, 4400 and my 8). It never comes on a crossing walk (Fable: 0 of 133 plain-first crossing walks
  meet a *cross* moment that day; mine agree). For most crossing players it lands on a later day, the first time
  she walks into the noise of a thing she was told to cross for.
- **The text.** The whole cross text, both sentences, with no new string. Both picks agree.
- **Counting: I take Fable's.** A cross line spends **both** ids (the meaning and the reason are both taught). A
  plain line spends `glow_line`. A line cut under 1.0 s refunds exactly the ids that showing spent. Mine spent only
  the cross id and blocked the plain line with "both unspent". The behaviour is the same, but Fable's ledger says what was taught,
  and `tests/test_hud.gd` (the check that `GLOW_HINT` is spent after a cross line) stays unchanged. My plan's edit there
  is withdrawn. I also take Fable's note on a run saved before the build: it hears the cross text once more at its next
  cross moment, with no migration.
- **Closing the entry with the number** is not offered as a pick. It is kept in the record as the rejected option. If it were
  picked it would narrow what the line was built for (inbox #2041 in dappled-hawk) for about 9 runs in 10 of a player who
  crosses as told, so it would need the board. Neither planner picks it, so nothing goes up. Fable's §7 (the plain text alone
  would need the player first) is right.

## Where Fable is right and I change my plan

1. **The framing of "does it matter".** The filed gap (about 2% of route's-line runs) is the small case of a larger
   one. A player who crosses as told spends the one line on the plain text on about 89% of runs (400 of 450). Today
   that player then never hears "That's why we cross." for the rest of the run. That is what the rule is for. My
   plan had the fact (section 1) but argued from the 2.7%.
2. **The counting** (above).
3. **The parked probe prints every line said** (Fable's `SAID`, and `MOMENTS` from a second `HudLines` with a reset
   ledger), not my last-report `SUMMARY`, which hid refunded lines.
4. **`src/ui/texts.gd`'s comment** over the two texts says each is said once a run. I had left the file untouched.

## Where Fable is wrong or short

1. The rate and the row (section (a)): quote 9 of 450 and name both rows, `homeless_yeller` and `leaf_blower`.
2. **The probe's seed list after the build** ("run seeds 1 to 150 and 4400") holds only one loss besides 4400. It
   should add the losses and near misses from seeds 1000 to 1299 (1023, 1120, 1173, 1176, 1242, 1264, 1266, 1273, 1279, 1280),
   or run seeds 1 to 150 and 1000 to 1299 (about 45 minutes). The expected numbers are then: the route's line says the cross text on all
   walks; two lines on 44, 4400 and the 8; one line on 16, 1176 and 1273; the crossing walk has no walk with two lines.
3. Fable's section 5 says "two lines ... cross at 6.3 s" for both 44 and 4400. Seed 1279's cross moment is near 11.4 s
   (thought at 9.4 s). The figures to hold are per seed, and the parked probe prints them.

## (c) The crossing walks with no glow line on day 1: real, and a new entry

- **Real in both probes, at the same rate**: Fable 15 of 150 (16 with seed 16's refund), mine 27 of 300 (29 with the
  two refunds). **Pooled: 44 of 450, about 10%.** It is not an artefact of the crossing walk's scripted path. On 18 of
  my 27 (Fable: 11 of 15) no thought names a man shouting at all, **on the route's line too**, and on many no
  man-shouting rim is drawn either (1035, 1047, 1065, ...). On 8 (Fable: 4) he is sorted *not that way*. On 1 (1149) his
  *between* thought is cut by the dog walker's at 1.1 s, before his rim is drawn.
- **What explains it:** on about 6% of seeds (18 of 300, 11 of 150) the lesson's own man shouting (the one the record
  meets on day 1's last street at about 16 to 18 s) is not met on the walk, or not where her way passes him. On the
  route's line that is hidden, because the dog walker already took the line. Why he is missing (his placement or
  dispatch, or the route's turn before his street) is not measured by either of us.
- **Where it belongs:** a new queue entry, not this design. It is the day-1 lesson's man shouting not being met on a
  share of seeds, which is about timing him as a lesson (gentle-owl #1253) before it is about the glow line, and the
  sibling count neither helps nor hurts it. These runs hear the glow line on the first later day with a moment. The
  entry should carry both seed lists (Fable's 15 and my 27, in the two sweep files) and first ask whether the game, not
  only the probe, places him on those seeds. I agree with Fable's fork 7: filed by the orchestrator.

## Still disagreed

Nothing of substance. The joint plan should use Fable's counting, framing and `SAID` probe, the pooled numbers of
(a), the wider seed list of point 2, and the new entry of (c).
