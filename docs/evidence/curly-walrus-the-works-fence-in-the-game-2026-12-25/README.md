# The fence round street works, as the running game stands it

For the queue entry curly-walrus, step 4: the fence that shuts a pedestrian street is drawn from its model.

**Claim.** The fence stands where the day put it, over the whole width of its street; she is stopped at its outer feet from both sides and on both kinds of
street, and is before or behind each part by where it stands. **Limits.** Two cities on day 1, by day and at dusk, one still each. The crowd, the
day's other events and the street trees are taken off, so that nothing still drawn the old way stands beside it. The street running
across has a house on its upper side alone: its lower side is a quiet square, the gray six-sided stones, which she can walk onto and so
round the fence. That is the street's own way round, not a gap the fence leaves.

| Picture | What it shows |
|---|---|
| `street-across-upper-side.webp` | A street running across. She has walked against the mesh on the upper side: the sign, whose feet are nearer than hers, is before the stroller |
| `street-across-lower-side.webp` | The same street, lower side: the last foot is before her, the one above behind the stroller |
| `street-up-from-below.webp` | A street running up. She stands before the lower row |
| `street-up-from-above.webp` | The same from the other side: she and the stroller are behind the upper row, seen through its mesh |
| `street-across-at-dusk.webp`, `street-up-at-dusk.webp` | The first and the third with the day's light at its end |

She is stopped 94 px from the middle of the ground on a street running across (72 to its outer feet) and
69 px on one running up (46.5 to its outer feet).

**How.** Taken on main with this change, on the merge 1aea0d0dab9d292a032e0e5c3e15185d9c20d075 plus the shadows' move to the page of all shadows.
The four by day were taken again with main at 96ca4feb245ba44371554dce4884811c3af7b30e merged in and the fence on the street's own page: the fence
stands in the same places and no point differs by more than the format loses.

```bash
SHOTS=DIR ROW=works_fence PRESSED=1 ON_SEED=1 ONLY=paved-across-upper godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/curly_walrus_the_burst_water_main_in_the_game.gd
uv run python tools/evidence_picture.py --crop 200,0,800,720 DIR/paved-across-upper-pressed-0000.png street-across-upper-side.webp
```

`ONLY` is `paved-across-upper` and `paved-across-lower` on seed 1, `paved-up` and `paved-up-from-above` on seed 5; at dusk with
`LIGHT=-dusk DAYLIGHT=0.05`. The probe also prints the draw calls the fence takes.
