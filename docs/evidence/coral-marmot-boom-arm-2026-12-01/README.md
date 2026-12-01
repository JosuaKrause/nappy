# coral-marmot: pressing into a lowered boom off its middle

**Claim.** Walking east into a lowered boom 14 px south of its middle, she is slid round the old 32 px
disc into the south gatehouse and taken in (`before-disc.png`: the hut highlighted, she hidden inside
it, excitement 22); against the arm-shaped body she is stopped flat against the arm, with the turn-back
bubble up (`after-arm.png`).

**Limits.** One still of each, one seed, one door, one approach. The still shows the outcome, not the
slide; the numbers are `tests/test_checkpoints.gd`'s sweep of her into a real street door's boom on
both ways a street runs.

**Source.** Branch `feature-coral-marmot-boom-arm` from main `1791c00ac`. "Before" is that tree with
`checkpoint_gate`'s body the disc `GroundShape.point(32.0)`; "after" is the branch.

**Command.** `RESOLUTION=960x540 tools/scene-recipes.sh --recipe boom-press-recipe.json --output <dir>
--screenshots`, on each of the two trees; `boom-press-recipe.json` is the scene (seed 11, day 13, the
father at (3478, 2798) walking east for 3 s at the gate of the checked-in `trailer-gatehouse.json`,
no crowd), the still taken at 2.6 s. Windowed, no window raised.

**Machine.** `tools/machine-quiet.py` read busy at the capture (CPU load 6.72 on 8 cores, other agents'
headless Godot runs); the pictures do not depend on timing beyond her being pressed by 2.6 s.

**Raised arm** (`raised-arm.png`): the same recipe with the door's gate starting raised, made by
changing `RegionPlanner._add_door_bodies` locally to hand the gate no cars to hold (not committed). The arm
stands up at its post with the 32px oval it has always cast under it, and she walks on; the shadow band of
the lowered arm is drawn only while it is down (`CheckpointLook`).

**Retained.** The three stills and the recipe; the start stills, logs and manifests of the run are left
in scratch space.
