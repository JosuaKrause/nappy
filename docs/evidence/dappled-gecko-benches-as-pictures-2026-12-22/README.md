# The park bench from four sides, with who sits on it, as the game's pictures

The bench a park sets beside its paths, whichever way a path runs, and the park's people on it, for the queue entry
dappled-gecko, a bench along a path that runs north and south.

**Claim.** One bench, 48 px long, seen from four sides, and the four people the game's parks have, seated on it in the poses
and with the small motions they have today (`docs/evidence/jolly-penguin-the-parks-people-move-2026-12-19/`).

Made on the tree of main at 69f7c7bf9cf9e90fefeba788de71f2d1a86f2e04 with the scripts and pictures this folder came with.

**Limits.** The sheet and the clip are put together from the installed pictures by `sheet.py` and are no capture of the
game, which draws none of them yet. The clip's clock is a copy of `ParkPersonClock`'s waits.

| File | What it shows |
|---|---|
| `benches.png` | Today's bench at the top left; then the new one facing south, east, north and west, empty, with somebody who rests, leans forward, has the legs crossed, and looks aside. The game's size above, three times as large below |
| `benches-moving.webp` | Twelve seconds of twelve benches beside a gravel path, twice as large |

Nothing is modelled here: the bench is that of `docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/`, the people are
those of the folder named above, at the 25 px a metre both have. The ground each view of the bench covers is in
`art/illustrated/park-benches/places.json` (`covers`: west, north, east and south of its middle, in px).

## Make them again

With Blender 5.2 as `blender`, from the root of the repository:

```bash
tools/render-models.sh --check park-benches     # --check compares; without it the pictures are installed and baked
uv run python docs/evidence/dappled-gecko-benches-as-pictures-2026-12-22/sheet.py --out DIR
```

`benches.py` renders and installs; its header lists what each picture is and the order they are laid in.
