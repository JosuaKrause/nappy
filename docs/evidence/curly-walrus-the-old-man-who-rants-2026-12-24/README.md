# The man who shouts is an old man who rants

For the queue entry curly-walrus. The player on the man in the game before (inbox #2809): "I like the old take with a hooded bearded gray haired old man
ranting about. right now they look young but with gray hair and flailing their arms around instead of ranting".

**Claim.** An old man by his shape: a hood up, a gray beard on his chest, a stoop, a heavy coat, short flat steps. He rants with his head, his mouth and one hand.
**Limits.** `old-drawing-before-and-new.png` and `he-rants-going-east.webp` are put together from the pictures over a street of the game (the middle value of
an earlier clip of it), not taken from the running game. His feet are measured in the model, not on a capture.

| Picture | What to compare |
|---|---|
| `old-drawing-before-and-new.png` | Front, side and back, as large as on the screen: the old drawing, the man in the game before, the new one |
| `he-rants-going-east.webp` | Five seconds at 30 pixels a second, a picture every 50 ms: he mutters, rants for two seconds, mutters |

## What each part is for

| Part | What it does | So |
|---|---|---|
| Hood of a sweater worn under the coat | keeps wind and rain off his head and neck | up over the head, open round the face, down into the collar |
| Heavy coat, with a round back | keeps him warm outdoors all day; he carries his years in his back | to under the knees, so that he can walk; seam in front, slit behind for the step, pockets at the hips |
| Beard, moustache, wisps at the brow | nobody has cut them for years | the beard hangs from the jaw and goes with the mouth |
| His left hand | he says it with the hand: a fist beside his head, then a finger at whoever is not there | chest to head height, never over it, and pauses |
| His right hand | holds the coat shut | at the edge of the coat, at rest |
| Feet | he shuffles | flat, 1.3 pixels off the ground, 30 pixels to two steps (the crowd's 34.9) |

## His pictures

A walk of 32 in which he mutters (0 to 31) and two walks in which he rants (32 to 95). Each begins and ends in the same stance, so at the end of any
walk either can follow. His noise beats every five seconds, which at his 30 pixels a second is five of his walks: the loud two belong round the top of the beat.

## Make it again

From the root of the repository, with Blender 5.2.5 as `blender`; `DIR` is a folder outside it. Made on f6cc35f65c8113e9e500ae975b9ca7d5d8197d26 (main) and what followed it on the branch.

```bash
here=docs/evidence/curly-walrus-the-old-man-who-rants-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures
uv run --with numpy python $here/first.py --pictures DIR/pictures --old DIR/old --out $here
```

`old_man.py` is the man; the body, the camera and the renderer are those of `curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24`. `DIR/old` holds
the drawings `art/events/yeller_{front,side,back}.svg` as they were before 53db90f211aaffa6684be82e6751e2eae688d3bc, rastered at scale 1 by the engine.
