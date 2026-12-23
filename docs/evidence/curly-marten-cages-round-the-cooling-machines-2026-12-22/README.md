# Cages of several kinds round the cooling machines

For the records `docs/decisions/2026-12-22-plaid-lynx.md` and `docs/decisions/2026-12-22-bouncy-rabbit.md`: the windows of the
house fronts that have a cooling machine in them, modelled after the player's photographs (inbox #2631 in grassy-walrus) with the
bars of the house's other windows (inbox #2658 in silky-bison), and the machine that goes through a wall.

**Claim.** At the game's size one sees a pale machine behind the same gray bars the house's other ground floor windows have, or behind
mesh in a frame of them, on red, yellow and brown brick, by day and with the lamp on; that machine and cage stand out of
the wall; and that no cage shows beside its window's opening.

**Limits.** Put together from the family's pictures; nothing here is a capture of the game, and no house is drawn from them yet.

| Picture | What it shows |
|---|---|
| `models-in-real-distances.png` | The models as `cages.py` has them, and the picture to judge them by: beside each its photograph, then the model from the side, from straight in front with no slant, and in section with the distances. Made from `models/` |
| `mesh-wire.png` | The mesh with black wire, which is installed, and with gray wire (`gray-wire/`), five times as large and at the game's size. The gray wire is a little thicker (0.4 for 0.3) and the machine behind it has a darker grille, to give it its best chance, so the two differ in more than the color of the wire |
| `beside.png` | Each cage, and the machine through the wall, beside a cut-out of the photograph it is after, five times as large and at the game's size. The cut-outs are of the committed files in `docs/reference/`, with their covers |
| `burnt.png` | Two burnt houses with machines through the wall between charred windows, the grille below and none above, three times as large and at the game's size |
| `cages.png` | Each kind four times as large and at the game's size, on red and yellow brick by day, on brown with the lamp on |
| `fronts.png`, `fronts-large.png` | Four houses, one for each cage and one with machines through its wall, at the game's size and twice as large |

**The models and the installed pictures are not the same now.** The pictures of the caged windows in `art/illustrated/house-fronts/`,
and every sheet here but `models-in-real-distances.png`, are of the fourth try. They are rendered from the new models once the
player has said yes to those.

## The states the player turned down

