# golden-pelican — Every pick of a street's direction, tried the wrong way round · 2026-12-19

The measuring step decided on the streets' layout as one object (#2377, the record golden-pelican-busy-rabbit): the game asks the layout for a street running up the screen or for one running across, and as long as both are six tiles wide a wrong pick gives the right answer. Nothing she sees changes.

**Built** (#2385). `tools/swap-street-picks.py` swaps each pick under `src/` in a scratch copy of the tree, one at a time, and runs the suites that stand on streets of two widths. Of 125 picks, 29 were caught and 96 were noticed by nothing. Checks on streets of two widths now hold 36 of the 96, each seen to fail with its pick swapped; `test_street_layout.gd` and `test_finale_planner.gd` are new suites for modules that had none.

**What no check holds** is listed by file in section 14 of the plan (`docs/todo/2026-12-14-golden-pelican/plan.md`), with the step it is left to and the command that runs the script again: the crowd, the street trees and the generator, whose own steps check them; what a later step rebuilds; dev tools; four picks where both answers are the same by construction; and twelve that would need a whole generated city on two widths or were not looked at.

**Beside it**, the probe `tests/probes/woolly_owl_turn_back.gd` asked whether an event is over where it meant whether she has walked away from it; it asks the second now.
