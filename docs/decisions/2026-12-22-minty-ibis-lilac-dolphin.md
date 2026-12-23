# minty-ibis-lilac-dolphin — What stands and lies in a park is game art · 2026-12-22

The first item of the entry, the park's new things as pictures of the game, and the parks' part of step M4 of sandy-penguin's plan: the pictures that the park steps of spotted-moose (19b, 19d and 19e) and step 6 of feathery-hawk waited for. Nothing draws them yet.

## What the player asked

Of pictures of four parks laid out with hedges, a fountain, a pond, a playground and a statue, and of two long ones: "parks look good. long parks look good, too. ponds are fine, too" (inbox #2672 in round-heron), read by the orchestrating session as the yes that lets the park's models into the game.

## What was built

`art/illustrated/park-things/`, 180 pictures, and 65 long shadows, from models at 25 px a metre; `ParkThings` (`src/city/park_things.gd`) names them and holds their ground points. The gatepost, lamp, beds, small fountain, statue, playground and trees are the models of the street's furniture, unchanged. New:

- **The hedge 32 px deep**, a park's tile, in place of 24. The plan for the parks named the choice: model it again, or have it stop her on less than its tile.
- **The hedge for every tile a park's rim has.** A park of more than one block takes the street between its blocks in, whose tiles are 40 and 44 px wide on its north and south sides and 36 and 48 high on its west and east. Straight pieces and ends, with their shadows, are made for those as for the 32 of a block; the suite holds that there is one for every tile the game's streets have. A longer piece is two of a block's laid over each other, so its ends are those every piece has.
- **A larger fountain**, 4.8 m across, for the middle of a large park, where the plan calls the small one, 2.56 m, too small.
- **The pond**, which was a plain drawing in the pictures the player saw: 10.7 by 9.6 m of water in a rim of stones, with lilies and reeds.
- **The wide round of gravel**, 256 by 176 px, and **the gravel of a way in** in parts, an end for each post, a middle that repeats and is cut, and the path that leaves it, so that a gap of any length is filled from post to post. The gaps feathery-hawk's plan lays are two tiles on the north and south and three on the west and east: 64 and 96 px in a block, and 80 to 132 in the street a park took in.

## Chosen by the builder, open to overturn

- **Both fountains' water moves**, in six pictures. In the game today the fountain is one still picture.
- **The pond moves in patches**: seven places for a breath of wind, eight small pictures each, in place of whole pictures of the pond. Eight whole ones would be 1.6 MB more.
- **The reeds are pictures of their own**, since they stand up before whoever is north of them and the pond lies flat.
- **A hedge piece's shadow is cut by the tile**, so that shadows of neighbors do not lie over each other and darken; the piece under a northeast corner has one of its own for it. The gatepost's shadow is in the hedge end's.
- **The woods' fir, beech and bush came along**, and the grate under a tree on paved ground.
- **The larger fountain stands in the middle of large parks and the small one elsewhere.** Its foot is 120 by 77 px, which leaves 49 px of the wide round to its north and south and 68 to its west and east; the small one's is 64 by 41.
- **How the water is timed**: a picture stands 110 ms, so a fountain goes round in two thirds of a second; a breath of wind takes 0.9 s and comes again at the same place after 3.7 s, and at the next of the seven places 1.2 s after the one before.
- **The table is a class of its own beside `ParkKit`**, which is the bench's and its sitters'.

## Memory on the card

The page `park`, which nothing takes, is 2.57 MB (0.32 with the bench alone). The page of all shadows, which is held from startup, is 9.47 MB (8.41 before).

The sheets, the clip, the models and the commands are in `docs/evidence/sandy-penguin-the-parks-things-as-pictures-2026-12-22/`.

## Tried and dropped

- **One picture of gravel for each side**, 64 px wide on the north and south and 72 on the west and east. No gap of 72 px is laid on square tiles: a west or east one of three tiles left 12 px of lawn beside each post.
- **Hedge pieces of 32 px in the middle of the longer tiles.** 4 to 16 px of lawn stayed open between them on all four sides of every park of more than one block. Laying them every 32 px whatever the tiles does not close either: that street is 240 px up the picture, seven pieces and a half.
