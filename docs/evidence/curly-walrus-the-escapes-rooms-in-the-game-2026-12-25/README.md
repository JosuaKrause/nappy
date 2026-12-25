# The escape's hallways and stairwells in the running game

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/`): the models of
`docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24/`, installed.

**Claim.** The rooms, the fire on the left stairs, its light on her and the flash behind the windows are drawn by the game as in
the pictures the player approved, and she, the rails, the flames and the masked man sort as there.

**Limits.** The game's own walker walks the building (`--route`), so nobody hesitates or turns back. The rims round the fire and the
man are the game's cue for what charges the meter. The lobby and the basement still have their old drawings and are left out.

| Clip | What to look at |
|---|---|
| `she-meets-the-fire.clip.webp` | She comes down, stands before the fire for 2.5 s and leaves by the door |
| `along-the-hallway.clip.webp` | The lower hallway, its west end lit by the fire and its far lamps cold, dark and in the flashes of explosions |
| `she-comes-up-from-the-lobby.webp` | Both parents where they are stopped as they come up the left stairs, below the lowest flame |
| `the-chase-mother.clip.webp`, `the-chase-father.clip.webp` | The masked man down the right stairs, both parents |

**The fire's colors**, read off frames 330, 380, 420 and 450 of the movie: at the brightest, the middle and the darkest color of the
flames the game shows the model's own, such as (255, 203, 87), (236, 122, 44) and (194, 69, 31). On the wall beside them, at three spots,
the game's color is the room's in the red light with the model's firelight added at 1.1 of its strength, which breathes between 0.8 and
1.2.

`along-the-hallway.clip.webp` was made at commit c97d15912b57e1fa087e0c21682b92c28be561e1, and `she-comes-up-from-the-lobby.webp` at
75766a008b97686e08cc5b6e282434c7472ac883, with her put down on the lobby's landing and `move_right` held.
`she-meets-the-fire.clip.webp` was made at commit 04379a08293c50c13b7600fb6c82d64304613c42, the two of the chase before it, all in one way. Made at commit 0844e5329b6129c2300aa5a8d819bc269421e261 by

    godot --path . --resolution 1280x720 --write-movie FRAMES/frame.png --fixed-fps 60 --quit-after 1000 -- \
        --start-escape --seed 7351 --route tunnel --no-save --no-title --parent mother

with two stops added to `src/dev/building_walker.gd` for the recording alone (2.5 s within 75 px of the fire's tile, 0.3 s where the
right stairs' door puts her down), then cut with `cut.py`: every third of 60 pictures a second, shown 50 ms, so she goes
`Tuning.WALK_SPEED` in the clip as in the game.
