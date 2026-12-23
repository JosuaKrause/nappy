# minty-ibis — What stands and lies in a park is game art · 2026-12-22

The first item of the entry, the park's new things as pictures of the game, and the parks' part of step M4 of sandy-penguin's plan: the pictures that the park steps of spotted-moose (19b, 19d and 19e) and step 6 of feathery-hawk waited for. Nothing draws them yet.

## What the player asked

Of pictures of four parks laid out with hedges, a fountain, a pond, a playground and a statue, and of two long ones: "parks look good. long parks look good, too. ponds are fine, too" (inbox #2672 in round-heron), read by the orchestrating session as the yes that lets the park's models into the game.

## What was built

`art/illustrated/park-things/`, 128 pictures, and 41 long shadows, from models at 25 px a metre; `ParkThings` (`src/city/park_things.gd`) names them and holds their ground points. The gatepost, lamp, beds, small fountain, statue, playground and trees are the models of the street's furniture, unchanged. New:

- **The hedge 32 px deep**, a park's tile, in place of 24. The plan for the parks named the choice: model it again, or have it stop her on less than its tile.
- **A larger fountain**, 4.8 m across, for the middle of a large park, where the plan calls the small one, 2.56 m, too small.
- **The pond**, which was a plain drawing in the pictures the player saw: 10.7 by 9.6 m of water in a rim of stones, with lilies and reeds.
- **The wide round of gravel**, 256 by 176 px, and **the gravel of a way in**, as wide as its gap.

## Chosen by the builder, open to overturn

- **Both fountains' water moves**, in six pictures. In the game today the fountain is one still picture.
- **The pond moves in patches**: seven places for a breath of wind, eight small pictures each, in place of whole pictures of the pond. Eight whole ones would be 1.6 MB more.
- **The reeds are pictures of their own**, since they stand up before whoever is north of them and the pond lies flat.
- **A hedge piece's shadow is cut by the tile**, so that shadows of neighbors do not lie over each other and darken; the piece under a northeast corner has one of its own for it. The gatepost's shadow is in the hedge end's.
- **The woods' fir, beech and bush came along**, and the grate under a tree on paved ground.
- **The table is a class of its own beside `ParkKit`**, which is the bench's and its sitters'.

## Memory on the card

The page `park`, which nothing takes, is 2.15 MB (0.32 with the bench alone). The page of all shadows, which is held from startup, is 9.16 MB (8.41 before).

The sheets, the clip, the models and the commands are in `docs/evidence/sandy-penguin-the-parks-things-as-pictures-2026-12-22/`.
