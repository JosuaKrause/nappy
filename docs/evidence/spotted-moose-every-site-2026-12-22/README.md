# Every site of a city's street fixtures, marked on its map

**Claim.** With every kind handed in, this is where the hydrants, mailboxes, newspaper boxes, bicycle stands, bins, lamps and lights of a city stand, on blocks
of today and on longer ones, and how many there are in 18 cities.

**Limits.** A drawing of what the probe prints, not of the game: the marks are far larger than the things, and the game lays only what the legend says is in it. One city is
drawn, seed 505050. The counts are of 18 cities (505050 and 13 on each).

**Source.** Commit `217056db4f6d9afe150fe0357348fa1712767268` of `feature-spotted-moose-the-owner-sites-every-street-fixture`.

| File | What it is |
|---|---|
| `every-site.png` | The city 505050 on the game's blocks, 10 by 10 tiles |
| `every-site-block-10x12.png` | The same seed with `--block 10x12` |
| `counts.txt` | The probe's `LAY`, `COUNT` and `SIDES` lines of both runs |
| `draw.py` | Draws a picture from the probe's lines |

```bash
SITES_CITIES=18 tools/test.sh probes/spotted_moose_sites.gd > sites.txt      # SITES_BLOCK=10x12 for the second
uv run python docs/evidence/spotted-moose-every-site-2026-12-22/draw.py sites.txt "a title" every-site.png
```
