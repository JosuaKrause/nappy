# The picture moves further ahead the longer she walks one way (crisp-sparrow, trial)

**Why.** The player: "in general we can let the camera smoothly move so she can see more ahead of her"
(inbox #2728 in silver-bunny). These are what two strengths of the growing lead are judged from, beside
the camera without it.

**Source.** Commit `7d970ecc6dd9cb009c80bcd4e21ccc0ee56c28b7` (`refs/pull/2730/head` holds it). Recorded with `tools/record.sh`, frame-locked.

| File | What it shows |
|---|---|
| `walk-without.webp` | The walk with `--lead-grows 0`. |
| `walk-40.webp` | The same walk with `--lead-grows 40`. |
| `walk-80.webp` | The same walk with `--lead-grows 80`. |
| `walk.json` | The scene recipe: along a street, two short steps aside, up, a stop, about and down. |

**How.** One recording per strength, at her pace of 1.35 times:

```sh
tools/record.sh --out walk.mp4 -- --recipe docs/evidence/crisp-sparrow-lead-grows-2026-12-23/walk.json --invincible --lead-grows 80
```

The whole 12.8 s of each at 20 pictures a second, scaled to the 640x360 world px the game shows, a
label drawn on, saved as an animated WebP at quality 1 to stay under 1 MB.

**Limits.** One seed, one walk. The turns are pressed at once, as a key is. The crowd is the game's own
and is not the same person for person between recordings once the views differ. No events are placed in
this walk, so it says nothing about how one arrives in the picture.
