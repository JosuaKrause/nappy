# Critique of the Opus plan, by the Fable planner

Of `plan-opus.md` and its `probe/` (patch and run), read whole, against the code at 13a344d53, the
records and my own probe (`probe-fable/`; the checks made for this critique are
`probe-fable/critique-check.js` and its output `critique-check.txt`). The names A, C, C2, B are my plan's:
A as built; C my pick (the gain above the present rate, less its share of the stepped decay, shared over
all that lands); B the whole projected landing less the same share, which is the Opus plan's net.

**The two plans agree on the main call**: change the caret, step the bar through the horizon, keep the
amber line at 40, hold her decay rate, keep the fallback for a caller told nothing, file the larger gap
apart. The two probes agree on every figure they share (the dog walker 13.5 and 17.7 against 17.4; the
same things amber as built; the pigeon flock on day 8, seed 4431, amber from 8.8 s instead of 10.1 s).

## 1. Where the Opus plan is right, and what I change in mine

1. **`Baby` owns the decay rule once.** Its static `decay_taken(bar, incoming, decay)`, called by the frame
   and by the horizon's stepping, is one derivation; my `ProjectedBar` re-implemented the clamp in the
   world layer and needed a parity test to keep the two in step. I drop `ProjectedBar` and take
   `Baby.decay_taken_over(series, step)`, tested in `tests/test_meters.gd`.
2. **The sources write their whole rate per step into one series the halo owns.** That removes my use of
   `Baby.last_frame_incoming()` (the baby's last physics tick against the frame's projection, my fork 6)
   and makes the total the decay is shared over the sources' own landing, exactly the halo's total turned
   forward (my fork 5, settled the Opus way). One addition I keep: `decay_taken_over()` is the baby's
   own method, so it can add her own running and alley income at its present rate inside the stepping
   with no new reader; left out, an alley's 3 a second on an empty bar is decay the stepping never sees.
3. **The file list.** I missed the callers outside the suites: `tests/probes/misty_raven_cues_cost.gd`,
   `tests/probes/excitement_fingerprint.gd`, `tests/probes/m159_prediction_audit.py`,
   `tools/test_only_members.txt`, and the doc comments in `tuning.gd`, `event_def.gd`,
   `event_instance.gd` and `event_look.gd`.
4. **"Never below the as-built net, so no caret is lost."** The proof holds for C as well (the gain is the
   same, the decay taken is at most the nominal, the total it is shared over is at least the gains). It
   belongs in the joint plan as a stated property with a test.

## 2. Where it is wrong, with evidence

1. **Its "gain above the present" column is not the gain with a shared decay; it is the marginal rise.**
   The patch computes it as `extra * g / sum_g`, where `extra` is the bar's end with everything
   projected less its end with the present rates held, and the run labels it "marginal" itself. Both
   reasons the plan gives against a gain-based net are that rule's: the false ambers (the pigeon flock
   on day 8, seed 71717, 14 ticks; on day 11, seed 4400, 22 ticks) and the two car accidents dropped on
   day 8, seed 4431 (marginal 0.0 and 26.7, because the bar is at its cap). Under C the same things read
   32.9 and 34.8 (no amber) and 57.1 and 61.9 (kept); C drops nothing, by item 4 above. I rejected the
   marginal rule too. **C was not measured by the Opus probe**, so its table does not weigh on fork (c).
2. **"Amber reads: in five seconds this thing's rim is full red" is not what B delivers.** Over my 22
   walks: 470 thing-ticks have a rim at full red; an amber caret stands on the same tick on 0 of them
   under A, C and B alike. Of the 8 things that reach full red, 3 had a caret before, under every rule.
   B is amber where C is not on 8 ticks in all (0.8 s): the tail of two pigeon-flock carets as the flock
   comes onto her, and two ticks at a full bar followed by a rim of 0.0. While she walks, B and C are
   the same cue; everything B adds is the standing case, which neither probe walked.
3. **The standing case is put after the build as "a look, not a question", though it reverses a built
   and tested rule.** `tests/test_event_carets.gd`, `_test_a_stationary_thing_she_stands_in_is_unmarked`
   ("Both held still, a stationary thing earns no caret ... which is the halo's job"), asserts no caret
   on a café she stands at; `EventLook._wants_a_mark()`'s doc says the same, and the record M93, the caret
   is chosen by expected impact, built it ("a café she is standing in is the halo's, not the caret's").
   The plan's test list says moved numbers are re-derived; this one is a scenario turned over, not a
   number. With idle decay 0, every thing landing 8 a second or more beside a waiting mother goes amber
   for as long as she waits, over a rim that is already solid after about two seconds (the rim's alpha
   saturates at 15 points landed). In my walks the rate at her reached 8 a second from the man shouting
   on 30 things (65.5 s), the loudspeaker on 3 (9.4 s), the dog walker on 11, the loose dog on 14. A
   mother who stops in such a second beside a thing that stands still carries a caret over it under B
   for as long as she waits; beside one that moves it depends on its course. That is a change to what the
   caret marks, and the cues skill's "a cue that marks everything says nothing" is the test it has to
   pass before a build, on the board.
