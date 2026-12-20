# The street's fixtures as game art: 63 pictures installed, none drawn yet

Steps P1 and P2 of the plan `docs/todo/2026-12-19-spotted-moose/plan.md`: the lamps, traffic lights, lights for people on foot, hydrant,
mailboxes, newspaper boxes, bicycle stands and the litter bin, which `sandy-penguin-the-streets-furniture-2026-12-19`,
`sandy-penguin-mailbox-and-hydrants-2026-12-19` and `spotted-stork-the-bin-filling-2026-12-20` rendered, are now the family
`art/illustrated/street-fixtures/` and on the `street_kit` atlas page. The player's yes to them is inbox #2445 in plush-yak, inbox #2451 in bouncy-finch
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
- **A picture carries no shadow.** `parts.json` holds each one's shadow as outlines round the foot's middle (what the models throw west and south), and nothing of that is installed here. **The plan has no step for the shadows**: how a fixture's shadow is drawn (an oval, as today's traffic light has, or a picture on the shadow page from these outlines) is open, and is a fork for the step that lays the first fixture (step 2).

## What the new pages cost

`tools/bake-atlases.sh`, on this tree and on the tree before the lines, in the default (PNG) bake; the SVG bake carries the same members.

| | Before | After |
|---|---|---|
| `street_kit` members | 26 | 89 |
| `street_kit` page | 534 by 392 | 518 by 558, 92% filled |
| the page as a file, in the pack | 67,490 bytes | 133,638 bytes |
| the page in memory, RGBA | 837,312 bytes | 1,156,176 bytes |
| all 12 pages in memory | 24.55 MB | 24.87 MB |
| regions | 2851 | 2914 |

Twelve pages before and after: no page is added. `street_kit` is held from startup for the life of the process (`RESIDENT_GROUPS` of `main.gd`), so the new pictures are read at boot with it, for every day,
and a day that stands no fixture holds them as much as one that stands them all. That is 0.32 MB more of memory, and 66 KB more in the export.

## What each picture's foot is

