# rosy-llama — The checkpoint dev spawn stands back from the door's holds · 2026-11-30

`--spawn event:checkpoint_hut` (and `event:checkpoint_gate`) stood her 48 px from the hut, inside its 80 px hold (`EventPlan.detain_distance()`: its solid body plus the detain reach), so the hut took her in on the first frame. The glitch was real (the entry marked it unverified), reproduced headless on four seeds by `tests/test_checkpoints.gd`.

**The fix lives in `DevRig.first_event_position()`** (src/dev/), through public `EventPlan` methods only: a row with a hold beside it (`_hold_beside()`: the longest `detain_distance()` among placed rows within three tiles, so the boom, which has no hold of its own, takes its huts') stands her back along its own facing axis (`faces()`, the street's) by that hold plus a tile, snapped to a walkable tile that stays outside the hold. The `door` target already stood her back along that axis.

**Rejected:** a bigger step across the street (the first version, `hold + TILE_SIZE` through `pavement_offset()`): it cleared the one hut and landed her 16 px from the door's other hut, which is 64 px across, inside its hold and beside the boom; the still of it showed her in the carriageway. The test checks every body of the door, not only the one named.

**Posts take the same stand-back:** a `checkpoint_post` (an alley mouth) has a hold and a facing, so it stands her back along its axis too; the old step across the street already cleared its hold (a reviewer's sweep of 74 post spawns on 40 seeds lands every one clear), so what changes for a post is the side she stands on, not whether she is clear. `--follow` is untouched.

**Only rows that hold her count** (`_hold_beside()` reads `EventPlan.detains_her()`): a solid row that holds nobody has a `detain_distance()` too, its body's reach, and a closing roadblock beside a door (reach 96 px, past a hut's 80 px hold) would otherwise have lengthened the stand-off; `_test_a_solid_row_beside_a_door_does_not_lengthen_the_spawn_stand_off` holds it.

Evidence: `docs/evidence/rosy-llama-spawn-clears-the-hut-2026-11-30/` (one windowed frame, seed 771103, day 9). Test: `tests/test_checkpoints.gd`, `_test_event_spawn_off_a_checkpoint_stands_clear_of_its_hold` (it failed on all four seeds before the fix).
