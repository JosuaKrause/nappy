# The harbor's water and its splash up the sea wall, prerendered

A trial to look at, for the water at the south in the queue entry curly-walrus; nothing of it is in the game. The player asked for the
harbor's water and its splash up the bulkhead made by hand in the style of the burst water main, prerendered, from today's water or as a
direct new render (inbox #2833). This is the direct new render.

**Claim.** `bridge-first.webp` and `corner-first.webp` show the running game at the promenade beside the bridge and at the city's corner, in
the screen's own pixels: the new water above, today's below, the same place in the same seconds. `bridge-first-close.webp` and
`corner-first-close.webp` show less of it twice as large, in hard pixels. Waves run at the wall at a slight angle and are thrown back. Where
one runs up the wall the whole water rises there, and it throws a splash that falls back, leaves foam and wets the stone.

**How it is made.** `harbor.py` holds one set of waves on deep water and mirrors it at the wall. Everything else follows from it: the splash
leaves the wall wherever the water rises fast, and faster where it rises faster; each drop flies and falls; foam is made where drops land and
where crests are sharpest, and goes with the water; the stone is wet wherever water or a drop was, and dries over 9 seconds. No Voronoi
pattern is in it. The colors are one ramp from deep blue (`1b4058`) over the sky's gray blue (`7fa3b0`) to the burst water main's white
(`f7f7f2`). The light is daylight.

**The loop.** 96 pictures of 50 ms, 4.8 seconds. A picture is 320 px of wall, and the stretch beside it shows the same water 1.2 seconds
later and still joins without a seam, so the water repeats after 1280 px, twice what a screen of 640 px shows. The last picture and the first
differ as much as any two that follow each other (6.24 of 255 in a range of 5.78 to 7.04), and two stretches differ at their join as two
columns inside one do (at most 3.85, inside at most 5.04).

**Its surges.** In one stretch, the columns of 320 where water or splash stands over 12 px up the wall, for each 0.4 seconds of the loop: 3, 0,
0, 0, 29, 48, 22, 0, 6, 21, 9, 4. Half of the time the edge is no more than 5 px over the wall's foot; the highest drop is at 24.

**What it takes in memory**, for the 126 px of water the game's view reaches, with 10 to spare, and 28 px of wall. The water's colors lie on one
ramp, so one value a pixel is enough with a small shader that looks the color up; the wall's part needs two.

| | Water | Wall | Together |
|---|---|---|---|
| 320 px wide, 4.8 s (the clips) | 4.2 MB | 1.7 MB | 5.9 MB |
| 160 px wide, 4.8 s (`--wide 160`) | 2.1 MB | 0.9 MB | 2.9 MB |
| 320 px wide, 9.6 s | 8.4 MB | 3.4 MB | 11.8 MB |
| 320 px wide, 4.8 s, in full color with no shader | 16.7 MB | 3.4 MB | 20.2 MB |

The narrow one was made and looked at: it joins as well, but the same crest is then seen four times on a screen, climbing it in steps.

**Limits.** The pictures are laid over today's water by a probe that also puts her there; she stands still. The day's people, cars, events and
street trees are taken off. A computer's window of 1280 by 720, by day. The shader of the table does not exist; the figures are counted from
the sizes. The loop is shorter than the stone takes to dry, so the stone the waves reach never dries whole. The clips are pressed hard to stay
under the size a file here may have, which softens the small drops.

Made on 310562e91570983667d45ba49f6ce0bcb5b5febd, seed 4242, day 1, from the root of the repository, this folder as `HERE`:

```sh
uv run --no-project HERE/harbor.py --out PICTURES
cp HERE/shots.gd tests/probes/shots.gd   # taken away again afterwards
SHOTS=FOLDER PICTURES=PICTURES CLIP=96 godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
uv run --no-project HERE/clips.py --shots FOLDER --out HERE
```
