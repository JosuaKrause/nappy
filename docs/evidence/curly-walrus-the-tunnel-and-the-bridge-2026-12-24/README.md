# The two ways out of the city and the edge between them, modelled

For steps 11 and 12 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/`): the tunnel at the north end of the main road, the bridge at
its south end, the mountainside, the sea wall and the fence. The player: "in the end nothing in the game should be flat -- everything should have
a blender model for it" (inbox #2736 in amber-marten). Nothing in the game changes here.

**Claim.** The portal and the deck are as wide as the main road is today; a car goes dark a step at a time inside the arch and is gone under it,
and drives out of it and over the bridge the same way; the mountainside, the sea wall and the fence come round without a seam.
**Limits.** The pictures are laid into the running game by a probe (seed 4242, day 3 by day and near dusk, and the escape), over what the game
draws there. The events near her and her thoughts are taken off, and the camera is held at a distance from her that the game's own reaches
as she walks. The cars, the people and the water are the game's. The grass beyond the fence is still the old tile. Judged on one seed.

| Picture | What it shows |
|---|---|
| `tunnel-with-a-sign` | The same portal with NORTH TUNNEL over the arch: a question, since nothing in the game says it today |
| `tunnel-by-day`, `tunnel-by-night`, `tunnel-in-the-escape` | The portal, as large as on the screen |
| `bridge-by-day`, `bridge-by-night`, `bridge-in-the-escape` | The bridge |
| `mountain-beside-the-tunnel`, `sea-wall-beside-the-bridge` | The edge between |
| `tunnel-close`, `bridge-close`, `fence-close` | Three times as large |
| `clip-into-the-tunnel`, `clip-out-of-the-tunnel`, `clip-off-the-bridge`, `clip-onto-the-bridge` | 50 ms a picture |
| `pictures/` | Each at the game's size, and `things.json` |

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

## What the game has there

The main road is 128 pixels wide between sidewalks of 80, 288 from wall to wall. Today's portal picture is 192 wide and its dark side walls
stand on the lanes. The view is 640 by 360 and leads her by up to 121 pixels up and 77 down, so from the last sidewalk it reaches about 300
pixels past the north edge and 260 past the south one. Cars come and go on both sides. She is stopped by a wall at the map's edge, and in the
escape the game walks her on, 64 pixels into the tunnel or 1280 over the deck.

## What each is

- **The tunnel.** One arch over both lanes in a front of cut stone as wide as the street, with a cornice, a plain panel over
  the arch, two lanterns and walls that step down to the sides. Inside, a walk for the tunnel's own men on either side, shut by an iron gate, and lamps along the walls. The road is
  the game's.
- **The mountainside.** Cliffs and ledges with bushes and pines, broken rock at the foot, one green that runs into worn earth round the rocks, and a
  low stone wall along the sidewalk.
- **The bridge.** A hanging bridge of riveted steel, no sidewalk on it. It comes ashore between two stone pylons with lanterns; the first tower
  stands 330 pixels out and a second at 1010.
- **The lights in the escape.** All are out, at the tunnel and at the bridge, by the words above. That both ways out have a power of their own
  and burn, so that she finds them, would go against those words.
- **The sea wall.** Coping and three courses, green at the foot, with a ladder, mooring rings and a drain. The rail and the lantern on it are
  the models of `sandy-penguin-the-streets-furniture-2026-12-19`.
- **The fence.** Posts on a footing that lean out at the head, with three strands of wire, weeds along it.

## For putting them into the game

`things.json` has the foot of each picture in its own pixels: the middle of the road at the map's edge for the tunnel's and the bridge's, the
map's edge for the rest. The rail's foot goes 4.5 pixels south of the edge, the lantern's 5, the fence's line 16 outside it.

| Picture | Size | Repeats | Drawn |
|---|---|---|---|
| `mountain` | 640x385 | every 640, counted from the tunnel's middle | ground |
| `tunnel_front` | 640x394 | no, takes one mountain's place | among the walkers, on the map's edge |
| `tunnel_over` | 640x394, the middle 300 used | no | over cars and her: everything of the portal more than 50 pixels up |
| `tunnel_inside` | 168x92 | no | ground, beside the game's own road |
| `tunnel_dark`, `tunnel_lamps` | 168x92 | no | over cars and her, the lamps without the day's light |
| `tunnel_dark_off`, `tunnel_lamps_off` | 168x92 | no | in their place when the power is out, both in the day's light |
| `tunnel_sign` | 132x44 | no | over `tunnel_over`, if there is to be a sign |
| `tunnel_glow`, `bridge_glow` | 300x100, 248x160 | no | over the front and the pylons when the lamps burn, without the day's light |
| `bridge_deck` | 200x256 | every 256, five times | ground, its own road on it |
| `bridge_landing` | 248x160 | no | among the walkers |
| `bridge_over` | 256x1280 | no | over cars and her: cables and towers |
| `bridge_shadow` | 418x1280 | no | on the water under the deck, in the shadows' color |
| `sea_wall` | 320x32 | every 320 | ground, under the splash |
| `quay_rail`, `quay_lantern`, `quay_lantern_lit` | 64x28, 32x88 | the rail every 64 | among the walkers |
| `fence` | 40x64 | every 64, turned over at the east | among the walkers |

- **The dark** is whole after 64 pixels, as today, so `CityEdge.TUNNEL_DEPTH_TILES`, `CarStrategy.TUNNEL_ROOM` and `EscapeWalkIn` keep their
  numbers. The deck keeps `CityEdge.BRIDGE_DECK_PX`.
- **Why the portal is cut in two.** A car's foot is its rear bumper, so its nose would lie over the arch's crown while it drives in. Nothing that
  stands outside reaches 50 pixels up, so what is higher can lie over everything.
- **Room for what the game puts there on some days.** No event has a place of its own at either end. Everything new stands past the map's edge;
  the cornice and the foot of the front stand out over the sidewalk by at most 3 pixels, so a guardhouse, a barrier or the gunmen of day 13 keep
  the whole sidewalk and road. The pylons' lanterns reach about 20 pixels up over the sidewalk's last row.
- **Megabytes.** About 0.8 MB as files. On the pages about 2.7 MB uncompressed for the mountainside and the portal, 1.5 for the cables and
  towers, 2.1 for the shadow (drawn as polygons it costs nothing) and 0.4 for the rest, at 4 bytes a pixel, before the bake cuts empty edges.
- **Read the old ones:** `src/city/city_edge.gd` (`TUNNEL`, `BRIDGE`, `MOUNTAIN`, `_swallow_the_road()`, `_roof_the_tunnel()`,
  `_lay_the_deck()`), `City._border_source()` and `_spawn_spine_exits()`, `GroundTiles` and `GroundPieces` (`MOUNTAIN`, `SCREE`, `BULKHEAD`,
  `FENCE`), `quay_rail.gd`, `quay_lantern.gd`, and `sea_wall_splash.gd`, which draws over the wall.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
53db90f211aaffa6684be82e6751e2eae688d3bc. It reads the shapes of `sandy-penguin-the-streets-furniture-2026-12-19` and what that folder reads.

```bash
here=docs/evidence/curly-walrus-the-tunnel-and-the-bridge-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card --samples 10
cp $here/shots.gd tests/probes/shots.gd  # taken away again afterwards
export PICTURES=DIR/pictures
probe() { godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd; }
export SHOTS=DIR/shots
NAMED=day ARGS="--day 3" probe
NAMED=dusk ARGS="--day 3 --daylight 0.05" probe
NAMED=escape ARGS="--start-escape city" probe
NAMED=sign SIGN=1 ONLY=tunnel_far ARGS="--day 3" probe
export SHOTS=DIR/clips NAMED=c CLIP=210 ARGS="--day 3"
for place in tunnel bridge; do ONLY=$place probe; done
uv run python $here/sheets.py --shots DIR/shots --clips DIR/clips --out $here
```
