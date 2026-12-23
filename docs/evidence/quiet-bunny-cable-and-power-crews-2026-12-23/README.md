# The cable crew and the power crew of the repair van, modelled

For the queue entry quiet-bunny. The row `repair_van` has three crews; the sewer crew's van is modelled and goes into the game with
#2714, and these are the other two, asked for as "sewer/cable/electricity repair van with orange cones and manhole" (inbox #450 in
minty-hedgehog). Nothing in the game changes here.

**Claim.** Both crews stand on the sewer crew's ground (van and site 196 by 54.4 pixels, 25 a metre) in the sewer crew's canvases, with
the same barrier, cones, camera and light, so the game can take them the way it takes that one. Each worker moves in a round of
8.2 or 8.45 seconds, his feet or knees where they are planted. 
**Limits.** The streets are the running game's, at #2714, with these pictures in the place of the sewer crew's;
the two workers in the clip are laid on captures of it in the game's
daylight and not run by the game's clock (laid standing still, they are the capture but for at most 110 of 83,200 pixels, the tips of the cones
before them). Daylight only. No photo of a power
crew was at hand.

| Picture | What it shows |
|---|---|
| `three-crews-street-across.png` | The three crews on the upper and the lower sidewalk of a street running across, the game's own size |
| `three-crews-street-up.png` | The three on both sidewalks of a street running up, the game's own size |
| `cable-crew-close.png`, `power-crew-close.png` | Each of the two, three times as large |
| `both-crews-at-work.webp` | Both workers, a picture every 50 ms, twice as large |
| `cable-crew-today-and-new.png`, `power-crew-today-and-new.png` | Today's drawing, laid on the same street, beside the new picture |

`game/` has the pictures as the game takes a vehicle's: the van and its site with nobody there, the worker of every step as a small
picture to lay on it (the drum's turn is in the cable worker's), the long shadows, and where each goes in `*_places.json` and `shadows.json`.

## Part by part

| Part | From |
|---|---|
| The van's body, the barrier, the three cones of the site, the manhole's ring and shaft, the workers' bodies | the sewer crew's (`repair_van.py`, `work_site.py`) |
| Cable: white with blue panels aslant and a darker one over them, the rack with its ladder | the photo, `docs/reference/cable-repair-van-01.jpg`, without its lettering |
| Cable: the blue stripe, the drum on a stand, yellow hat and orange vest | today's drawing, `art/events/repair_van_cable*.svg` |
| Cable: small spools in the side and on shelves in the room, a bench, a step ladder | what such a crew has |
| Power: yellow, the black plate with a yellow flash, the ladder, the red box at the site | today's drawing, `art/events/repair_van_power*.svg` |
| Power: the street cabinet with bars, fuses and three colored leads, the lamp clamped to its lid, the transformer in the side, the reel and the roll of thick cable | what such a crew has |

## How they work

- **The cable worker** kneels at the hole and brings the cable down hand over hand. A pull is 4.5 pixels of cable and turns the drum by
  the 30 degrees that this much cable is; its plates look the same every 60, so the round closes. Then he looks at the drum, and down the hole.
- **The power worker** stands with one hand on the cabinet and turns a wrench through 46 degrees and back. Then he bends closer, and
  looks over his shoulder.

## Tried and left

- The lamp on a mast over the generator: from the side it stood before the worker's chest. It is over the cabinet now.
- The lamp at the corner of the cabinet's lid: from the side it covered his face.
- A larger manhole at the power worker's feet: he seemed to stand in it.

## What looks weak

- Heading right, the cabinet's door hides the power worker's hands, and what he does is told by his arm and his bending alone.
- Heading down or up the screen, his back hides half of the open cabinet.
- The lamp is six pixels wide and reads as a dark box with a light edge.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
7cac8c393742fbf9e17665e8c8175f96495f0077, the streets from #2714 at 73d1583a0285de4fc9bf9dbb5684338a175ff486 (`refs/pull/2714/head`).

```bash
here=docs/evidence/quiet-bunny-cable-and-power-crews-2026-12-23
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/crews.py -- --out DIR/renders
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/crews.py -- --out DIR/renders --shadow
uv run --with numpy==2.3.5 python $here/pictures.py collect --renders DIR/renders
```

The renders take about an hour and a quarter. The streets are six runs of #2714's probe
`tests/probes/golden_pelican_parked_vehicles_shots.gd` in a checkout of that commit, with `ROWS=repair_van`, and `up-right` added to its
places for the right sidewalk of the street running up. Before each but the first, `pictures.py swap --checkout CHECKOUT` puts other
pictures in the place of the sewer crew's and `tools/bake-atlases.sh` bakes them; the captures go to
`DIR/streets/` under `sewer`, `blank` (`--kind blank`), and `cable-still`, `cable-shadow`, `power-still` and `power-shadow` (`--crew`, `--kind`). Today's
drawings are `art/events/repair_van_{cable,power}{,_end}.svg` as pictures of their own size, `DIR/today/<name>_1.png`. Then:

```bash
uv run --with numpy==2.3.5 python $here/pictures.py show --streets DIR/streets --today DIR/today
```
