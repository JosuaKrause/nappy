# The man who shouts is an old man who rants

For the queue entry curly-walrus. The player on the man in the game before (inbox #2809 in grassy-pelican): "I like the old take with a hooded bearded gray haired old man
ranting about. right now they look young but with gray hair and flailing their arms around instead of ranting".

**Claim.** An old man by his shape, after the old drawing: tall and thin, a hood up, a short gray beard, one long worn coat in one dark brown. He rants
with his mouth, his head and one hand beside it, while his noise is loud, and mutters between.
**Limits.** `old-drawing-before-and-new.png` is put together from the pictures over a clean street of the game; the clips are the running game's. His feet are
measured in the model. Going up or down the screen the camera shortens a step and a foot slides five pixels of it, as every walker's of the crowd does.

| Picture | What to compare |
|---|---|
| `old-drawing-before-and-new.png` | Front, side and back, as large as on the screen: the old drawing, the man in the game before, the new one ranting |
| `in-game-upper.webp` | Eight seconds of the running game, a picture every 50 ms: he walks his beat, rants while his noise is loud, mutters between. He covered 240 pixels in 8.00 seconds of the game's clock, his own 30 a second |
| `in-game-left.webp` | The same on the left sidewalk of a street running up: his face and his hand from the front, his hand from behind |
| `leaf-blower-in-game.webp` | Four seconds of the man with the leaf blower: he sweeps the tube, and there are no leaves on the ground or in the air |

## What each part is for

| Part | What it does | So |
|---|---|---|
| Hood, of the coat | keeps wind and rain off his head and neck | close round the head, open round the face, down into the collar, the coat's own dark brown |
| Heavy coat | keeps him warm outdoors all day | to under the knees, so that he can walk; straight from the shoulders, since he is thin under it; it hangs open, he has no cord or buttons left |
| Patches at the elbows and between the shoulders, a frayed hem | where a coat wears through | in another brown |
| Beard, moustache, wisps at the brow | nobody has cut them for long, he pulls at them | gray, uneven, to the collar; the beard goes with the jaw |
| Cheeks and eyes | he eats little | hollow, the eyes in dark sockets |
| His left hand | he says it with the hand: a fist, then a finger | beside his head from every side, never before his face, and down between rants |
| His right hand | holds the coat to him | at its edge, at rest |
| Feet | he shuffles | flat, 1.3 pixels off the ground, 30 pixels to two steps (the crowd's 34.9) |

## His pictures

`walk` is a walk of 32 in which he mutters, `rant` two walks in which he rants. Each begins and ends in the same stance, so at the end of any walk either
can follow; `Rant` in the game says which, by the beat of his noise.

## Make it again

From the root of the repository, with Blender 5.2.5 as `blender`; `DIR` is a folder outside it. Made on f6cc35f65c8113e9e500ae975b9ca7d5d8197d26 (main) and what followed it on the branch.

```bash
here=docs/evidence/curly-walrus-the-old-man-who-rants-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures
SHOTS=DIR/stills PLACES=upper MEN=homeless_yeller CLIP=8 godot --path . --resolution 1280x720 --fixed-fps 60 \
        res://tests/tests.tscn -- probes/curly_walrus_two_men_shots.gd
uv run python $here/first.py --pictures DIR/pictures --old DIR/old --street DIR/stills/homeless_yeller-upper-empty.png --feet 200 --out $here
uv run python $here/clip.py --stills DIR/stills --start homeless_yeller-upper --box 0 60 440 290 --out $here/in-game-upper.webp
```

`old_man.py` is the man; the body, the camera and the renderer are those of `curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24`. `DIR/old` holds
the drawings `art/events/yeller_{front,side,back}.svg` as they were before 53db90f211aaffa6684be82e6751e2eae688d3bc, rastered at scale 1 by the engine.
