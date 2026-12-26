Signed

The Opus side's last word, by a fresh planner from the files on disk. Checked against main at 3b96351b8, the
playtests woolly-elk and sunny-dolphin, the skills **city**, **events**, **balance**, **board** and
**illustrated-png**, both sides' probes, and one new probe, `probes-opus-r4/r4_checks.py` (arithmetic on
`docs/COSTS.md`; no Godot run).

## Point by point

| Point | Answer |
|---|---|
| O1 to O5 and C1 to C5 in `plan.md` | Carried faithfully: every replacement text is there, the numbers unchanged, the question texts whole and in the board's layout |
| Fable 1, the two notes cited by sunny-dolphin | Right |
| Fable 2, the wall line | Right: **balance** says the line is re-derived from the cost table when a rate moves. It stays 48 at the start values |
| Fable 3, the lines the bar's fall is held against | Right as far as it goes, and two lines short. `tests/test_events_costs.gd` holds that running through a row costs more than walking through it (at 5.1 the loose dog fails it, and its own comment says 39 is the loudest it may be) and pins the cyclist's pass at 16.0 (17.8 at 5.1). Added, with the two peaks that answer it |
| Fable 4, the telegraphs of scaled rows | The rule is right and the protest's number too. The man who shouts owes 2.54 s, not 2.39 (a moving field is stretched), so his 2.6 stands; a core that ends the day owes double. Corrected |
| Fable 5, B2 over one number | Right: at 2 every cut keeps today's draw and today's place; the alley's even tile is today's rule and the signed plan's 3.2 |
| Fable 6, T4's two further lengths | Right: the same mechanism, a length along the city |
| Fable 7, M1 to M4 as four pull requests | Right, by **illustrated-png**: shown together, decided one by one, built in several |
| Fable 8, the block of 12 as a reading | Right |
| Fable 9, the field stretched along its street, not offered | Right: a third shape for a field, where the streets end |
| Fable 10, the door is no exception to the scale | Right |
| **The open point, the order after the flip** | **Conceded**, below |
| The truck backing in (the signed plan's question) | `plan.md` did not repeat the wrong fact; it let the question stand whole. Corrected in section 11, which also names the signed plan's other figures for a street running across that the truck never stands on |

## The open point

Conceded: **G, H, T1, T2, I, J, K, T4, T3**, one at a time, since every one writes `tuning.gd` or the catalogue.

- **The fewest merges in a misleading state.** Small cars on wide roads is the one state she sees at a glance, and
  H ends it in one merge. Behind the four T steps it would last five, one of them waiting for an answer.
- **What waits on the player goes last.** T3 is that step. In front of H to K it would hold every vehicle.
- **Nothing is broken meanwhile.** Until T3 the longer blocks give back more calm, so a day is easier; no fairness
  contract depends on it. T1 and T2 follow H at once, so the clock and the sidewalks are right after three merges.
- **What the Opus order was right about stays**: the files collide, so nothing in the line runs side by side, and T4
  comes before T3 in the one file they share. The order is now one list; "wherever the file is free" is gone.

## What was changed in `plan.md`

1. The opening and section 12: signed by both, nothing disagreed. Section 5: the order as one list with its reasons, and
   T3's row waiting on K, T2, T4 and the answer.
2. Section 4.2: two more lines under the bar's fall, running past and the cyclist's pinned pass, with the start values
   37 for the loose dog's peak (39) and about 16.8 for the cyclist's (18). 4.4's kept list, T3's row and section 6 say so.
3. Section 4.4: the telegraphs corrected, with the stretch and the double; which rows' warnings stand.
4. Section 4.4: the truck backing in stands only on streets running up; its reach there, kept and scaled.
5. Section 3.3: her building's front is five bays from her door out and a half bay at each end, since her door's middle is
   where two bays of a front of six would meet.
6. Section 10: picture 3 is 64 px taller than the others, as its street is. The mother stands behind the van in picture 2
   and walks past it in picture 3, since the question says the picture shows "a delivery van and her beside it"; the
   father, as tall as she is, takes her place in her doorway (3.6 says so too).
7. Section 11: the signed plan's `backing-truck-across` corrected (option 2 keeps none of the truck's places), and that
   its own text is corrected in the pull request that files this plan.
8. Section 8: the new probe; section 6: the fire truck's forward reach, 731 px of the stream's 900.

No question's text was changed.

## Still disagreed

Nothing.

Answered by the Opus side.
