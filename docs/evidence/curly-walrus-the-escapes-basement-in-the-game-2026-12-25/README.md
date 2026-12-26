# The escape's basement in the running game

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/`): the model of
`docs/evidence/curly-walrus-escape-basement-2026-12-24/`, installed.

**Claim.** The game draws the basement, its steam and its rat as in the pictures the player approved. What lies on the floor is under
her, and one sees at every grate whether the way is shut.

**Limits.** The game's own walker walks the basement (`--route`), so nobody hesitates: before a grate that blows it presses on and is
held. In `one-blow` and `the-rat-waits` she only stands. The rims round the steam and the rat, the letters over her and the line of text are the game's own signs. The lobby, whose drawings
are old, is left out: she comes through its door in the dark in which the first clip begins.

| Picture | What to look at |
|---|---|
| `from-the-stair-to-the-exit.clip.webp` | The whole way. The rat sniffs on the first grate and crosses, the second blows as she has passed it, and the third is over as she comes to it |
| `one-blow.clip.webp` | She stands before the first grate, which rests the shortest of the three (0.8 s): one blow from its first wisps to the bare grate, and the next one coming up |
| `the-rat-waits.clip.webp` | The rat on that grate, its nose up and down until it sets off. Twice as large as on the screen, in hard pixels |
| `the-way-is-shut.webp` | The third grate at its fullest, she before it, and the second one warning |
| `at-the-puddle.webp`, `at-the-bricks.webp`, `at-the-exit.webp` | The three stretches, the father at the bricks |

**Its pace is the game's:** 120 frames of the movie are 2.00 s on the game's own clock at the top of the screen, and the readout beside
the picture gives her 124.2 px a second, `Tuning.WALK_SPEED`. A clip shows every third of 60 frames for 50 ms.

Made by

    godot --path . --resolution 1280x720 --write-movie FRAMES/frame.png --fixed-fps 60 --quit-after 900 -- \
        --seed 7351 --no-save --no-title --parent mother FLAGS

and cut with `cut.py` of `docs/evidence/curly-walrus-the-escapes-rooms-in-the-game-2026-12-25/`:

| Picture | At commit | FLAGS | Frames and box |
|---|---|---|---|
| `from-the-stair-to-the-exit` | a315e90a65b6c54bb1795c64efe78f5f46cace54 | `--route tunnel --start-escape lobby` | 48 to 321, 340,60,940,620 |
| `one-blow` | the same | `--start-escape basement --walk 0.2n` | 234 to 540, 460,60,900,480 |
| `the-rat-waits` | the same | the same | 12 to 102, 600,120,900,340, each pixel made four |
| `the-way-is-shut` | a34c926d18f7c91a16285600ca40e7268adffed9 | `--route tunnel --start-escape basement` | a still |
| `at-the-puddle`, `at-the-exit` | the same | `--route tunnel --start-escape lobby` | stills |
| `at-the-bricks` | the same | one step aside onto them, added to `src/dev/building_walker.gd` for the recording alone | a still, the father |