In pixels of the picture, `foot` is the ground point (where the middle of the thing's foot meets the ground, the point `FixtureSprite` will draw from),
`covers` is the ground the foot covers as west, north, east and south from it, `under` (the mailbox, hydrant, bicycle and newspaper pictures only) is the ground under all that is lower than her head, and `high` is the thing's height in pixels of the screen.
All from `renders/parts.json` of the folder each was rendered in, unchanged.

| Picture | Size | Foot (ground point on the picture) | Covers (W, N, E, S from the foot) | Under her head (same) | High |
|---|---|---|---|---|---|
| `street_lamp_south` | 18 by 88 | (9, 82) | -6.2, -4, 6.2, 4 | - | 82.9 |
| `street_lamp_east` | 35 by 92 | (9, 86) | -6.2, -4, 6.2, 4 | - | 82.9 |
| `street_lamp_north` | 18 by 99 | (9, 93) | -6.2, -4, 6.2, 4 | - | 82.9 |
| `street_lamp_west` | 35 by 92 | (26, 86) | -6.2, -4, 6.2, 4 | - | 82.9 |
| `street_lamp_south_lit` | 18 by 88 | (9, 82) | -6.2, -4, 6.2, 4 | - | 82.9 |
| `street_lamp_east_lit` | 35 by 92 | (9, 86) | -6.2, -4, 6.2, 4 | - | 82.9 |
| `street_lamp_north_lit` | 18 by 99 | (9, 93) | -6.2, -4, 6.2, 4 | - | 82.9 |
| `street_lamp_west_lit` | 35 by 92 | (26, 86) | -6.2, -4, 6.2, 4 | - | 82.9 |
| `signal_south_dark` | 20 by 80 | (10, 74) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_south_red` | 20 by 80 | (10, 74) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_south_amber` | 20 by 80 | (10, 74) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_south_green` | 20 by 80 | (10, 74) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_east_dark` | 19 by 86 | (7, 80) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_east_red` | 19 by 86 | (7, 80) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_east_amber` | 19 by 86 | (7, 80) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_east_green` | 19 by 86 | (7, 80) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_west_dark` | 19 by 86 | (12, 80) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_west_red` | 19 by 86 | (12, 80) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_west_amber` | 19 by 86 | (12, 80) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_west_green` | 19 by 86 | (12, 80) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `signal_north_dark` | 20 by 85 | (10, 79) | -5, -3.2, 5, 3.2 | - | 72.5 |
| `walk_south_dark` | 16 by 63 | (8, 57) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_south_stop` | 16 by 63 | (8, 57) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_south_walk` | 16 by 63 | (8, 57) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_east_dark` | 17 by 66 | (7, 60) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_east_stop` | 17 by 66 | (7, 60) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_east_walk` | 17 by 66 | (7, 60) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_west_dark` | 17 by 66 | (10, 60) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_west_stop` | 17 by 66 | (10, 60) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_west_walk` | 17 by 66 | (10, 60) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `walk_north_dark` | 16 by 67 | (8, 61) | -5, -3.2, 5, 3.2 | - | 54.1 |
| `hydrant_south` | 17 by 24 | (9, 20) | -4.2, -2.7, 4.2, 2.7 | -6.4, -2.7, 6, 4.1 | 16.5 |
| `hydrant_east` | 16 by 24 | (7, 20) | -4.2, -2.7, 4.2, 2.7 | -4.2, -3.8, 6.4, 4.1 | 16.5 |
| `hydrant_north` | 17 by 24 | (8, 20) | -4.2, -2.7, 4.2, 2.7 | -6, -4.1, 6.4, 2.7 | 16.5 |
| `hydrant_west` | 16 by 23 | (9, 19) | -4.2, -2.7, 4.2, 2.7 | -6.4, -4.1, 4.2, 3.8 | 16.5 |
| `post` | 10 by 23 | (5, 19) | -2.5, -1.6, 2.5, 1.6 | -3, -1.9, 3, 1.9 | 14.9 |
| `mailbox_south` | 20 by 39 | (10, 32) | -7.6, -4.3, 7.6, 4.3 | -7.6, -4.3, 7.6, 5.8 | 25.1 |
| `mailbox_east` | 21 by 36 | (9, 29) | -6.7, -4.9, 6.7, 4.9 | -6.7, -4.9, 9.1, 4.9 | 25.1 |
| `mailbox_north` | 20 by 39 | (10, 32) | -7.6, -4.3, 7.6, 4.3 | -7.6, -5.8, 7.6, 4.3 | 25.1 |
| `mailbox_west` | 21 by 36 | (12, 29) | -6.7, -4.9, 6.7, 4.9 | -9.1, -4.9, 6.7, 4.9 | 25.1 |
| `relay_box_south` | 20 by 39 | (10, 32) | -7.6, -4.3, 7.6, 4.3 | -7.6, -4.3, 7.6, 4.8 | 25.1 |
| `relay_box_east` | 19 by 36 | (9, 29) | -6.7, -4.9, 6.7, 4.9 | -6.7, -4.9, 7.5, 4.9 | 25.1 |
| `relay_box_north` | 20 by 39 | (10, 32) | -7.6, -4.3, 7.6, 4.3 | -7.6, -4.8, 7.6, 4.3 | 25.1 |
| `relay_box_west` | 19 by 36 | (10, 29) | -6.7, -4.9, 6.7, 4.9 | -7.5, -4.9, 6.7, 4.9 | 25.1 |
| `news_boxes_south` | 40 by 32 | (20, 27) | -16.8, -2.7, 16.8, 2.6 | -18, -3.2, 18, 3.8 | 22.2 |
| `news_boxes_east` | 16 by 49 | (8, 36) | -4.2, -10.8, 4, 10.8 | -5, -11.6, 6, 11.6 | 22.2 |
| `news_boxes_north` | 40 by 31 | (20, 26) | -16.8, -2.6, 16.8, 2.7 | -18, -3.8, 18, 3.2 | 22.2 |
| `news_boxes_west` | 16 by 49 | (8, 36) | -4, -10.8, 4.2, 10.8 | -6, -11.6, 5, 11.6 | 22.2 |
| `bike_stand_across` | 30 by 23 | (15, 19) | -12.2, -1.4, 12.2, 1.4 | -12.2, -1.4, 12.2, 1.4 | 16 |
| `bike_stand_up` | 10 by 33 | (5, 23) | -2.1, -7.8, 2.1, 7.8 | -2.1, -7.8, 2.1, 7.8 | 16 |
| `bicycle_south` | 17 by 42 | (10, 29) | -3.9, -11.6, 2.1, 11.9 | -8, -14.3, 4.1, 14 | 18.7 |
| `bicycle_east` | 49 by 28 | (25, 23) | -18.1, -1.4, 18.5, 2.5 | -22.2, -2.7, 21.8, 5.1 | 18.7 |
| `bicycle_north` | 17 by 41 | (7, 28) | -2.1, -11.9, 3.9, 11.6 | -4.1, -14, 8, 14.3 | 18.7 |
| `bicycle_west` | 49 by 30 | (24, 26) | -18.5, -2.5, 18.1, 1.4 | -21.8, -5.1, 22.2, 2.7 | 18.7 |
| `bin_empty` | 22 by 33 | (11, 26) | -7.4, -4.8, 7.4, 4.8 | - | 18.1 |
| `bin_half` | 22 by 33 | (11, 26) | -7.4, -4.8, 7.4, 4.8 | - | 18.1 |
| `bin_full` | 23 by 33 | (11, 26) | -7.4, -4.8, 7.4, 4.8 | - | 19.1 |
| `bin_over_a` | 25 by 38 | (12, 31) | -7.4, -4.8, 7.4, 4.8 | - | 25.8 |
| `bin_over_b` | 25 by 37 | (13, 30) | -7.4, -4.8, 7.4, 4.8 | - | 25.8 |
| `bin_over_c` | 25 by 37 | (13, 30) | -7.4, -4.8, 7.4, 4.8 | - | 25.8 |
| `bin_trash_a` | 48 by 29 | (24, 16) | -21.2, -11.2, 21.3, 10.8 | - | 3.2 |
| `bin_trash_b` | 43 by 28 | (21, 15) | -18.8, -10.8, 20, 10.9 | - | 3.2 |
| `bin_trash_c` | 45 by 25 | (23, 13) | -20.6, -8.8, 19.6, 10.3 | - | 3.2 |

## Make it again

Made at feb12ec0aeaf78cae3afad3325350fa58d0253ae of the branch `feature-spotted-moose-the-fixtures-are-game-art` (the commit that adds the PNGs, so the pictures
and numbers here are of it), and its pull request's head `refs/pull/2462/head`. From the root of the repository:

```bash
here=docs/evidence/spotted-moose-the-fixtures-as-pictures-2026-12-19
tools/bake-atlases.sh
uv run python $here/sheets.py
for f in art/illustrated/street-fixtures/*.png; do
  n=$(basename $f)
  cmp -s $f docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/renders/$n \
    || cmp -s $f docs/evidence/sandy-penguin-mailbox-and-hydrants-2026-12-19/renders/$n \
    || cmp -s $f docs/evidence/spotted-stork-the-bin-filling-2026-12-20/renders/$n || echo "differs: $n"
done
```

The loop prints nothing when each PNG is its render byte for byte. `sheets.py` needs Pillow, which `uv run` has.

- Footprint: 5 files: this README, `sheets.py`, `fixtures.png`, `signals.png` and `table.md`, which `sheets.py` writes and this README holds.
