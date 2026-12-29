# quiet-bunny — The cable crew and the power crew of the repair van are in the game · 2026-12-23

The item `the-cable-repair-van.md`, the second crew of the repair van (the row `repair_van`), and with it the third, the
power crew, which had no item on `main`: the three asked for as "sewer/cable/electricity repair van with orange cones and
manhole" (inbox #450 in minty-hedgehog). On #2733, after #2714. The item
`the-sewer-repair-van-and-its-work-site.md` leaves the queue here too: #2714 puts that van and its site into the game
(the record golden-pelican-curly-tapir), and what a person judges of it is in the review item
golden-pelican-dotted-elk.

**Two more items are met and leave with it.** curly-walrus's `parked-vans-and-trucks-at-real-size.md`, step 3 of the
order everything gets a model in: with #2714 and these two crews every parked van and truck is its model at its real size.
silver-alpaca's `the-worker-is-the-right-size-and-goes-up-and-down.md`, the entry's one item: #2714 puts the sewer
worker into the game with the pictures and the waits of the record silver-alpaca, over a van with nobody in the hole,
on a clock of each van's own, drawn only while the van is in view. He is painted over the van's picture in the event's
own drawing and not on a scenery layer of his own, and the long shadow stays one still picture. The yes to him as he
moves: "otherwise looks good" (inbox #2572 in frosty-elk); whether he reads as at work in the game is asked in the
review item golden-pelican-dotted-elk.

**The yes**, direct quote, to the pictures of the two models: "New: the repair van's cable crew and electricity crew
(not in the game yet) -- cool" (inbox #2734 in pebbly-hawk). Of what is modelled already, direct quote: "let's
the what is modeled in the game, like the vans and sewer, cable, electricity crews" (inbox #2736 in amber-marten).

**The yes to it in the game**, direct quote: "New: the electricity crew's van, large -- I see, yeah it makes sense" (inbox #2877 in plush-hedgehog),
of a picture four times the size, asked whether anything on it is unclear or wrong. Read as (the filer's reading): nothing
on the van or its crew is to change.

**Built.**
- The row is drawn as one of three vehicles, `repair_van`, `repair_van_cable` and `repair_van_power`
  (`BodySpec.vehicle()`, `LookSpec.in_variants(3)`), picked by the tile it stands on, so the same van is the same crew
  every time it streams in. The three have one footprint (196 by 54.4 pixels), one row of cones on the road, one place
  on the sidewalk and one badge, the sewer crew's side.
- A worker's round is data of his vehicle's row in `VehicleKit` (`worker_round()`): steps, each with the least and most
  seconds it is held. `VanCrewClock` goes through it in order, takes it up at a step drawn once for that van, and draws
  each rest anew, so no two move in step (inbox #2418 in speckled-marmot). The pulls of the cable and the swing of the
  wrench are held 0.1 s a picture, as in the clip the player saw. A round is at least 7 s.
- The pictures are under `art/illustrated/event-vehicles/`, made by
  `docs/evidence/quiet-bunny-cable-and-power-crews-2026-12-23/` and rendered with the sewer crew's by
  `tools/render-models.sh repair-van`. No old drawing of the three crews is left in `art/events/`.

**Measured.**
- The page `vehicle_repair_van` grows from 430x508 to 638x1070 (160 KB to 456 KB as a file; 0.87 MB to 2.73 MB as a
  texture), and is held on every day, as before.
- How often the repair van comes does not change: the row, its ground and its weight are what they were.
  Over 20 cities and days 2 to 14 (`tests/probes/quiet_bunny_repair_crews.gd`) the dawn places 580 vans,
  182 of the sewer crew, 201 of the cable crew and 197 of the power crew; on days 2, 8 and 14 every van
  stands where it stood before the two crews.

**Changed from what the player saw.** The lamp over the power crew's cabinet has a light casing and a yellow glass: with
the dark casing it read as a dark box.

**Rejected.** Installing the power worker's two pictures of a look to his left, which his round does not use. A round
of each new crew written into `VanCrewClock` beside the sewer crew's, which the clock would have had to pick by the
vehicle's name.

**Picks, open to the player's overturn.** The rests of each round vary by about 0.1 to 0.2 s either side of the clip's;
the cabinet's door still hides the power worker's hands on a van heading right.
