# The escape's basement in the running game

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/`): the model of
`docs/evidence/curly-walrus-escape-basement-2026-12-24/`, installed.

**Claim.** The game draws the basement, its steam and its rat as in the pictures the player approved. What lies on the floor is under
her, and one sees at a grate whether the way is shut.

**Limits.** The game's own walker walks the basement (`--route`), so nobody hesitates: before a grate that blows it presses on and is
held. The rims round the steam and the rat, the letters over her and the line of text are the game's own signs. The lobby, whose drawings
are old, is left out: she comes through its door in the dark in which the first clip begins.

| Picture | What to look at |
|---|---|
| `from-the-stair-to-the-exit.clip.webp` | The whole way. The rat crosses at the first grate, the second blows as she has passed it, and the last puffs of the third drift off before her |
| `one-blow.clip.webp` | She is held at the third grate until its steam is over |
| `the-way-is-shut.webp` | The third grate at its fullest, she before it, and the second one warning |
| `at-the-puddle.webp`, `at-the-bricks.webp`, `at-the-exit.webp` | The three stretches, the father at the bricks |

**Its pace is the game's:** 120 frames of the movie are 2.00 s on the game's own clock at the top of the screen, and the readout beside
the picture gives her 124.2 px a second, `Tuning.WALK_SPEED`. A clip shows every third of 60 frames for 50 ms.

Made at commit a34c926d18f7c91a16285600ca40e7268adffed9 by

    godot --path . --resolution 1280x720 --write-movie FRAMES/frame.png --fixed-fps 60 --quit-after 900 -- \
        --seed 7351 --no-save --no-title --route tunnel --parent mother --start-escape basement

(`one-blow`, `the-way-is-shut`), with `--start-escape lobby` for the way from the stair, the puddle and the exit. For the father at the bricks one
step aside onto them was added to `src/dev/building_walker.gd` for the recording alone. Cut with `cut.py` of
`docs/evidence/curly-walrus-the-escapes-rooms-in-the-game-2026-12-25/`: frames 48 to 321 and 60 to 258, the box 340,60,940,620.
