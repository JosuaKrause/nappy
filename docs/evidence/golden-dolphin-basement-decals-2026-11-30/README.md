# The basement's floor decals under her feet (golden-dolphin)

**Claim.** With the puddle at the floor's layer, her shoes are drawn over it where she stands on its
northern half; before, the puddle's top edge overlapped them. **Limit.** The difference is a few
pixels of shoe at zoom 2 (compare.png: left before, right after, a 6x crop of her feet), so the
test `_test_the_floor_decals_are_drawn_under_her` in tests/test_interior.gd is the proof, not the still.
The two frames have different seeds, so the building's layout shifts by a tile; the puddle she stands on is the same kind.

**Source.** Branch feature-golden-dolphin-basement-decals-2 on main 6b3e020d4. After: the change.
Before: the one line `add_entity(sprite, DrawLayer.Layer.GROUND)` reverted to `add_entity(sprite)`.
**Command**, both runs: `tools/shot.sh out.png 6 --start-escape basement --invincible --no-save --zoom 2 --press ui_accept 1 --walk 2p0.35e0.07n`.
Retained: before.png, after.png (full frames) and compare.png (the crop).
