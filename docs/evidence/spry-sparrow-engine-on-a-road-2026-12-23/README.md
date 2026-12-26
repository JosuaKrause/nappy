# spry-sparrow: the fire engine stops where the road ends

One burning building on a pedestrian street (city seed 15, day 3), and where its fire engine goes. She stands beside the fire by hand in all three, nothing else is placed, and she cannot lose (`--invincible`).

- `pedestrian-street-engine-before.png`: what the game did before pull request #2732, 7 seconds in: the engine drove up the paving and parked in front of the building. Made on the branch with its rules for the engine switched off (its stop the kerb across from the fire, its road not cut at the paving).
- `pedestrian-street-engine-now.png`: the branch, at the same moment: the engine stands on the road beside the pedestrian street, at the line before the crosswalk, 200px from the fire's front.
- `pedestrian-street-engine-drives-in.webp`: the branch, the first six seconds at 20 frames a second (50 ms a frame, equal frames joined): the badge, the engine driving in, the engine parked.

They show where the engine goes for this one fire. They say nothing about how often a fire stands on a pedestrian street; `tests/probes/spry_sparrow_engine_road.gd` counts that, and its figures are in the record `docs/decisions/2026-12-23-spry-sparrow.md`.

Source revision: commit 19320ea007ec750588c20d46661dc065cf99ba87 of pull request #2732 (`refs/pull/2732/head`).

Commands, from this folder's `scene.json` (the recipe's seed, 11, is the run's; the city's is `city.context_seed`, 15):

```sh
tools/shot.sh now.png 7 --recipe scene.json --recipe-mode scripted --player-view --no-save --invincible
tools/record.sh --out engine.mp4 -- --recipe scene.json --recipe-mode scripted --invincible --after 9
ffmpeg -t 6 -i build/records/engine.mp4 -vf "fps=20,scale=640:-1" -c:v libwebp_anim -loop 0 -quality 60 out.webp
```
