# The trailer

**What the player gets:** `tools/trailer.sh` renders the trailer from the game in Rust, the same at every render.

**What there is:** the shots, their order, fades, captions and music are in `tools/trailer/shots.json`, and each shot but the titles is a staged scene, `scene-recipes/trailer-*.json`. The trailer of 2026-10-18 is published. Its scenes, captions and order do not change here.

**What it takes:**
- Each scene is played on the page and pictured step by step, by the means of the item beside this one. The game in Rust plays the scenes by their script and without a screen today.
- What the shots ask for works there: the parent, the start after some time, the zoom out from her doorstep over the whole city.
- `--check`, which renders a shot twice and compares, stays.

**Done when** every shot renders, twice the same, and the whole is laid beside the published trailer for the player to look at.
