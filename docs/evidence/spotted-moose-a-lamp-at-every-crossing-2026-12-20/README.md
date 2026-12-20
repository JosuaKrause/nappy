# A street lamp at a corner of every ordinary crossing, by day

**Claim.** At an ordinary crossing one lamp stands at one corner, its foot behind both road edges and its arm over a road; she is drawn behind its shaft when
her feet are north of its foot and in front of it when they are south; a crossing of the main road and the end of a precinct have none.

**Source.** Commit `0e7bf8678feb03188b009034228b74b4046e055a` (kept by `refs/pull/PRNUM/head`), step 2 of spotted-moose, "a lamp stands at a corner of every ordinary crossing".

**Limits.** Seeds 4242 and 4, by day, on days 2, 3 and 4, at the window's 1280 by 720, where the world is drawn at twice its size. The lamps are unlit: no lit picture is
drawn yet. The dev flag `--invincible` holds the meter and the clock, so neither is a reading. The walks are scripts, not a person's. The stills show a handful of
crossings; that every ordinary crossing has its lamp is held by `tests/test_street_fixture_plan.gd`, not by a picture.

## The files

Each still is `tools/shot.sh <file> <seconds> --player-view --invincible` with the flags below.

| File | Flags and seconds | What it shows |
|---|---|---|
| `west-arm-and-pigeons.png` | `--seed 4242 --day 3 --walk 1.0s1.8w`, 5 | A lamp facing west on the near side of the road, an event beside it: the pigeons she has just scared up |
| `east-arm-behind-the-shaft.png` | `--seed 4242 --day 3 --walk 1.05s1.72e`, 4 | A lamp facing east, the stroller behind its shaft |
| `east-arm-in-front.png` | `--seed 4242 --day 3 --walk 1.35s1.72e`, 4 | The same lamp, she and the stroller in front of it |
| `south-arm.png` | `--seed 4242 --day 2 --walk 1.0s2.0w4.2n`, 8.6 | A lamp facing south, she in front of its foot going up the screen |
| `north-arm.png` | `--seed 4242 --day 4 --walk 1.0s1.6e6.0s1.1e`, 11 | A lamp facing north, the stroller behind its shaft and a walker in front |
| `precinct-end.png` | `--seed 4 --day 3 --walk 1.0s2.2w`, 5 | The end of a precinct, its posts in the paving and no lamp at the crossing |
| `main-road.png` | `--seed 4242 --day 3 --spawn signal`, 2 | The main road's crossing with its traffic lights and no lamp; the next crossing to the east has one |
| `through-a-lamp.mp4` | `--seed 4242 --day 3 --press snapshot_burst 2.5 --walk 1.28s1.9e0.17s1.7w`, 8 | She walks east behind the lamp, turns south and comes back west in front of it: the burst's frames at its `tools/clip.sh` rate |
| `through-a-lamp.gif` | the same burst | Frames 3 to 20, the middle 400 by 300 px, 90 ms each (the burst's own spacing), for a page that plays no video |

## How much of her a lamp covers

Counted on the pictures, pixels at least half opaque, the lamp laid over her and the stroller at every offset within 60 px, the worst kept. The shaft is 4 to 6 px wide and
widens to 13 at the foot; seen from the side her own picture is hardly wider.

| She goes | Her and the stroller, px | Most covered, px | Her alone, px | Most covered, px |
|---|---|---|---|---|
| East or west | 1113 | 310 (28%) | 414 | 274 (66%) |
| Down the screen | 792 | 386 (49%) | 419 | 288 (69%) |
| Up the screen | 674 | 313 (46%) | 417 | 291 (70%) |

That is the worst offset only, exactly behind the shaft: walking across it she is past it in about a fifth of a second.

## What it costs

`tools/run.sh --player-view --seed 4242 --day 3 --invincible --frame-record --walk 1.0s4.0e8.0w5.0e --after 19 --quit-when-still 2`, in the window, vsync off, the first 1.5 s
dropped, three runs each taken in turn with main (`40040b72b0e9f4358693f7b3309807704cbad030`). The load before each run was 2.0 to 2.8 over 24 cores, another Godot run among it.

| | Main | With the lamps |
|---|---|---|
| Draw calls a frame, mean | 294.2, 294.4, 294.5 | 298.0, 297.9, 298.0 |
| An update of the scenery near the camera, 95th percentile of frames, ms | 0.92, 0.97, 0.93 | 1.09, 1.08, 1.18 |
| The frame, median, ms | 10.2, 11.6, 10.7 | 13.2, 11.3, 18.5 |
| The frame, 95th percentile, ms | 21.8, 24.0, 22.2 | 24.5, 23.1, 25.5 |

**The frame's median does not measure the lamps.** The branch with the lamps laid and not drawn read 12.6, 12.8 and 18.8 ms right after it had read 13.5, 13.5 and 19.3 with them
drawn. Part of the rest is a different moment: the lamps' ground moves the pigeons at the crossing beside home by one tile, from (2416, 2704) to (2384, 2736), so on this walk she scares
them up and their flight is drawn (1.4 event drawings a frame, with the lamps drawn or not, against 0.7 on main). The lamps' own part, drawn against not drawn, is about 2.5 draw calls and 0.2 ms
of each scenery update, of which there are about eight a second while she walks.

Footprint: 10 files, under 2.8 MB.
