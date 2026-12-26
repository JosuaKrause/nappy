# The two ways out of the city and the edge between them, modelled and in the game

For steps 11 and 12 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/`): the tunnel at the north end of the main road, the bridge at
its south end, the mountainside, the sea wall with its rail and lanterns, and the fence. The player: "in the end nothing in the game should be
flat -- everything should have a blender model for it" (inbox #2736 in amber-marten). What was decided is in the record
`docs/decisions/2026-12-23-curly-walrus-round-rabbit.md`.

**Claim.** A car goes dark a step at a time inside the arch and is gone under it, and drives out of it and over the bridge the same way; she
leaves by both in the escape and nothing ends in view; the mountainside, the sea wall and the fence come round without a seam.
**Limits.** Seed 4242 alone, day 3 by day and near dusk, and the escape. The day's events near her and her thoughts are taken off. In the stills
of the longest lead the camera is held at the distance the game's own reaches as she walks. In the walks along the edge and out of the city she is
led by the probe at her walking speed; in the game she crosses the bridge at a run. The grass beyond the fence is still the old tile.

| Picture | What it shows |
|---|---|
| `tunnel-by-day`, `tunnel-at-dusk`, `tunnel-in-the-escape` | The tunnel, as large as on the screen |
| `bridge-by-day`, `bridge-at-dusk`, `bridge-in-the-escape` | The bridge |
| `both-plates-close` | NORTH TUNNEL and SOUTH BRIDGE, three times as large |
| `last-picture-on-the-bridge` | Where she stands as the escape ends, the camera at its longest lead |
| `mountainside`, `quay-by-day`, `quay-at-dusk`, `corner-north-west`, `corner-south-east` | The edge between, and two corners |
| `clip-cars-at-the-tunnel`, `clip-cars-at-the-bridge` | Cars out of and into the tunnel, and both ways over the bridge |
| `clip-along-the-mountain`, `clip-along-the-quay` | Along the edge, past where the pictures come round |
| `clip-into-the-tunnel`, `clip-out-by-the-bridge` | Both ways out in the escape; in the tunnel the baby's "Zzz" goes dark with her (`walk_in.gd`) |
| `her-thought-goes-dark-too` | The same steps with a thought still over her, four pictures side by side |
| `a-cars-caret-at-the-mouth` | A taxi driving out at her: its nose 69, 60 and 29 px inside. The first has no caret, the full dark ends at 64 (`caret.gd`) |
| `her-mark-and-a-caret-at-the-mouth`, `her-thought-at-the-mouth` | Her exclamation mark, her thought and the caret over a firefight at the wall beside the mouth, over the tunnel's front (`marks.gd`) |
| `the-wall-stays-wet` | A splash on the sea wall, and the same stone a second later, dark in the splash's shape (four times as large; `marks.gd`) |

Clips are 50 ms a picture, in the game's own pixels. Taken on refs/pull/2783/head, on main 5adba71637ac78fd5af885550c14fff47ad2493e. `clip-into-the-tunnel` and
`her-thought-goes-dark-too` are on main e8d361b7d, where she walks 1.35 times as fast.

## How long she has from the caret to the car

`caret_lead.gd`, run without a window (`--headless --fixed-fps 30`) on this branch and on main, seed 4242, day 3: she steps into the
lane of the cars that come out, 14.5 px south of the map's edge, as near as she gets, or 40, and stands there. The same cars struck her on both, on the
same px and at the same speed; the time is from the first tick a car's caret is to be seen until its strike covers her. The first four are of
this branch and main at f6bfb2d5a, the last of both with her quicker walk (main e8d361b7d), which other cars reach her in.

| She stands | Car's speed at the strike | Here | On main |
|---|---|---|---|
| 40 px south | 73 px/s | 1.37 s | 0.13 s |
| 40 px south | 106 px/s | 1.00 s | 0.13 s |
| 14.5 px south | 39 px/s | 1.47 s | none |
| 14.5 px south | 64 px/s | 1.10 s | none |
| 40 px south | 42 px/s | 2.03 s | 0.27 s |

In the last run one more car was past the mouth when she stepped before it, and struck her at once on both. On main the portal
covers the caret until the car's middle is out from under it. The fastest car (185 px/s) that did not brake for her would
leave her 0.4 s here by its way alone, from the end of the full dark to her at 14.5. Her own exclamation mark and the horn are as on main.

## The player's words on both

- "There should be one tunnel in the north (for the main road), one bridge at the bottom (for the main road)" and "certain death once a car
  comes. That way it's not an artificial end but an emergent end" (`docs/playtests/PLAYTEST-11.md`).
- "in the south there needs to be a bulkhead first then water — no buildings — in the east and west there needs to be a fence, then grass and
  forest — in the north there needs to be a mountainside" (`docs/playtests/PLAYTEST-14.md`, 2).
- "the fading out should happen inside the tunnel entrance above the tunnel entrance should just be the mountain. and the road texture should be
  the normal road texture not the pedcrossing"; "why did you remove the crossing texture in front of the bridge? it's a valid pedestrian
  crossing" (`docs/playtests/PLAYTEST-39.md`, 1).
- "cars driving over the bridge currently just disappear. they should drive until they leave the visible area" (`docs/playtests/PLAYTEST-15.md`, 7).
- "also people are walking over the bridge (and disappearing) when only cars should be able to" (`docs/playtests/PLAYTEST-16.md`, 3).
- "at the corner of the map the mountain and sea textures should just continue not become diagonal" (`docs/playtests/PLAYTEST-17.md`, 11).
- "cars are visibly driving behind the tunnel on the mountain -- they should either be behind the mountain or despawn once they enter the tunnel
  fully" (`docs/playtests/2026-10-05-olive-hedgehog.md`).
- "yes all lights should go out. that actually applies also to the escape sequence" (`docs/playtests/PLAYTEST-119.md`, 17), and of the street's
  lamps "duing escape they're gonna be off due to the power outage" (`docs/playtests/2026-12-22-silky-bison.md`).
- "the escape should end when actually entering the tunnel or crossing the bridge" (inbox #1733 in spry-ferret).

## What each is

- **The tunnel.** One arch over both lanes in a front of cut stone as wide as the street, with a cornice, a plate with the
  name NORTH TUNNEL over the arch, two lanterns and walls that step down to the sides. Inside, a walk for the tunnel's own men on either side, shut by an iron gate, and lamps along the walls. The road is
  the game's.
- **The mountainside.** Cliffs and ledges with bushes and pines, broken rock at the foot, one green that runs into worn earth round the rocks, and a
  low stone wall along the sidewalk.
- **The bridge.** A hanging bridge of riveted steel, no sidewalk on it. It comes ashore between two stone pylons with lanterns; the first tower
  stands 330 pixels out and another every 680. **Its name, SOUTH BRIDGE, hangs on the first tower's upper beam**: the camera looks from the
  south, so the side of the beam one sees is the one a plate can be read on, and it stands low enough on the screen to be read whole from the
  quay's sidewalk. The stone at the quay is too narrow for it (47 pixels, the plate has 122).
- **The lights in the escape.** All are out, at the tunnel and at the bridge, by the words above. That both ways out have a power of their own
  and burn, so that she finds them, would go against those words.
- **The sea wall.** Coping and three courses, green at the foot, with a ladder, mooring rings and a drain. The rail and the lantern on it are
  the models of `sandy-penguin-the-streets-furniture-2026-12-19`.
- **The fence.** Posts on a footing that lean out at the head, with three strands of wire, weeds along it.

## The pictures

They are in `art/illustrated/city-edge/`. `things.json` has the foot of each in its own pixels: the middle of the road at the map's edge, the
tower's own line for the tower and its plate, the map's edge for the rest. `CityEdge`, `QuayRail`, `QuayLantern` and `GroundPaving` say where
each is laid, and `docs/GRAPHICS.md` what each is for.

- **Smaller in memory than as first rendered**: about 6.7 MB would have been needed for the pictures whole. The portal is cut round the part that
  lies over the cars; the bridge is one tower, one plate and two strips of cable that repeat; its shadow, 2.1 MB whole, is kept at half its size
  without what the deck hides, 0.3 MB. The page is 732x849.
- **Why the portal is cut in two heights.** A car's foot is its rear bumper, so its nose would lie over the arch's crown while it drives in.
  Nobody's body reaches 50 pixels up, so what is higher can lie over everybody there; what does reach higher over
  somebody, her exclamation mark, her thought and the caret over a thing, is drawn over the front.
- **The letters stand on whole pixels**: at half a pixel off, as first rendered, they were blurred.

## Make it again

`tools/render-models.sh city-edge` renders, installs and bakes the pictures (Blender 5.2). The stills and clips, from the root of the
repository, with `DIR` a folder outside it:

```bash
here=docs/evidence/curly-walrus-the-tunnel-and-the-bridge-2026-12-24
cp $here/shots.gd tests/probes/shots.gd  # taken away again afterwards
probe() { godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd; }
export SHOTS=DIR/shots
NAMED=day ARGS="--day 3" ONLY=tunnel_far,bridge,mountain,sea_wall,corner_nw,corner_se probe
NAMED=dusk ARGS="--day 3 --daylight 0.05" ONLY=tunnel_far,bridge,sea_wall probe
NAMED=escape ARGS="--start-escape city" ONLY=tunnel,bridge_far,last_of_the_bridge probe
export SHOTS=DIR/clips
NAMED=c ARGS="--day 3" CLIP=210 ONLY=tunnel,bridge probe
NAMED=c ARGS="--day 3" CLIP=60 ONLY=along_the_mountain,along_the_quay probe
NAMED=e ARGS="--start-escape city" CLIP=80 ONLY=out_by_the_bridge probe
uv run python $here/sheets.py --shots DIR/shots --clips DIR/clips --out $here
cp $here/marks.gd tests/probes/marks.gd  # taken away again afterwards
SHOTS=DIR/marks godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/marks.gd
```

`caret.gd` and `walk_in.gd` run as `marks.gd` does. `clip-into-the-tunnel` is pictures 1 to 16 of `walk_in.gd`, each cut to (320, 0)-(960, 720)
and halved; `her-thought-goes-dark-too` is 3, 5, 7 and 9 of a run with `THOUGHT=1`, each cut to (510, 80)-(770, 500);
`a-cars-caret-at-the-mouth` is three pictures of `caret.gd`, each cut to (440, 0)-(840, 560).

`her-mark-and-a-caret-at-the-mouth` is one `mark-and-caret` frame with the flashing mark lit and `her-thought-at-the-mouth` is
`thought`, each cut to (340, 20)-(1040, 460); `the-wall-stays-wet` is (480, 385)-(660, 438) of two `wet` frames, one with a splash
and one a second later.
