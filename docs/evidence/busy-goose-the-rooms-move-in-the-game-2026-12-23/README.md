# The rooms behind the windows move, in the game

For the entry busy-goose. **Claim:** in the running game something moves behind some windows of the houses: here a shadow on the shower's
curtain, a television's light in the two windows of one room, and a pot on the stove, by day.

**Limits.** One street of one city. The cat, the open window's curtains and a light that goes on or off are not in it; the light changes minutes
apart. The clip is cut out of the recording at the game's own size, without its sound.

| File | What it shows |
|---|---|
| `day.webp` | The street as the day begins, 20 s, 50 ms a picture |

Recorded from 2c0ad3d77 (`git rev-parse` gives 2c0ad3d7733cf8990c41493bac8ec7a0b707b3c2) with the game's movie writer, one frame after another at 60 a second:

```bash
tools/record.sh --out rooms-day.mp4 -- --seed 4 --day 2 --spawn arterial --walk 0.5s --invincible --no-title --after 23
```

The place is seen in play with `tools/run.sh --seed 4 --day 2 --spawn arterial --invincible --no-title --no-save`.
