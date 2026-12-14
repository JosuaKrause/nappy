# Check whether the grass pictures run in step along a row, and fix it if an eye sees it

`src/visuals/ground_layers.gd` picks one of its 8 grass pictures (`GRASS_VARIANTS`) for a tile with `posmod(hash("grass:%d:%d:%d" % [city_seed, tile.x, tile.y]), GRASS_VARIANTS)`, the same roll that gave the delivery truck two colors of four in the probe `docs/evidence/amber-plover-plans-2026-12-14/probes-opus/run-6.txt`: a string's hash modulo 2, 4 or 8 follows the sum of its letters, and in a row only the last number changes. The probe measured that the number 33 leaves 1 when divided by 8 too, so the grass pick may run in step along a row. The damage pick of the same file has 6 pictures (`DAMAGE_VARIANTS`), where only odd and even run in step.

**Not checked:** whether an eye sees it on the ground. The first step is to measure how the 8 pictures follow each other along a row and a column over a few cities, and to look at a picture of a stretch of grass. If it does not show, the item is closed with that measurement as its record; if it does, the roll is made with a seeded `RandomNumberGenerator` as the plan of the entry amber-plover does for its truck, never `hash(...) % count`.

**What is judged:** a stretch of grass that does not repeat its pictures in a visible pattern along a row.
