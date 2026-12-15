# What the city's parts measure today, in the game's pixels, and in metres at K = 25 px/m

Read from the SVG sources and the PNGs of main (94d9ef2d7) in a scratch export; the people's figures
from `sprite_bounds.out.txt` (opaque box, alpha over 32) and the models' own scripts. Metres are at
K = 25 px per metre through the vehicles' camera (pitch 40): 19.15 px of screen per metre of height,
25 px per metre east-west, 16.07 px per metre north-south (`scale_projection.out.json`).

## K, from the people and the vehicles at 1.9 (model units are px, ortho_scale = canvas)

| Model | Its measure in model px | Real | px per metre |
|---|---|---|---|
| Crowd walker (`walker.py`: head centre 36.3, radius 5.3 to 5.7) | about 42 tall | 1.75 m | 24.0 |
| Mother (`figure.py`: head centre 40.8) | about 46 tall | 1.68 m | 27.4 |
| Crowd car at 1.9 (`car.py`: roof 18.2) | 34.6 roof | 1.45 m | 23.9 |
| Crowd car at 1.9 (half width 11, wheels 1.2 out) | 46.7 wide | 1.8 m | 25.9 |
| Crowd car at 1.9 (45 long) | 85.5 long | 4.5 m | 19.0 (a short car) |

K = 25 is taken: the mean of the four that are not the car's length (25.3).

## Today's city

| Part | Source | Today, px on screen | Metres at K = 25 | A real one | Factor to real |
|---|---|---|---|---|---|
| A storey (a wall row) | `wall.svg` 32x32, `Building.wall_tiles()` one window per row | 32 tall | 1.67 | 3.0 to 3.4 | 1.8 to 2.0 |
| Entrance door, opening | `entrance_door.svg`, x 7..25, y 7..33 | 18 wide, 26 tall | 0.72 x 1.36 | 1.0 x 2.1 to 2.2 | 1.4 / 1.6 |
| Shop door | `storefront_a.svg`, x 6..24.4 (leaf 6..18.4), y 5..34 | 12.4 leaf, 29 tall | 0.5 x 1.51 | 0.9 x 2.1 | 1.8 / 1.4 |
| Window glass | `window_lit.svg`, x 10.2..21.8, y 8.4..23.8 | 11.6 x 15.4 | 0.46 x 0.80 | 1.0 x 1.5 | 2.2 / 1.9 |
| Shop front | `storefront_*.svg` 64x36, two columns | 64 wide | 2.56 | 5 to 7 | 2 to 2.7 |
| Sidewalk | `Tuning.SIDEWALK_WIDTH` 2 | 64 | 2.56 (street up), 3.98 (street across) | 2.5 to 5 | 1 |
| Road | plan Q | 64 across, 96 up | 3.98, 3.84 | two cars and the line | 1 (set by the footprints) |
| Curb top | `sidewalk_kerb_e.svg`, a 2 px band | 2 | 0.08 east-west | 0.15 | 1.9 |
| Paving slab | `sidewalk.svg`, seams every 16 | 16 x 16 | 0.64 x 1.0 | 0.6 x 0.6 | 1 / 0.6 |
| Crosswalk stripe | `crossing_h.svg`, 7 of every 16 | 7 | 0.44 | 0.4 to 0.6 | 1 |
| Yellow line | `yellow_half_line.svg` | 4 | 0.16 | 0.1 to 0.15 | 1 |
| Street tree | `tree_a.svg` 40x46 | 46 tall | 2.4 | 5 (young) to 12 | 2 to 5 |
| Roof water tank on legs | `roof_water_tank.svg` 32x48 | 48 tall, 32 wide | 2.5 tall, 1.3 wide | 7 to 10 tall, 3.5 to 4.5 wide | 3 |
| Signal head on its pole | `signal_head.svg` 14x42 | 42 | 2.2 | 3 to 4.5 | 1.5 to 2 |
| Quay lantern | `quay_lantern.svg` 18x76 | 76 | 4.0 | 4 to 5 | 1 to 1.2 |
| Bollard | `bollard.svg` 12x12 | 12 | 0.63 | 0.9 to 1.0 | 1.5 |
| A block | `Tuning.BLOCK_SIZE` 8 | 256 x 256 | 10.2 east-west, 15.9 north-south | 60 to 250 | (a game block) |

## The people on screen

| Figure | Opaque height on screen |
|---|---|
| Crowd walker (canvas 26x42, feet at row 35, top at row 1) | 34 |
| Policeman | 40 |
| Mother | 42 (drawn at pitch 25, not 40: 32 at the city's camera) |
| Father | 43 |
