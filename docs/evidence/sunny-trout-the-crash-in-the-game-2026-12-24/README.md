# The car crash in the game, its drivers arguing

For the queue entry sunny-trout and step 4 of curly-walrus. The player: "broken cars look good. people in those scenes should do things,
though. [...] the people from the car crash should look like they're arguing" (inbox #2333 in pebbly-otter), their yes to the drivers in
inbox #2343 in amber-lemur, and "the car crash single pedestrian lane on each side is fine" (amber-lemur).

**Claim.** The clips are the running game: a crash the day itself stood, with the day's crowd and light, and she walks past it by the keys.
**Limits.** One city, one crash on each kind of street. Her thought and the HUD are taken off, and nothing can end her day.

| Clip | What it shows |
|---|---|
| `past-the-crash-street-up.webp`, `past-the-crash-street-across.webp` | She walks past on a sidewalk, by day |
| `past-the-crash-street-up-dusk.webp`, `past-the-crash-street-across-dusk.webp` | The same at the end of the day's light |

Each picture shows for 50 ms, at twice the size of the game's pixels.

## The models

- `crash.py`: the two cars nose to nose, what lies on the road, and the steam. The cars are those of
  `brisk-toad-blender-crashed-cars-2026-12-14`, 1.9 times the model, the size of the crowd's cars.
- `people.py`, `scene.py`: the two drivers, their argument and the two who look on, from pull request #2342 (`refs/pull/2342/head`,
  e1f63166199796c7e1ffd30a2b0dc895f1b7af64), which drew them first and shows them at that size. The arms of the two who look on are held clear of the
  coat here (`arms.png`: before and now, beside the drivers and a walker of the crowd), and so is the blue driver's hand on his chest.
- `compare.py`: makes `arms.png` and `steam.webp`, the steam of #2342's clip beside the steam now, both at the game's speed. Where the two who look on stand in the
  game is `CarCrash`'s.
- `render.py`, `pieces.py`: the pictures of the cars, the road, the steam and the long shadow. Both scripts come from pull request #2765
  (fc2b21fa1), which holds the works fence and the crane.

| Ground of the cars, in pixels | Across the street | Along the street |
|---|---|---|
| Street running up, a road of 128 | 128 | 46 |
| Street running across, a road of 96 | 82, so 7 to each curb | 72 |

The page is 671 by 408 pixels, 1.1 MB in memory: 54 pictures of the cars, the road, the steam and the shadow, and 46 of the people with their 46 shadows.

## Make it again

`tools/render-models.sh car-crash` renders the pictures with Blender 5.2 and installs them; `--check` compares them with the installed ones.
The clips, made on this branch, from the root of the repository, `DIR` a folder outside it:

```bash
SHOTS=DIR CLIP=100 DAY=6 WAY=up godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/sunny_trout_past_the_crash.gd   # WAY=across, and DAYLIGHT=0.05 for dusk
```
