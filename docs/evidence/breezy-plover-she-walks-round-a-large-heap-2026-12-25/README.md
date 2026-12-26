# She walks round a large garbage heap

For the queue entry breezy-plover, the large garbage heap has a body (its record is `docs/decisions/2026-12-24-breezy-plover.md`).

**Claim.** From day 12 a large heap stops her, and she goes round it on its own sidewalk: on an upper sidewalk, on a lower one, where it
goes on under the roof's edge, and beside a street running up. **Limits.** City 401 on day 12, at places a probe picks, the keys pressed by
the probe: she walks along the wall until she is stopped, 2 seconds in all, and then round. The screen's own furniture is hidden. What
walkers do at a heap is counted in the record and not shown by these. Looked at on a computer and not on a phone.

| File | What it shows |
|---|---|
| `she-goes-by.webp` | Her beside the heap, the three sidewalks next to each other |
| `upper.clip.webp`, `lower.clip.webp`, `beside.clip.webp` | The walk at the game's own pace: 60 pictures drawn for each second of the game, every third shown for 50 ms. The probe counts the same time in the game's ticks (4.5 s and 272 pictures on the upper sidewalk) |

**Where from:** commit 05da8683f3938da12ed6d0a98f0cde639a3d4fe7, in the pull request that closes breezy-plover.

## Make it again

```bash
# once each with SIDES=upper and lower at AT=1, and SIDES=beside at AT=2; the `CLIP` lines give the first and the last picture
SEED=401 DAY=12 SIDES=upper AT=1 WATCH=5 godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 60 \
        res://tests/tests.tscn -- probes/breezy_plover_past_a_heap.gd
uv run python docs/evidence/sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23/cut.py --frames <folder> --out upper.clip.webp \
        --from 389 --to 661 --box 340 180 1060 500 --quality 62   # beside: --box 420 90 860 600
```
