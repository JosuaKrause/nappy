# golden-pelican — The generator makes a whole city on streets of an odd width · 2026-12-19

Pull request B of the signed plan for real-size vehicles on streets sized to them (`docs/todo/2026-12-14-golden-pelican/plan.md`). Nothing she sees changes: the game's streets are still six tiles wide both ways. It is there because the streets running up the screen get seven.

**Built** (#2404). The generator's rules needed no change: on streets seven wide up and six across it makes cities that pass every check of its suite. What an odd side leaves open is settled and written where it is decided: the footing of a monument in the middle of its lot stands half a tile to the low side of the true middle, since a footing stands on whole tiles.

**What holds it.** `tests/test_generator.gd` runs its cases on the game's lattice and on one of streets 7 and 6 wide; the footing may be half a tile off only where the side is odd. The four picks of a street's direction in the generator that nothing noticed (found by the swap tool of pull request #2385) have a case on streets 11 and 6 wide with the places written out by hand, seen to fail with each pick swapped. `tests/probes/no_one_tile_buildings.gd` over 300 seeds and `tests/probes/route_fingerprint.gd` over 48 print the same before and after.

**Alleys** needed no rule: the check that one is exactly one route cell wide holds on both lattices.

**Choice of the builder, open to overturn:** the odd half tile goes to the low side, up and left, as the formula already rounds; the other side is as near.
