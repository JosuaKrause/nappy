# The harbor's water worked out live in a shader, its splash all along the sea wall

A trial to look at, the second round of the harbor's water (queue entry curly-walrus); nothing of it is in the game. The player liked the
prerendered first round better than today's water, said that its splash stands at single points and not across the side, and asked whether
a shader could do it instead of megabytes of pictures (inbox #2833).

**Claim.** The clips show the running game, a computer's window of 1280 by 720 by day, 50 ms a picture. In `bridge-live.webp` and
`corner-live.webp` the live water is above, the prerendered first round in the middle and today's below, the same place in the same seconds.
`bridge-live-close.webp` shows the live water twice as large in hard pixels, `bridge-live-long.webp` eight seconds of it. A wave that comes
in at a slant throws its splash along the wall from one end to the other as it runs along it, and between two waves the wall is calm.

**How it works.** Every picture is a small one the renderer draws from the ones before it; `live_water.gd` builds them.

| Picture | Texels | What it holds |
|---|---|---|
| wall | 320 by 42 | how high the water stands at the wall and how fast it rises, now and at 41 moments back, from the waves alone |
| field | 640 by 76 | the water's surface, a texel for 2 by 2 px: height, slope, how it is moved, how sharp its crests are |
| foam | 640 by 30 | what the splash left on the water near the wall, from the wall's picture |
| picture | 1280 by 164 | the water in its few colors, and the splash |
| mark, stone | 1280 by 28 each | when water was last drawn on each px of the wall, and how wet it still is; the mark alone is remembered |

The waves are the first round's 27, as high and as long along the wall. Each is up to a sixth longer or shorter out from the wall and swings
as a wave of its length does on deep water, so they never come round together: nothing repeats in time, and along the wall it repeats after
1280 px, twice a screen. Ten times a second every place of the wall throws a burst as fast as the water rises there; each px of the wall
asks of the last 14 bursts which part of them is there now, so single drops fly and fall. Over 28,539 crests of ten minutes the splash
stands 1.7 px over a crest of 5 to 7 px (the middle one), 3.8 px at 7 to 9 px and 8.1 px over the highest.

**What it takes in memory**: 1.5 MB of pictures on the card and a noise of 65 KB as a file. The first round's pictures are 5.9 MB.

**What it costs.** `cost.gd` on one machine, a GeForce RTX 3080 Ti through a driver that lies over another (D3D12), which gives no time of the
card's own. All numbers are what a frame takes longer than one with no water, in ms, from the mean frame; the range is four runs.

| | 1920 by 1080 | 2532 by 1170, a phone's, one run | in software, no card: 1920 by 1080, and the phone's, a run each |
|---|---|---|---|
| Today's, on every frame | 3.0 to 3.9 | 3.8 | 14.8, 11.5 |
| The live one on every frame | 2.8 to 4.1 | 4.0 | 13.8, 11.3 |
| On every third frame, 20 times a second as in the clips | 0.7 to 1.7 | 1.8 | 6.1, 4.8 |
| The same, a part of it on each of the three frames | 1.0 to 1.6 | 1.4 | 7.3, 8.6 |

Most of the first two columns is what this driver takes for each picture there is, six for either water. The shaders' own share, from
drawing every picture 1500 times over: 10 to 12 microseconds for one drawing of today's water, 6 to 8 for one of the live one.
So one drawing costs about what today's does, and a third of the drawings are needed. **No phone has been measured**, and a phone's card may
weigh the two differently.

**What is lost against the first round.** The drops fly straight up and down and not aside; foam stays with the water it lies on but does not
gather; the finest drops are a px and more wide.

**Limits.** Laid over today's water by a probe that also puts her there; she stands still, and the day's people, cars, events and street
trees are taken off. The clips are pressed hard to stay under the size a file here may have. The clips `bridge-live.webp` and
`bridge-live-close.webp` are of the revision 75b291c56d23e4792de13ed15eeeaaebf17048bc, whose waves still came round after 4.8 seconds.
On this machine's driver the game stood still for good when textures were made after the live water's pictures; the probe reads its
pictures first, and the cause is not known.

Made on the game at 310562e91570983667d45ba49f6ce0bcb5b5febd, seed 4242, day 1, from the root of the repository, this folder as `HERE` and the
first round's (`curly-walrus-the-harbors-water-prerendered-2026-12-25`) as `FIRST`:

```sh
uv run --no-project HERE/noise.py --out HERE/noise.png
uv run --no-project HERE/waves.py --harbor FIRST --out HERE/waves.json
uv run --no-project FIRST/harbor.py --out PICTURES
cp HERE/shots.gd HERE/cost.gd tests/probes/   # taken away again afterwards
LIVE=res://HERE SHOTS=FOLDER PICTURES=PICTURES CLIP=96 godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
uv run --no-project HERE/clips.py --shots FOLDER --place corner --cut 330 272 790 530 --out HERE/corner-live.webp
LIVE=res://HERE FRAMES=200 godot --path . --disable-vsync --resolution 1920x1080 res://tests/tests.tscn -- probes/cost.gd
```

`render.gd` and `beside.py` lay the live water beside the first round at the same moments, with the waves of `waves.py --same`.
