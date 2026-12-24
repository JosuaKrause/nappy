# The parked vehicles at their real size, before and now

Three sheets from the running game, one a kind of place: the upper and the lower sidewalk of a street running across the
screen, and a street running up it. Each row is one vehicle that parks (delivery van, ice cream truck, repair van, moving
van, riot van), the left picture before the change and the right one after it, at the game's size, with her beside it.
"Before" is f3fd140db, which has the crowd's cars at real size and the parked vehicles as they were.

Made with `tests/probes/golden_pelican_parked_vehicles_shots.gd`, seed 4242, day 2, the crowd taken off. She is put
down by the probe, so how near she stands to a vehicle says nothing about where its body stops her.

## The cones, the backing truck, the burnt-out cars and the seller

`repair-van-cones-before-and-now.webp`, `backing-truck-before-and-now.webp`, `burnt-out-cars-before-and-now.webp` and
`ice-cream-seller-before-and-now.webp` are cut from the same probe's pictures (`ROWS=repair_van,reversing_lorry,burnt_out_car,ice_cream_van`).
The burnt-out cars are a hard seal's row from house to house. The truck stands on streets running up alone.
"Now" is 49652aa53e75ebf3c792b92be55325dee7e81a21, of refs/pull/2714/head.

## The burnt-out cars in a row, and the two people who work

`burnt-out-cars-in-a-row-before-and-now.webp` takes the place of `burnt-out-cars-before-and-now.webp`: the wrecks stand
end to end and no two neighbors are the same. `ice-cream-seller-and-sewer-worker.webp` is 20 seconds of the ice cream
truck and the repair van beside each other, a picture every 50 ms (`CLIP=20 PLACES=across-upper
ROWS=ice_cream_van,repair_van`), a picture that is the same as the last one joined to it.
"Now" is 4d6b0c719ae4807095c622b847d96d41132ff10a, of refs/pull/2714/head; "before" is f3fd140db, as above.

`burnt-out-cars-touching-before-and-now.webp` takes the place of that sheet in turn: the wrecks touch and what is left
over lies at the two walls. "Now" is b8047fb2073d8e18a991ae04f2190d52bf1b46b3, of refs/pull/2714/head;
"before" is f3fd140db, as above.

## The vehicles in a thought and in a badge

`thoughts-and-badges-before-and-now.webp` is `tests/probes/golden_pelican_vehicle_marks_sheet.gd`, in the running game at
its own size: the clouds of the two vehicles that raise a thought, the ice cream truck and the raid's van, laid by the
game's own bubble, and a badge for each vehicle drawn by the game's own edge. No vehicle that parks has a badge in play;
the edge is handed them here to be looked at.
"Before" is f3fd140db, as above, and "now" the commit that adds the picture.

## The neighbor before a van at the station's door

`neighbor-before-the-van.webp` is 6 seconds of the running game at its own size, a picture every 50 ms: seed 4260, day 2,
where a delivery van stands on the sidewalk in front of the power station's door. The neighbor who leaves for work comes
along the sidewalk, steps down onto the road at the van's front, walks past it and goes on out of her view. She is put
down by hand, off his way, and the crowd is taken off before the clip begins.
It is 675adf599's game, in which a seal's van could stand across the door. No vehicle of a seal does now; the clip shows
what he does before a door that is shut.

## Parked vehicles on the last night

`parked-vehicles-at-night.webp` is day 14 in the blackout at the day's last light, from the pictures' probe with
`--blackout` and the daylight held at dusk: delivery van, ice cream truck, repair van and moving van on the upper
sidewalk of a street running across.
