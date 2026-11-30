# rosy-llama — The checkpoint dev spawn stands back from the door's holds · 2026-11-30

`--spawn event:checkpoint_hut` (and `event:checkpoint_gate`) stood her 48 px from the hut, inside its 80 px hold (`EventPlan.detain_distance()`: its solid body plus the detain reach), so the hut took her in on the first frame. The glitch was real (the entry marked it unverified), reproduced headless on four seeds by `tests/test_checkpoints.gd`.

**The fix lives in `DevRig.first_event_position()`** (src/dev/), through public `EventPlan` methods only: a row with a hold beside it (`_hold_beside()`: the longest `detain_distance()` among placed rows within three tiles, so the boom, which has no hold of its own, takes its huts') stands her back along its own facing axis (`faces()`, the street's) by that hold plus a tile, snapped to a walkable tile that stays outside the hold. The `door` target already stood her back along that axis.

**Rejected:** a bigger step across the street (the first version, `hold + TILE_SIZE` through `pavement_offset()`): it cleared the one hut and landed her 16 px from the door's other hut, which is 64 px across, inside its hold and beside the boom; the still of it showed her in the carriageway. The test checks every body of the door, not only the one named.

**Not changed:** `checkpoint_post` (an alley mouth) has two posts far apart and already cleared its hold with the old step; the run's own `--follow` is untouched.

Evidence: `docs/evidence/rosy-llama-spawn-clears-the-hut-2026-11-30/` (one windowed frame, seed 771103, day 9). Test: `tests/test_checkpoints.gd`, `_test_event_spawn_off_a_checkpoint_stands_clear_of_its_hold` (it failed on all four seeds before the fix).
