# Vehicles and streets at several sizes, at example places

The same places in the city with the vehicles at three sizes and the streets at three widths, so that the player can pick a size
by how it looks. Pictures and a script; nothing in the game changes. The words asked for: inbox #2336, #2335, #2331 and #2330.

## What a letter is

| | Vehicles as today | A quarter larger | True size beside people (1.9 times) |
|---|---|---|---|
| Street as today: sidewalk 64 px, lane 32 | A | B | C |
| Road twice as wide, sidewalk as today: 64, lane 64 | D | E | F |
| Road twice as wide, sidewalk for five people: 96, lane 64 | G | H | I |

**J** is between B and F: vehicles half again as large as today (1.5 times) on a road half again as wide, the sidewalk as today: 64,
lane 48.

A letter is the same choice on every page. Somebody of the crowd is 18 to 20 pixels wide, so a sidewalk of 64 takes three side by
side and one of 96 five. True size is the size at which somebody fits in by the door and the seat.

## What is here

- `one-place-every-size.png`: the delivery truck at the curb with the parent coming along, at all nine choices.
- `one-place-four-sizes.png`: the same place at A, B, J and F.
- `crosswalk.png`: two cars that pass each other at a crosswalk where people wait, on a street running up, at A, B, J and F.
- `places.py` puts the pages together. It runs the composer of `how-big-the-vehicles-are-2026-12-14` from its folder.
- `people/`: the modelled mother and the stroller, from `art/illustrated/` at 2e7ec12adc1c9bb1a60d3a363003bbcb598a1c7a (pull
  request #2311, `refs/pull/2311/head`).

## Make them again

From the root of the repository. The vehicles at their sizes are in `how-big-the-vehicles-are-2026-12-14/models/`, made by the scripts
there (the composer at 6ee88d59eef23278384ab9473ced203c65853f6b), J's with `SIZES=1.50 render.sh`. `DIR` is a folder outside the repository.

```bash
tools/svg-preview.sh --scale 1 --out DIR/houses art/buildings/{wall,wall_base,roof,roof_edge_n,roof_edge_e,roof_edge_w,entrance_door}.svg
uv run python docs/evidence/sizes-at-example-places-2026-12-14/places.py --houses DIR/houses --out docs/evidence/sizes-at-example-places-2026-12-14
```

Two runs give the same bytes.
