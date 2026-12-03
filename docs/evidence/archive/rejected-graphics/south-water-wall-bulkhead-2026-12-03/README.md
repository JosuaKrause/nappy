# The bulkhead's illustrated transfer, taken out of service 2026-12-03

**What this is.** `bulkhead.png`, the 32×32 illustrated transfer the default bake drew the
southern bulkhead from (`art/illustrated/svg-transfer/tiles/bulkhead.png`): one flat course of
stone 22 rows deep, transparent below it but for a one-pixel contact shadow, so the south water
showed through at its foot.

**Why it left `art/`.** The player asked for a wall about a tile high between the promenade and
the water, the water no longer reaching the street, and for the Voronoi cells about half the size
(inbox #1949 in coral-osprey). `art/tiles/bulkhead.svg` is now that wall: an opaque tile, the
coping on top and the wall's face below it, the water beginning on the row south of it. A transfer stands in for its
own SVG's subject, and this one drew the course of stone the wall replaced, so kept in `art/` it
would have put the old edge back in every default bake. No illustrated transfer of the wall
exists: one needs a host with an image generator (the illustrated-png skill), so both bakes draw
the wall from its SVG.

**Not a verdict on the picture.** The player did not reject its look; what changed is the subject.
It is kept here as the archive keeps artwork removed from `art/` after it shipped, and is not
visual guidance for the wall's transfer.

**Provenance.** The registered tile this was made from is
`docs/evidence/style-transfer-tiles-2026-09-12/registered/tiles/bulkhead.png`; the transparent
foot was cut by `docs/evidence/amber-puffin-in-the-game-2026-11-25/bulkhead-foot.py`.
