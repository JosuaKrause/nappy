# Cages of several kinds round the cooling machines

For the record `docs/decisions/2026-12-22-plaid-lynx.md`: the windows of the house fronts that have a cooling machine in them,
modelled after the player's photographs (inbox #2631 in grassy-walrus), and the machine that goes through a wall.

**Claim.** At the game's size one sees a pale machine behind iron and not a gray block, on red, yellow and brown brick, by day
and with the lamp on; and each kind of cage is told from the others.

**Limits.** Put together from the family's pictures; nothing here is a capture of the game, and no house is drawn from them yet.

| Picture | What it shows |
|---|---|
| `beside.png` | Each cage, and the machine through the wall, beside a cut-out of the photograph it is after, five times as large and at the game's size. The cut-outs are of the committed files in `docs/reference/`, with their covers |
| `burnt.png` | Two burnt houses with machines through the wall between charred windows, the grille below and none above, three times as large and at the game's size |
| `cages.png` | Each kind four times as large and at the game's size, beside the two pictures they take the place of (`before/`): on red and yellow brick by day, on brown with the lamp on |
| `fronts.png`, `fronts-large.png` | Six houses, one for each cage and one with machines through its wall, at the game's size and twice as large |

## Which photograph each is after

| Cage | Photograph | What it has |
|---|---|---|
| `box` | `ac-cage-box-at-the-bottom-01` | Flat black bars over the whole window; at its foot each bar bends out over the machine, down before it and back under it |
| `mesh` | `ac-cage-mesh-screen-01` | A screen of black mesh in a frame, and at its foot in the west a box of the same mesh round the machine |
| `belly` | `ac-cage-bellied-bars-01` | Black bars that belly out at the foot, with two hearts of iron over the glass |
| `top` | `ac-cage-box-at-the-top-01` | The machine at the window's head in a box of bars, flat bars with two hearts under it |
| `white` | `ac-cage-white-top-01` | The same in white paint, in a frame of flat iron, with fewer bars |
| `wall_cooler_caged`, `wall_cooler` | `ac-cage-mesh-screen-01`, over its window | A machine in a sleeve through the wall under a window, with a grille where it can be reached from the street, and without |
| the same, `_burnt` | none | The same after a fire: the metal blackened as the family's burnt parts are, the grille rusty as a ground floor's bars are then |

`window_dark_cooler` and `window_lit_cooler` are the same machine on an upper floor, with no cage.

## What the game's size asked for

- **Fewer bars than in life**: six to a window, each a pixel wide and in the middle of its pixel, five pixels apart, so that three
  strips of the machine's front are seen between them. The white cage has four, since white bars hide a white machine sooner.
- **The machine** has a pale rim round a gray grille and a dark top. The one before had slats from side to side, and behind bars the two
  made a pattern.
- **Behind bars the case is white and its grille lighter** than on an upper floor, since the bars' shade takes that away again.
- **The mesh** has diamonds of six pixels. With four, the size nearer to the photograph, the machine was gone. The screen ends where the box
  begins, since two meshes over each other hid the machine too.
- **The hearts** are five pixels to a side. As small as they are between two bars in the photographs they were spots.
- **The blind** behind the glass is pale, as in the photograph of the box, so that black bars show before it.

The house numbers and the makers' names in the photographs are in no model.

## Make them again

Made on the branch of this folder from main at d7657582a9f050b6a570a7d8515ee7938220cac7, with
Blender 5.2.5 LTS. From the root of the repository, with `docs/evidence/` in the checkout:

```bash
tools/render-models.sh house-fronts      # the whole family; its row in tools/render_models.py names cages.py
uv run python docs/evidence/curly-marten-cages-round-the-cooling-machines-2026-12-22/sheet.py
```

Run again after the merge of main at 3a6659b908796d4b5b8ec94e99c3ee707e021bd4: `cages.py` with the row's arguments gave the
installed pictures, byte for byte but for one pixel of `window_lit_cooler_top` that differs by 1 of 255, and `places.py` the
installed `places.json`, byte for byte, with her front's two files put together from that same `places.json`. The whole
family's run was stopped before its end, and `make_front.py` alone, which renders on the processor, did not finish in nine
minutes on the loaded machine.

The two burnt machines through the wall were added on the branch of this folder on top of
5744bea27ad71115c42d686bf9c085b89cf03ce9, with `cages.py --card --only` and `places.py` as above; the two whole machines
came out byte for byte as they were.

`cages.py` alone, with `--card --out DIR`, renders these sixteen pictures. `places.py` of
`docs/evidence/sandy-penguin-the-fronts-as-pictures-2026-12-22/` writes where they stand.
