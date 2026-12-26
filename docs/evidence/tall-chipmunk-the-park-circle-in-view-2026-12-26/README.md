# The trailer's park circle, seen over the whole shot

`park-circle.clip.webp` is the trailer's "Finally, she sleeps" shot as `scene-recipes/trailer-park-circle.json` plays it, without the trailer's caption. **What it shows:** no tree stands in front of her or the pram at any of its 54 pictures, both stay inside the picture, and no playground or ground outside the scene comes into view. **Its limits:** one picture every tenth of a second, at half the game's size, from one machine's rendering.

**Where:** commit 72f8a965cb56eaa2b347756dd8a3cf9337b69ab2, on the branch of `refs/pull/2954/head`.

**How:** Godot's movie writer (`--write-movie`, `--fixed-fps 60`) with the flags `tools/trailer.sh` gives the shot (`--player-view --no-save --no-focus-pause --recipe scene-recipes/trailer-park-circle.json --recipe-mode scripted --after 6.49`), the recipe's seed 11. Kept: every sixth picture from 0.8 s to 6.1 s of the movie, which is the trailer's cut (`in` 0.8, `length` 5.3), scaled to 640x360 and shown 100 ms each, so it runs at the game's pace.

**Why:** a tree that covers her for part of a second falls between a handful of stills; this is looked at picture by picture when the scene's start, walk or camera changes.

Footprint: 2 files.
