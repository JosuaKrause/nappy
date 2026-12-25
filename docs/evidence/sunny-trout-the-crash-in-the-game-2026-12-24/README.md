# The car crash in the game, its drivers arguing

For the queue entry sunny-trout and step 4 of curly-walrus. The player: "broken cars look good. people in those scenes should do things,
though. [...] the people from the car crash should look like they're arguing" (inbox #2333 in pebbly-otter), their yes to the drivers in
inbox #2343 in amber-lemur, and "the car crash single pedestrian lane on each side is fine" (amber-lemur).

**Claim.** The clips are the running game: a crash the day itself stood, with the day's crowd and light, and she walks past it by the keys.
**Limits.** One city, one crash on each kind of street. Her thought and the HUD are taken off, and nothing can end her day.

| Clip | What it shows |
|---|---|
| `past-the-crash-street-up.clip.webp`, `past-the-crash-street-across.clip.webp` | She walks past on a sidewalk, by day |
| `past-the-crash-street-up-dusk.clip.webp` | The same at the end of the day's light |

Each picture shows for 50 ms, at twice the size of the game's pixels. The clips run at the game's own pace: she walks 124.2 px a second in
them, measured from her places in the clip, and in the game (`Tuning.WALK_SPEED`).

| Comparison | What to compare |
|---|---|
| `arms.png` | The sleeves of the two who look on, before in the upper row and now in the lower, with those of the drivers and of a walker of the crowd at the right. Seven times the game's pixels. |
| `steam.clip.webp` | How fast a puff rises: at the left the clip the player called too slow, at the right the crash now, both at the game's speed. |

## The models

- `crash.py`: the two cars nose to nose, what lies on the road, and the steam. The cars are those of
  `brisk-toad-blender-crashed-cars-2026-12-14`, 1.9 times the model, the size of the crowd's cars.
- `people.py`, `scene.py`: the two drivers, their argument and the two who look on, from pull request #2342 (`refs/pull/2342/head`,
  e1f63166199796c7e1ffd30a2b0dc895f1b7af64), which drew them first and shows them at that size. The arms of the two who look on are held clear of the
  coat here (`arms.png`: before and now, beside the drivers and a walker of the crowd), and so is the blue driver's hand on his chest.
- `compare.py`: makes `arms.png` and `steam.clip.webp`, the steam of #2342's clip beside the steam now, both at the game's speed. Where the two who look on stand in the
  game is `CarCrash`'s.
- `render.py`, `pieces.py`: the pictures of the cars, the road, the steam and the long shadow. Both scripts come from pull request #2765
  (fc2b21fa1), which holds the works fence and the crane.

The cars lie along the street they drove on, as in #2342's clip. They are 7 further to their own sides and turned 5 degrees more than there,
since the game's roads are wider (`ALONG`, `ASIDE` and `TURNED` in `crash.py`).

| Ground of the cars, in pixels | Across the street | Along the street | Left at each curb |
|---|---|---|---|
| Street running up, a road of 128 | 102 | 82 | 13 |
| Street running across, a road of 96 | 66 | 126 | 15 |

The page is 517 by 584 pixels, 1.2 MB in memory: 54 pictures of the cars, the road, the steam and the shadow, and 46 of the people with their 46 shadows.

## Make it again

`tools/render-models.sh car-crash` renders the pictures with Blender 5.2 and installs them; `--check` compares them with the installed ones.
The clips, made on this branch, from the root of the repository, `DIR` a folder outside it:

```bash
SHOTS=DIR CLIP=66 DAY=6 WAY=up SIDE=high AT=6 godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/sunny_trout_past_the_crash.gd   # WAY=across SIDE=low AT=1, and DAYLIGHT=0.05 for dusk
```

The first 56 pictures of each are the clip, cropped to the crash and her way past it, at commit b1454ed38f58d23e2298337f52523676741d4591
(`refs/pull/2797/head`), city 4242.
