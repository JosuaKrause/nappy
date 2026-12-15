# sandy-rabbit — Vehicles and streets at several sizes, at example places, to choose from · 2026-12-14

The player, on the size of the vehicles beside people, direct quote (inbox #2336): "let's focus on the size first. take a few
example placements and try out different sizes with people comparisons. maybe also try different sidewalk and road sizes. then
put them up for comparison". Then, direct quote (inbox #2336): "changing the sidewalk and road sizes _is_ a possibility. the overall
placement logic will still stay the same and blocked paths will still be blocked the same way. only thing will be the noise impact
but we can figure that out once we decide on the right sizes". This is pull request #2338, which finishes the entry's last item and closes it: the pictures were built, and the player picked plan Q
from them, direct quote (inbox #2336 in amber-lemur): "I like the plan. let's see it". Nothing in the game changes. The pictures, the scripts and the numbers are in `docs/evidence/sizes-at-example-places-2026-12-14/`, whose README
says what every letter is and how to make the pages again.

**What the player chose on the way.** Shown five places at today's vehicles and street (A), vehicles 25% larger (B), one and a
half times as large on a road one and a half times as wide (J) and real size on a road twice as wide (F), direct quote (inbox
#2336): "we can do true sized cars. right now the top half of the car is still fully on the road. this is not necessary. only
the footprint of the car counts. but I would suggest increasing the sidewalk side a bit", and "and I guess the road needs to be a
bit bigger, too". Read as: real size, 1.9 times today's, and a vehicle placed by the ground between its tires, its roof drawn
over what lies behind. Of the road, direct quote (inbox #2336): "the road needs only be so large to fit the footprint of the cars
next to each other + plus the yellow line. no margin over that needed, really". Of the test, direct quote (inbox #2336): "main
test I guess is walking horizontally can we still see both street sides in full? vertical will always work because there is
more room", and of the camera, "we can move the camera smartly and keep things in view that matter". Of the sidewalk, direct
quote (inbox #2336): "so for a van to block the sidewalk it will need to block the whole sidewalk. plus a tiny margin that is not
enough to walk past? that's kind of the size of sidewalk we need to aim for. again only consider bounding boxes / foot prints".

**Built.** The modelled vehicles of `how-big-the-vehicles-are-2026-12-14` and the modelled mother and stroller stood on the
game's street tiles at the same places, at nine letters A to I (three sizes of vehicle by three streets) and J, then at the
choices left after each answer: N, K and L (real size, a road of 96, a sidewalk of 64, 80 and 96), and Q, which follows from the
last rule: real size, sidewalks of 64, a road of 64 on a street running across and of 96 on one running up. Pages: the delivery
truck and two passing cars on a street running across with the ground each stands on outlined under it; the same on a street
running up; the game's whole screen while she walks along a street running across, with the camera on her and moved to the
street's middle; a crosswalk; the ice cream truck, the police car at a door and the repair van, the van's hole behind it on a
street running up. A Blender script measures where each vehicle's tires reach, another renders the repair van with its site
moved behind it.

**What it showed**, in pixels of the game's ground, at real size.
- The ground a car stands on is 46.7 wide on a street running up and 30 deep on one running across, where the camera's slope of
  40 degrees shows depth at 0.643; the delivery truck's 50.2 and 32, the fire truck's 53.2 and 34. Two cars and the yellow line
  need 97.4 on a street running up and 64 on one running across, which is today's road.
- A sidewalk of 64 is shut by the delivery truck on a street running up, 10 left beside it where she needs 28. On a street running
  across the truck leaves 27.7 when it stands 4 from the curb, shut only by a fraction, and 24 when it stands 8 from the curb.
- With the camera on her, as the game has it, a street wider than today's loses part of the other sidewalk off the screen: 12 of
  64 at N, 36 of 80 at K, 60 of 96 at L. Moved to the street's middle (80, 88 and 96 from her) both are whole. Q's street running
  across is today's 192, and both are whole with today's camera.
- The repair van with its hole beside it stands on 81, more than a sidewalk of 64 on a street running up: there the hole goes
  behind it, along the street.
- The game's strike box for a car is 52 by 28 whichever way it drives, and today's picture stands its near tires on the box's
  near edge, so the box reaches back under the car's body. The real-size car's strip of 30 on a street running across is about
  as deep as that box.

**Rejected.** By the player's words above: vehicles at today's size, 25% larger and one and a half times; a road with room for
the cars' bodies and not only their ground; K and L, the sidewalks of 80 and 96, once the sidewalk follows from the van's
footprint. A zoomed-out camera, which the player turned down for one that moves. A truck at 4 from the curb on a street running
across at Q, which leaves her the 28 she needs within a fraction.

**What the player decided.** Q over N, direct quote (inbox #2336 in amber-lemur): "I like the plan. let's see it". The truck 8 in
from the curb on a street running across was overturned, direct quote (inbox #2336 in amber-lemur, statements 35, 38 and 41): "one
thing is if it's blocking it should actually block" · "the car crash single pedestrian lane on each side is fine. but for example
the van should be placed in the middle" · "unless curbside van is large enough to block the full sidewalk". **Picks that stand:** the
camera moved to the street's middle, where it moves, and leading her by 46 as the game's does; the repair van's hole behind it on a
street running up, the cover, the coil and three cones behind the hole.

**Not drawn.** The size 15% larger: it lies between A and B, two choices that already differ little, so it was left out.

**Left for later.** What two road widths by direction ask of the city, which the evidence README lists as facts (the map, the
junctions, the turning arcs, the crossing times, the shortest fair horn, a street of an odd number of tiles); how far noise reaches
against the new streets, which the player leaves until after the sizes. The design and the build of the change are the entry golden-pelican's, real-size vehicles on footprint-sized streets.