| Folder | What it was | The player's verdict |
|---|---|---|
| `before/` | The first cages, in thin black iron, wider than their window | They stick out to the side, and the bars are not the house's (inbox #2658 in silky-bison) |
| `flat/` | The second, in the house's bars, the machine 4.4 and the cage 5.8 out of the wall | The machines look flat (inbox #2676) |
| `third/` | The third, as far out as the fourth, with thin level bars at the box's edges, none over the belly between its foot and where it is flat, and diamonds stretched on the mesh's top; the models from the side (`turned_*`) are of these | The level bars are missing or bent, so the shape cannot be read (inbox #2676) |
| `fourth/` | The fourth, with level bars set by where they show in the game's picture; the models from the side (`turned_*`) are of these | Modelled while looking at the 2D picture: no bar across the top of the box, none that holds up the mesh, and the belly's spaced for 2D (the player's words on the fourth try) |

The two cages that went altogether are in `docs/evidence/archive/rejected-graphics/cooling-machine-cages-2026-12-22/`.

## Which photograph each is after

| Cage | Photograph | What it has |
|---|---|---|
| `box` | `ac-cage-box-at-the-bottom-01` | Flat bars over the whole window; at its foot each bar bends out over the machine, down before it and back under it, with level bars where they turn |
| `mesh` | `ac-cage-mesh-screen-01` | A screen of black mesh in a frame of bars, and at its foot in the west a box of the same mesh round the machine |
| `belly` | `ac-cage-bellied-bars-01` | Bars that belly out at the foot, with level bars round them. The photograph's two iron hearts are left out |
| `wall_cooler_caged`, `wall_cooler` | `ac-cage-mesh-screen-01`, over its window | A machine in a sleeve through the wall under a window, with a grille where it can be reached from the street, and without |
| the same, `_burnt` | none | The same after a fire: the metal blackened as the family's burnt parts are, the grille rusty as a ground floor's bars are then |

`window_dark_cooler` and `window_lit_cooler` are the same machine on an upper floor, with no cage. No cage is after
`ac-cage-box-at-the-top-01` and `ac-cage-white-top-01`. The photographs' iron is black; the gray is the other windows'.

## How the cages are built

- **In real lengths alone.** A length of the model is 4 cm. No size and no place of a caged window asks for the camera or for a row
  of the picture.
- **One rule for the level bars of all three.** Follow an upright bar from the window's head along its own length: down the flat part,
  out over the machine, down before it, back to the wall. A level bar stands every 21 cm (5.2 lengths), first at the head.
- **The box is made to that step**, so a bar falls on every bend: five steps of flat bars (104 cm), two over the machine (42 cm),
  three down its front (62 cm), two back under it. So one bar crosses the top halfway, and two the front.
- **21 cm and not 12**: with 13 cm, the length near 12 that comes out even on the box, the cages were ladders, the machine was hidden
  and the mesh buried, and the photographs have their bars much farther apart. 21 cm comes out even too and
  leaves the machine in sight.
- **The mesh has the same diamond on every face**, 24 cm wide and 32 high, and its wires run on round the box's edges. Its level bars
  follow the rule on the screen too, where the photograph has one alone.
- **Level bars are thinner than upright ones**, as at the house's other windows and in the photograph of the bellied bars; the edges of
  the mesh's box and its screen are a frame, as thick as the upright bars.
- **Machine and cage lie between the two sides of the opening**, and stand out toward the street: the machine 41 cm, the cage 49,
  where the opening is 104 wide. That is 3 cm farther than in the fourth try, so that the top is two whole steps deep.

## What the game's size asked for

- **The bars are the other windows' own**: the box and the bellied bars have five upright bars in the color and the thickness
  of `houses.Window.grille()`, two pixels wide and six apart, in columns 19 to 44 of the bay, which are the opening's. The frame of the mesh stands where they stand.
- **One sees a caged machine's top**, white in the sun, over its front, which is in the shade of the bars.
- **The machine** has a pale rim round a gray grille. With no cage it has a dark top, since it is its front one knows it by; a caged
  one's top is as white as its case. The one before had slats from side to side, and behind bars the two
  made a pattern.
- **Behind bars the case is white and its grille lighter** than on an upper floor, since the bars' shade takes that away again.
- **The mesh** has large diamonds. With smaller ones, nearer to the photograph's, the machine was gone. The screen ends where the box's top begins, since two meshes over each other hid the machine too. Its wire is black:
  gray wire is as bright as the glass by day, and the diamonds are gone.
- **The blind** behind the glass is pale, as in the photograph of the box.

The house numbers and the makers' names in the photographs are in no model.

## Make them again

Made on the branch of this folder: the bare windows and the machines through the wall from main at
d7657582a9f050b6a570a7d8515ee7938220cac7 and 5744bea27ad71115c42d686bf9c085b89cf03ce9, the caged windows from main at
1c8b5fec86b418eea3357a70ba615b1883c61e1a, with Blender 5.2.5 LTS. From the root of the repository, with `docs/evidence/` in the
checkout:

```bash
tools/render-models.sh house-fronts      # the whole family; its row in tools/render_models.py names cages.py
uv run python docs/evidence/curly-marten-cages-round-the-cooling-machines-2026-12-22/sheet.py
```

`cages.py` alone, with `--card --out DIR`, renders the twelve pictures of windows and machines, and with `--gray-wire --only
window_dark_cooler_mesh window_lit_cooler_mesh` the mesh in gray wire; with `--card --models --out DIR` it makes what is in `models/`,
the lengths of `sections.json` among it. The caged windows and `gray-wire/` as they lie here are of the fourth try, whose `cages.py` is that
of f54fc021b04b99cf86f09711dc554b27deb117bb. The bare windows it renders now differ from the installed ones by 1 of 255 in a few pixels; the machines through the
wall are the same.
`places.py` of `docs/evidence/sandy-penguin-the-fronts-as-pictures-2026-12-22/` writes where they stand. The whole family's run was
not made.
