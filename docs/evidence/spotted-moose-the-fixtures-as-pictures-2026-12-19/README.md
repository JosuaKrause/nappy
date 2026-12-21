# The street's fixtures as game art: 63 pictures and 39 shadows installed, none drawn yet

The pictures the plan `docs/todo/2026-12-19-spotted-moose/plan.md` draws with: the lamps, traffic lights, lights for people on foot, hydrant,
mailboxes, newspaper boxes, bicycle stands and the litter bin, which `sandy-penguin-the-streets-furniture-2026-12-19`,
`sandy-penguin-mailbox-and-hydrants-2026-12-19` and `spotted-stork-the-bin-filling-2026-12-20` rendered, are now the family
`art/illustrated/street-fixtures/` and on the `street_kit` atlas page, each shape casting a long shadow of its own in `art/illustrated/long-shadows/`, on the shadows' page. The player's yes to them is inbox #2445 in plush-yak, inbox #2451 in bouncy-finch
and inbox #2454 in bouncy-finch, read by the orchestrating session. No step lays one yet, so the game shows nothing new.

**Claim.** Each of the 63 PNGs is its render byte for byte, every one has a line in `assets/atlases/membership.json` and a region on the baked `street_kit` page, and the
sheets below show each as the game will draw it: its own pixels, standing on the sidewalk tile with its ground point on one line, a walker beside each kind.

**Limits.** The sheets are put together by `sheets.py` and not captured from a run; where a thing stands is picked by hand, and the plan's rules (`plan.md`, section 1) place
the real ones. Today's traffic light in `signals.png` is the baked `signal_head` with the lit lamp painted on by hand as `TrafficLight` paints it (a patch
6 by 4, positioned by eye over the lens), so its lamps are within a pixel of the game's. Nothing moves.

## The pictures

| Picture | What it shows |
|---|---|
| `fixtures.png` | All 63, three times as large as on the screen in hard pixels, in seven rows: the street lamp dark and lit, the traffic light in each lamp, the light for people on foot, the hydrant and its post, the mailbox and the relay mailbox, the newspaper boxes and the bicycle stands, the bin at its fillings. A walker stands at the left of each row, for the size |
| `signals.png` | Today's traffic light (front in each lamp, side, back) above the new one (three lamps from the front, one from the east, the back, dark) and the light for people on foot |
| `shadows.png` | Each kind with its long shadow on the sidewalk beside a walker with hers, as the game lays them: the shadow black at `Palette.SHADOW`'s 0.22 times its coverage, under everybody, its ground point on the figure's. The trash under an overflowing bin is laid too |
| `table.md`, below | Each picture's size, foot and ground, as the later steps copy it into `FixtureKinds` |

## The names, and where two renders wanted one

- **Step P1, 31**: `street_lamp_<south, east, north, west>` and each with `_lit`; `signal_<south, east, west>_<dark, red, amber, green>` and `signal_north_dark`;
  `walk_<south, east, west>_<dark, stop, walk>` and `walk_north_dark`. A traffic light seen from the north shows its back, so it has no lamp and one picture.
- **Step P2, 32**: `hydrant_<way>`, `post`, `mailbox_<way>`, `relay_box_<way>`, `news_boxes_<way>`, `bike_stand_across`, `bike_stand_up`, `bicycle_<way>` (23) from the
  mailbox folder, and `bin_empty`, `bin_half`, `bin_full`, `bin_over_<a, b, c>`, `bin_trash_<a, b, c>` (9) from the bin folder.
- **One name, two renders**: the furniture folder has a `bin.png` (the bin with eighteen slats), and the bin folder has a bin of twelve slats at four fillings. The plan has the second replace the first in every state, so `bin.png` is not
  installed and no name of the family is written twice. No other name is in two folders.
