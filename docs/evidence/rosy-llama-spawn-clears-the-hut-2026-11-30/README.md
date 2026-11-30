# --spawn event:checkpoint_hut stands her back from the checkpoint

**Claim.** With the fix, the dev spawn on a checkpoint hut stands her on the sidewalk back along the street from the door, outside every hold of its two huts and its boom: the run log's first `near` lines read 97 px from the hut and 107 px from the boom, and no hold starts. One build, one seed, one frame; it shows no walk and no later hold.

**Command.** `RESOLUTION=960x540 tools/shot.sh out.png 3 --seed 771103 --day 9 --spawn event:checkpoint_hut --invincible --no-save`, windowed, on main `ea2d259d2` plus this change.

**Kept.** `spawn-checkpoint-hut.png`, the frame. The frame of the first fix (a step across the street) stood her 16 px from the door's other hut, inside its hold, and is why the stand-off runs along the hut's facing axis; it is not kept.
