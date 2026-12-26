# One script cuts a clip from the movie

**What there is:** `tools/clip.sh` makes a clip from a burst, with the burst's own times. A clip cut from Godot's movie has no tool; the pattern is the `cut.py` of `docs/evidence/golden-pelican-the-fire-truck-at-real-size-2026-12-24/`.

**Proposed, not asked for:** a script under `tools/` that takes a movie written with `--write-movie` at 60 pictures a second and shows every third picture for 50 ms, crops it, and writes the `.clip.webp` within the size cap (**cli-tools**, **session-captures**).

**Built when:** the script makes a clip that plays at the game's pace (she walks as many pixels a second in the clip as in the game), the catalogue of **using-tools** names it, and **session-captures** names it in place of the `cut.py`.
