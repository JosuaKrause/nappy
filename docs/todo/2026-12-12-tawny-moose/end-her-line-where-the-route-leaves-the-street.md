# End her line where the route leaves the street

**The fix's place is before acceptance**: what the line rule asks of a row is corrected at its source, the pieces and arms it is built from. No repair after a row is placed, no exemption for the broken cases, no loosening of the rule at a box a route does cross.

**What to build.**

1. **Where an arm ends.** An arm of her line is the part of a walked sidewalk a route actually runs along, joined to the box, not the street's band to its far end. `Corridor.carries_a_route()` reads a route at the grain of a cell and is the tool for it. `RouteLineRule._piece_at()` takes the arm from there.
2. **Which boxes are pieces.** A box a route cell stands in, or an arm is walked to, or an end of the home street; not every end of every street on the tree. The comment on `RouteTree.junctions()` states the opposite assumption and changes with the code.
3. **Who else reads the list.** `RouteLineRule._route_pieces()` is the reader this is about. `Corridor`'s own questions about a route street's two junctions (the roadblocks' ground, `corridor.gd` around the doc on `route_junctions()`) and `OpeningShot` read the same list: check each, and say in the pull request what changed for it and what did not.
4. **Hand cases** in the suite of the module each belongs to (**writing-tests**, a mocked city): a route that leaves a street by a mouth before the far box (its far box is no piece); a crossed box with a part-walked arm (the arm stops where the route leaves); a seal on the stretch she does not walk (not a cut); and the existing cases of a box a route does cross, unchanged.

**Accepted when**, on the two probes kept in `docs/evidence/tawny-moose-unwalked-boxes-2026-12-12/` (its README says how to apply the scratch hook, copy the probes and run them, what main printed at 027805d4f, and where the baseline outputs are; the commands are `ZW_DAYS=1:14 ZW_SEEDS=40 tools/test.sh probes/zz_way_across_cost.gd`, and `ZX_DAYS=2:2 ZX_SEEDS=12` and `ZX_DAYS=5:5 ZX_SEEDS=26` with `probes/zz_way_across_cut.gd`; the hook may need rebasing onto the code as it then stands):

- the pieces at boxes with no route cell fall from 2,329 of 38,182 to the boxes a route's arm is walked to, and each piece left is one a route reaches (state the new count);
- the pieces where her line fails with nothing standing, 70 today (28 at a crossed box, 42 at an uncrossed one), are none, or each one left is explained as a real cut of ground she walks;
- the 17 seal-alone pieces read as no cut where the seal stands on the stretch she does not walk, and the 14 park-spoiler pieces are unchanged (they are the way-across design's);
- the named examples (day 2 city 2 junction (4, 9); day 5 city 7 junction (3, 8); day 5 city 10 junction (5, 2); day 2 city 4 junctions (1, 9) and (2, 9)) each read as follows on the cut probe (a city is the probe's seed; "no piece" means no `ZX` line and no `pieces phantom` count for the box, "survives" means the line holds with the plans standing):
  - day 2, city 2, junction (4, 9): no route cell in the box, so it is no piece.
  - day 5, city 7, junction (3, 8): no route cell in the box; she walks the arm's open tiles and leaves by the mouth, so it is no piece and the four closed tiles beside the box are not asked for.
  - day 5, city 10, junction (5, 2): the box is crossed, its arm (5, 2, 0) ends where her route leaves the street (8 of its 16 tiles are on a route), so the line survives and the box is not a failure.
  - day 2, city 4, junction (1, 9): crossed; its arm (1, 9, 0) ends at the mouth, the seal (scaffolding) at tile (26, 130) stands past it, and the line survives with the seal standing.
  - day 2, city 4, junction (2, 9): no route cell in the box, so it is no piece, and the same seal cuts nothing there;
- the density by **balance**'s four counts, before and after, in the pull request, with the figures kept under `docs/evidence/` as **session-captures** says if the placement changed; a day's guarantee that every day is winnable is checked as **city** says;
- a hand case fails on main and passes on the branch for each of the four above.
