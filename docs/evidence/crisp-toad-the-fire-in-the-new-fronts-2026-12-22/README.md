# The burning building's fire in the new fronts, and the firefighters before such a house

For the record `docs/decisions/2026-12-22-sunny-beaver.md`. The player (inbox #2610 in quiet-quail), of the clip of the
firefighters' arrival: "The firetruck mock up used the old facade. The burning windows need to be redone as well".

**Claim.** Every opening of the new house fronts has its own burning loop, as large for it as today's fire is for today's
windows and made at that size, with the fronts' own burnt frames; and the firefighters' arrival fits a house with such a front.
**Limits.** The game draws neither: the house, its fire, the truck and the men are laid over pictures of the running game by scripts. The roof
is today's. Daylight only. The cost is counted from the pictures and not measured on a phone.

| File | What it shows |
|---|---|
| `beside.webp`, `beside.png` | Today's fire on today's front, and the new fire on a new front as wide: a shop, a barred window, a door, a barred window, two floors over them and a fire escape. At the size on screen and the game's speed, but higher than the screen, which shows 133 pixels of a front from the near half of the street |
| `one-floor.webp`, `one-floor.png` | A house of one floor, five barred windows right under the ledge |
| `arrives-1.webp`, `arrives-2.webp` | The whole arrival before the new house, 11.3 seconds in two files |
| `arrives-close.webp` | The men getting out and the hose being laid, three times as large |
| `at-work.png` | Everybody at work |
| `numbers.json` | What was counted: pictures, areas, memory, how much each loop moves, and what of a whole window shows beside the fire |

## What fits and what does not

- The truck stands where it stood, the men go the same ways, and the door is behind the truck, clear of the hose. Only the water's end moved: it
  reaches the window over the shop, 147 pixels up the screen from the first man's feet instead of 135.
- Under the fire lies the whole house, windows and all. Only a boarded up window, the neighbor's sealed one and the cage of a cooling
  machine behind bars show beside it (`numbers.json`); of the others it is at most 16 pixels.
- A barred window burns in two layers with its bars between: the room behind them, and a flame that licks out before them.
- Under the hole in the roof the top floor's windows have the small flame (`KitFire.beside_the_hole()`): a tall one ran over the fire up
  there, and the two read as one.

## Making it again

The game and its art are at `adb454b3b147197d18fa49bf9f5260c04018c633` (on `refs/pull/2620/head`), the scripts at the head of the pull
request that adds this folder (`refs/pull/2620/head` too). Blender 5.2.5, Godot 4.7.2. The loops, from the root of the repository with `docs/evidence/` in the checkout:

```bash
tools/render-models.sh front-fire           # simulates, renders, installs and bakes; --check compares and changes nothing
```

`openings.py` renders the burnt fronts with nothing where one looks in, `loops.py` puts the simulated fire of
`burning-building-fire-2026-12-14` into them. The rest, with `TOWN` and `TODAY` the folders `town` and `merged` that folder's README
makes, and `STREET`, `MEN` and `OUT` outside the repository:

```bash
here=docs/evidence/crisp-toad-the-fire-in-the-new-fronts-2026-12-22
loops=art/illustrated/front-fire
uv run --with numpy==2.3.5 python $here/measure.py --today TODAY --loops $loops --out $here/numbers.json
uv run --with numpy==2.3.5 python $here/beside.py --town TOWN --today TODAY --loops $loops --out OUT   # --still for the pictures
git apply $here/street.patch     # no fire and no fire truck of the game's own, midday, no screen furniture; taken back afterwards
RIG_STREET=1 $GODOT --path . --resolution 1280x720 --disable-vsync --write-movie STREET/f.png --fixed-fps 30 -- \
  --recipe $here/street.json --recipe-mode scripted --player-view --no-focus-pause --no-save --no-telemetry
git apply -R $here/street.patch
uv run python $here/arrival.py --loops $loops --street STREET --men MEN --out OUT
```

`MEN` is `men.zip` and `shadows.zip` of `crisp-toad-the-larger-truck-arrives-2026-12-22` unpacked into one folder; `arrival.py` runs that
folder's own script over the new street, and `layout.json` is its, with the water's end moved. `street.json` is a copy of its recipe.