- **Not installed**: the fire alarm, the telephone, the parking meter and the street sign, which the player took out (inbox #2451 in bouncy-finch); the hydrant with a cap missing, `hydrant_open_<way>` and `hydrant_bare_<way>`, and the worn post, which no step of the plan names; and the furniture folder's
  trees, benches, hedges and the rest, which belong to other steps.
- **Shadows are pictures of their own**, below.

## The shadows

The long shadow of each shape, as the walkers and cars cast theirs (`GroundShadow.cast_picture()`; that a fixture casts one and not an oval is the orchestrating session's pick, open to the player's overturn): 39 pictures in `art/illustrated/long-shadows/` beside the installed ones, so one canvas item draws them all. A name is the picture's but for its state, so `shadow_of(picture)` is the picture's name with `_lit`, the lamp's color or the bin's filling taken off.

- **One for each shape and way that differs**: `street_lamp_<way>`, `signal_<way>`, `walk_<way>` (the light for people on foot), `hydrant_<way>`, `mailbox_<way>`, `relay_box_<way>`, `news_boxes_<way>` and `bicycle_<way>` (four ways each, 32), `post`, `bike_stand_across`, `bike_stand_up`, `bin` and `bin_over_<a, b, c>`. None for the trash on the ground. The three fillings of the bin share the shut can, and the overflowing ones differ by their heap.
- **Same sun, same camera, one function**: `shadows.py` runs `shadows.py` of `coral-hedgehog-long-shadows-2026-12-14` on the fixtures' models. The fixtures' own pressing (the outlines of `parts.json` are made from it) is the walkers' `pressed()` point for point, which it checks for every model; the sun is `LENGTH` 0.5 on both; the pictures are rendered by the same function (sixteen times the size, one ray to a pixel, the share covered as alpha, white, one canvas to a kind). So it is the models and not `parts.json`'s outlines, which trace a mask and keep 0.3 pixel of slack, that the pictures are made from.
- **A walker's shadow made by this way equals the installed one**: the same run makes the 136 shadows of the crowd's walker through the same two functions, and 123 are byte for byte the installed pictures and the other 13 differ in one pixel (two in one) by one level of 255, the renderer's threads: the installed ones were made on another run of the same script.
- **One for the states of a shape** is read from the pictures: the signal's and the light for people on foot's colors move a shadow by at most 7 levels of 255 in two pixels (east), and the bin's fillings by none. **A lit lamp's is not the dark one's**: its glass is larger, 35 pixels differ by up to 226 levels, 13 pixels of the 532 the shadow covers. The lamp has one shadow, the dark one's, as the orchestrating session picked; if the lit lamp's is wanted too it is the same script with the `_lit` model.
- **The post, and a stand from its end, as they come**: the post's shadow is 16 by 14 and the stand `bike_stand_up`'s 33 by 24 with its thin rails, and nothing is thickened.
- **The ground point** of a shadow is the middle of the fixture's foot, `anchor` of its kind in `art/illustrated/long-shadows/shadows.json` (`street_lamp`, `signal`, `walk_light`, `hydrant`, `mailbox`, `relay_box`, `news_boxes`, `bicycle`, `post`, `bike_stand`, `bin`), and in the table below; it lies on the ground point of the picture it is cast by.


## What the new pages cost

`tools/bake-atlases.sh`, on this tree and on the tree before the lines, in the default (PNG) bake; the SVG bake carries the same members.

| | Before | After the pictures | After the shadows |
|---|---|---|---|
| `street_kit` members | 26 | 89 | 89 |
| `street_kit` page | 534 by 392 | 518 by 558, 92% filled | the same |
| `street_kit` as a file | 67,490 bytes | 133,638 bytes | the same |
| `street_kit` in memory, RGBA | 837,312 bytes | 1,156,176 bytes | the same |
| `shadows` members | 975 | 975 | 1014 |
| `shadows` page | 1318 by 1242 | the same | 1073 by 1600, 98% filled |
| `shadows` as a file | 406,992 bytes | the same | 422,871 bytes |
| `shadows` in memory, RGBA | 6,547,824 bytes | the same | 6,867,200 bytes |
| all 12 pages in memory | 25.41 MB | 25.73 MB | 26.05 MB |
| regions | 3190 | 3253 | 3292 |

Twelve pages throughout: no page is added. `street_kit` and `shadows` are both held from startup for the life of the process (`RESIDENT_GROUPS` of `main.gd`), so the new pictures are read at boot with them, for every day, whether or not a day stands a fixture. The pictures cost 0.32 MB of memory and 66 KB in the export, the shadows 0.32 MB and 16 KB.

## What each picture's foot is

In pixels of the picture, `foot` is the ground point (where the middle of the thing's foot meets the ground, the point `FixtureSprite` will draw from),
`covers` is the ground the foot covers as west, north, east and south from it, `under` (the mailbox, hydrant, bicycle, newspaper and post pictures only) is the ground under all that is lower than her head, and `high` is the thing's height in pixels of the screen.
All from `renders/parts.json` of the folder each was rendered in, unchanged.

| Picture | Size | Foot (ground point on the picture) | Covers (W, N, E, S from the foot) | Under her head (same) | High | Shadow | Shadow canvas | Shadow ground point |
|---|---|---|---|---|---|---|---|---|
| `street_lamp_south` | 18 by 88 | (9, 82) | -6.2, -4, 6.2, 4 | - | 82.9 | `street_lamp_south` | 76 by 67 | (69, 4) |
| `street_lamp_east` | 35 by 92 | (9, 86) | -6.2, -4, 6.2, 4 | - | 82.9 | `street_lamp_east` | 76 by 67 | (69, 4) |
| `street_lamp_north` | 18 by 99 | (9, 93) | -6.2, -4, 6.2, 4 | - | 82.9 | `street_lamp_north` | 76 by 67 | (69, 4) |
| `street_lamp_west` | 35 by 92 | (26, 86) | -6.2, -4, 6.2, 4 | - | 82.9 | `street_lamp_west` | 76 by 67 | (69, 4) |
| `street_lamp_south_lit` | 18 by 88 | (9, 82) | -6.2, -4, 6.2, 4 | - | 82.9 | `street_lamp_south` | 76 by 67 | (69, 4) |
| `street_lamp_east_lit` | 35 by 92 | (9, 86) | -6.2, -4, 6.2, 4 | - | 82.9 | `street_lamp_east` | 76 by 67 | (69, 4) |
| `street_lamp_north_lit` | 18 by 99 | (9, 93) | -6.2, -4, 6.2, 4 | - | 82.9 | `street_lamp_north` | 76 by 67 | (69, 4) |
| `street_lamp_west_lit` | 35 by 92 | (26, 86) | -6.2, -4, 6.2, 4 | - | 82.9 | `street_lamp_west` | 76 by 67 | (69, 4) |
| `signal_south_dark` | 20 by 80 | (10, 74) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_south` | 61 by 57 | (56, 4) |
| `signal_south_red` | 20 by 80 | (10, 74) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_south` | 61 by 57 | (56, 4) |
| `signal_south_amber` | 20 by 80 | (10, 74) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_south` | 61 by 57 | (56, 4) |
| `signal_south_green` | 20 by 80 | (10, 74) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_south` | 61 by 57 | (56, 4) |
| `signal_east_dark` | 19 by 86 | (7, 80) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_east` | 61 by 57 | (56, 4) |
| `signal_east_red` | 19 by 86 | (7, 80) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_east` | 61 by 57 | (56, 4) |
| `signal_east_amber` | 19 by 86 | (7, 80) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_east` | 61 by 57 | (56, 4) |
| `signal_east_green` | 19 by 86 | (7, 80) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_east` | 61 by 57 | (56, 4) |
| `signal_west_dark` | 19 by 86 | (12, 80) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_west` | 61 by 57 | (56, 4) |
| `signal_west_red` | 19 by 86 | (12, 80) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_west` | 61 by 57 | (56, 4) |
| `signal_west_amber` | 19 by 86 | (12, 80) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_west` | 61 by 57 | (56, 4) |
| `signal_west_green` | 19 by 86 | (12, 80) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_west` | 61 by 57 | (56, 4) |
| `signal_north_dark` | 20 by 85 | (10, 79) | -5, -3.2, 5, 3.2 | - | 72.5 | `signal_north` | 61 by 57 | (56, 4) |
| `walk_south_dark` | 16 by 63 | (8, 57) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_south` | 48 by 44 | (43, 4) |
| `walk_south_stop` | 16 by 63 | (8, 57) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_south` | 48 by 44 | (43, 4) |
| `walk_south_walk` | 16 by 63 | (8, 57) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_south` | 48 by 44 | (43, 4) |
| `walk_east_dark` | 17 by 66 | (7, 60) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_east` | 48 by 44 | (43, 4) |
| `walk_east_stop` | 17 by 66 | (7, 60) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_east` | 48 by 44 | (43, 4) |
| `walk_east_walk` | 17 by 66 | (7, 60) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_east` | 48 by 44 | (43, 4) |
| `walk_west_dark` | 17 by 66 | (10, 60) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_west` | 48 by 44 | (43, 4) |
| `walk_west_stop` | 17 by 66 | (10, 60) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_west` | 48 by 44 | (43, 4) |
| `walk_west_walk` | 17 by 66 | (10, 60) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_west` | 48 by 44 | (43, 4) |
| `walk_north_dark` | 16 by 67 | (8, 61) | -5, -3.2, 5, 3.2 | - | 54.1 | `walk_north` | 48 by 44 | (43, 4) |
| `hydrant_south` | 17 by 24 | (9, 20) | -4.2, -2.7, 4.2, 2.7 | -6.4, -2.7, 6, 4.1 | 16.5 | `hydrant_south` | 18 by 14 | (14, 2) |
| `hydrant_east` | 16 by 24 | (7, 20) | -4.2, -2.7, 4.2, 2.7 | -4.2, -3.8, 6.4, 4.1 | 16.5 | `hydrant_east` | 18 by 14 | (14, 2) |
| `hydrant_north` | 17 by 24 | (8, 20) | -4.2, -2.7, 4.2, 2.7 | -6, -4.1, 6.4, 2.7 | 16.5 | `hydrant_north` | 18 by 14 | (14, 2) |
| `hydrant_west` | 16 by 23 | (9, 19) | -4.2, -2.7, 4.2, 2.7 | -6.4, -4.1, 4.2, 3.8 | 16.5 | `hydrant_west` | 18 by 14 | (14, 2) |
| `post` | 10 by 23 | (5, 19) | -2.5, -1.6, 2.5, 1.6 | -3, -1.9, 3, 1.9 | 14.9 | `post` | 16 by 14 | (13, 2) |
| `mailbox_south` | 20 by 39 | (10, 32) | -7.6, -4.3, 7.6, 4.3 | -7.6, -4.3, 7.6, 5.8 | 25.1 | `mailbox_south` | 31 by 26 | (23, 5) |
| `mailbox_east` | 21 by 36 | (9, 29) | -6.7, -4.9, 6.7, 4.9 | -6.7, -4.9, 9.1, 4.9 | 25.1 | `mailbox_east` | 31 by 26 | (23, 5) |
| `mailbox_north` | 20 by 39 | (10, 32) | -7.6, -4.3, 7.6, 4.3 | -7.6, -5.8, 7.6, 4.3 | 25.1 | `mailbox_north` | 31 by 26 | (23, 5) |
| `mailbox_west` | 21 by 36 | (12, 29) | -6.7, -4.9, 6.7, 4.9 | -9.1, -4.9, 6.7, 4.9 | 25.1 | `mailbox_west` | 31 by 26 | (23, 5) |
| `relay_box_south` | 20 by 39 | (10, 32) | -7.6, -4.3, 7.6, 4.3 | -7.6, -4.3, 7.6, 4.8 | 25.1 | `relay_box_south` | 31 by 26 | (23, 5) |
| `relay_box_east` | 19 by 36 | (9, 29) | -6.7, -4.9, 6.7, 4.9 | -6.7, -4.9, 7.5, 4.9 | 25.1 | `relay_box_east` | 31 by 26 | (23, 5) |
| `relay_box_north` | 20 by 39 | (10, 32) | -7.6, -4.3, 7.6, 4.3 | -7.6, -4.8, 7.6, 4.3 | 25.1 | `relay_box_north` | 31 by 26 | (23, 5) |
| `relay_box_west` | 19 by 36 | (10, 29) | -6.7, -4.9, 6.7, 4.9 | -7.5, -4.9, 6.7, 4.9 | 25.1 | `relay_box_west` | 31 by 26 | (23, 5) |
| `news_boxes_south` | 40 by 32 | (20, 27) | -16.8, -2.7, 16.8, 2.6 | -18, -3.2, 18, 3.8 | 22.2 | `news_boxes_south` | 50 by 37 | (33, 11) |
| `news_boxes_east` | 16 by 49 | (8, 36) | -4.2, -10.8, 4, 10.8 | -5, -11.6, 6, 11.6 | 22.2 | `news_boxes_east` | 50 by 37 | (33, 11) |
| `news_boxes_north` | 40 by 31 | (20, 26) | -16.8, -2.6, 16.8, 2.7 | -18, -3.8, 18, 3.2 | 22.2 | `news_boxes_north` | 50 by 37 | (33, 11) |
| `news_boxes_west` | 16 by 49 | (8, 36) | -4, -10.8, 4.2, 10.8 | -6, -11.6, 5, 11.6 | 22.2 | `news_boxes_west` | 50 by 37 | (33, 11) |
| `bike_stand_across` | 30 by 23 | (15, 19) | -12.2, -1.4, 12.2, 1.4 | -12.2, -1.4, 12.2, 1.4 | 16 | `bike_stand_across` | 33 by 24 | (20, 8) |
| `bike_stand_up` | 10 by 33 | (5, 23) | -2.1, -7.8, 2.1, 7.8 | -2.1, -7.8, 2.1, 7.8 | 16 | `bike_stand_up` | 33 by 24 | (20, 8) |
| `bicycle_south` | 17 by 42 | (10, 29) | -3.9, -11.6, 2.1, 11.9 | -8, -14.3, 4.1, 14 | 18.7 | `bicycle_south` | 47 by 34 | (28, 12) |
| `bicycle_east` | 49 by 28 | (25, 23) | -18.1, -1.4, 18.5, 2.5 | -22.2, -2.7, 21.8, 5.1 | 18.7 | `bicycle_east` | 47 by 34 | (28, 12) |
| `bicycle_north` | 17 by 41 | (7, 28) | -2.1, -11.9, 3.9, 11.6 | -4.1, -14, 8, 14.3 | 18.7 | `bicycle_north` | 47 by 34 | (28, 12) |
| `bicycle_west` | 49 by 30 | (24, 26) | -18.5, -2.5, 18.1, 1.4 | -21.8, -5.1, 22.2, 2.7 | 18.7 | `bicycle_west` | 47 by 34 | (28, 12) |
| `bin_empty` | 22 by 33 | (11, 26) | -7.4, -4.8, 7.4, 4.8 | - | 18.1 | `bin` | 31 by 27 | (24, 5) |
| `bin_half` | 22 by 33 | (11, 26) | -7.4, -4.8, 7.4, 4.8 | - | 18.1 | `bin` | 31 by 27 | (24, 5) |
| `bin_full` | 23 by 33 | (11, 26) | -7.4, -4.8, 7.4, 4.8 | - | 19.1 | `bin` | 31 by 27 | (24, 5) |
| `bin_over_a` | 25 by 38 | (12, 31) | -7.4, -4.8, 7.4, 4.8 | - | 25.8 | `bin_over_a` | 31 by 27 | (24, 5) |
| `bin_over_b` | 25 by 37 | (13, 30) | -7.4, -4.8, 7.4, 4.8 | - | 25.8 | `bin_over_b` | 31 by 27 | (24, 5) |
| `bin_over_c` | 25 by 37 | (13, 30) | -7.4, -4.8, 7.4, 4.8 | - | 25.8 | `bin_over_c` | 31 by 27 | (24, 5) |
| `bin_trash_a` | 48 by 29 | (24, 16) | -21.2, -11.2, 21.3, 10.8 | - | 3.2 | none | - | - |
| `bin_trash_b` | 43 by 28 | (21, 15) | -18.8, -10.8, 20, 10.9 | - | 3.2 | none | - | - |
| `bin_trash_c` | 45 by 25 | (23, 13) | -20.6, -8.8, 19.6, 10.3 | - | 3.2 | none | - | - |

## Make it again

The pictures and the first two sheets were made at feb12ec0aeaf78cae3afad3325350fa58d0253ae of the branch `feature-spotted-moose-the-fixtures-are-game-art` (the commit that adds the PNGs); the shadows and
the third sheet from the tree of c081664566b9eccd0792586f92291e732beb9922 (the branch before the shadows) with the files of this folder, which the pull request's head `refs/pull/2462/head` has. Blender 5.2.5 LTS, no window. From the root of the repository, with `DIR` a folder outside it:

```bash
here=docs/evidence/spotted-moose-the-fixtures-as-pictures-2026-12-19
tools/bake-atlases.sh
blender --background --factory-startup --python-exit-code 1 --python $here/shadows.py -- --out DIR
cp DIR/*.png art/illustrated/long-shadows/   # the fixtures' script goes after the walkers', cars' and others' (GRAPHICS.md, "The long shadows"), with `--into art/illustrated/long-shadows/shadows.json`
uv run python $here/sheets.py
for f in art/illustrated/street-fixtures/*.png; do
  n=$(basename $f)
  cmp -s $f docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/renders/$n \
    || cmp -s $f docs/evidence/sandy-penguin-mailbox-and-hydrants-2026-12-19/renders/$n \
    || cmp -s $f docs/evidence/spotted-stork-the-bin-filling-2026-12-20/renders/$n || echo "differs: $n"
done
```

`shadows.py` needs the folders it names (`coral-hedgehog-long-shadows-2026-12-14`, `speckled-magpie-blender-walker-2026-12-13`, `teal-osprey-modelled-pedestrians-2026-12-13`, the three the pictures were rendered in, and what those read) and stops if one of its three checks fails; it prints what it found of the walkers and of the states.
Two runs of it into empty folders gave the 39 shadows byte for byte the same; the walkers' check differs from the installed ones by one level in a pixel here and there (see "The shadows"). The loop prints nothing when each PNG is its render byte for byte. `sheets.py` needs Pillow, which `uv run` has.

- Footprint: 7 files: this README, `shadows.py`, `sheets.py`, `fixtures.png`, `signals.png`, `shadows.png` and `table.md`, which `sheets.py` writes and this README holds.