4. **Two provenance points the argument leans on.** The gain above the present is M93's construction
   (the record of 2026-09-09: "sum, and subtract its present rate times the horizon"; its entry:
   "beyond what it lands now"), kept by M174 when it moved her; the plan calls it M174's. And "the halo
   is what landed over the last five seconds, the caret is what will land over the next" is the reading
   paragraph of PLAYTEST-37 5, not the player's words there (those are that carets are chosen by
   expected impact, not by source value). Neither is the player's words against C or for B.
5. **The promise test is not in `tests/test_danger.gd`.** It is `tests/test_event_carets.gd`,
   `_test_the_caret_matches_the_halo_after_the_horizon` (and the pulse case beside it), and today it nets
   what landed against the nominal 30, which the halo no longer does; it has to be rewritten against a
   bar stepped as the baby steps it, not only given a calm-bar case.
6. **The rename changes more than the entry needs.** `expected_gross_at()` becoming
   `expected_landed_at()` with a new meaning moves `tests/test_event_phase.gd`,
   `tests/test_wall_shield.gd` and the three probes, and the parity suite's reference. Under C the gross
   keeps its name and its bits; only the series is added beside it.

## 3. The three questions weighed

**(a) The second gap the entry now names** (a pigeon flock, a police patrol or a charging dog already on
her: a full red rim, up to 57 landed, and no caret; the entry gives the cause as the gain above the
present rate being zero, and says the stepping changes it). **Neither plan answers it, and the entry's
stated cause is measured wrong.** With the present-rate subtraction removed (B), nothing changes there:
0 of 470 full-red thing-ticks carry a caret, and the top B on any of them is 5.6. At those ticks the
thing has mostly finished landing: the flock's mean rate at her is 1.6 a second and its whole projected
landing 0.5, against a rim of 45.3 that reports the five seconds behind her. A rim at full red beside
no caret is there the two cues each saying a true thing, the past and the next five seconds. What is
missing is the caret **before**: 5 of the 8 things had none, because their projection before they
arrived was low (the flock 20 to 39 against 47 to 52 landed, the man shouting at most 18.6 against 41),
under every rule. For things on her the projection stays low with or without the subtraction (mean B
against the rim five seconds on: charging dog 6.9 against 13.7, pigeon flock 8.4 against 22.3, police
patrol 1.6 against 5.4, loose dog 1.2 against 10.0), since she is projected walking away in a straight
line from a thing that in play follows her or turns. **My plan leaves it and files it apart**, as the
Opus plan does, and the joint plan should correct the entry's sentence about its cause.

**(b) Is the projection's geometry the larger error, and whose is it.** Yes: the mean absolute
difference to the rim five seconds on is 16 to 23 points on the busy days under every rule, and the
decay moves a figure by 0 to 14. **One correction to my own plan**: the 21 car-accident carets each
followed by a rim of 0.0 do not show the projection wrong. The rig's route never enters a sealed
street, so a warning the route heeds reads as nothing landed; those carets cannot be scored against the
rim. The error that stands is the under-projection of things that turn toward her or stay with her,
which is (a). **A separate design**: it is a per-row model of a thing's course (`EventInstance.caret_velocity()`,
the flock's birds, a pursuer's steering), other files and other tests, and it needs a rig in which a
thing follows her, which the tutorial walk is not. This entry's series is what a better course model
would feed, so this build goes first and blocks nothing.

**(c) The whole landing (Opus) or the gain above the present, shared over all that lands (mine); and
whether a still thing beside a still mother may go amber.** The decay accounting is the same in both;
they differ only for a thing already landing on her. Measured while she walks, that difference is 0.8 s
in 22 walks and warns of nothing (section 2, item 2). So the choice is the standing case alone, and my
answer is **no, not in this entry**: the rim already says it within about two seconds, the rule that a
thing she stands in is the halo's is built and tested, and the entry's own plainer alternative says why
("the caret is about what she can still change, and the rim already says what lands"). B is not
against the player's words; it is a change to what the caret marks, so it is the player's to ask for.

## 4. What remains disagreed, and what I propose for the joint plan

- **Disagreed: the net's gross.** I hold C (the gain above the present rate). If the Opus planner holds
  B, the joint plan builds C now and puts B on the board as one question with Opus's measure 3 as its
  evidence (the walks held still for five seconds at each junction box, carets counted by row), since B
  is a one-line change on top of the same series: the source adds nothing new, only what it nets.
- **Disagreed: when the standing case is asked.** Before a build, not after.
- **Agreed after this critique, by my move**: `Baby` owns the stepping; whole-rate series from the
  sources; the total is the sources' landing; Opus's file list; "never below as built" as a property.
- **Agreed, and to be written into the entry**: the second gap is a course-model question filed apart,
  with the measurement of (a); the promise test is rewritten in `tests/test_event_carets.gd`.
