# golden-pelican — The vehicles' pictures at real size stand in the game's pages · 2026-12-23


The player, 2026-12-23: "move what we have already in the game so we don't constantly get old versions of
things in mockups" (inbox #2706 in spry-marten). Before the steps that park the vehicles, drive them and wreck them at
real size, every accepted picture stands in the game's pages, so those steps only swap them in and a mockup
is made from what the game holds. Nothing in play changes.

**What is built.** The pictures of the unmarked van, the army truck, the riot van, the delivery van, the
boxy truck, the parked mail truck, the moving van, the ice cream truck with its seller, the sewer repair van
with its site, worker and cones, the backing truck and four burnt-out cars, with their long shadows, under
`art/illustrated/`; `VehicleKit`, the data table that names them; a family each in `tools/render_models.py`;
and a sheet beside today's pictures
([its record](../evidence/golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23/README.md)).

**Choices, open to the player's overturn.**

- **A page a vehicle**, loaded by the step that draws it when its vehicle is on the day's plan. The parked
  delivery vans and the moving van share one, since the moving van's eight pictures alone pack below the
  atlas's fill floor and the two are on the streets from the first day.
- **The long shadows lie on the vehicle's page** and not on the page of long shadows, so that a vehicle that
  is not out costs nothing.
- **The burnt-out cars are rendered at 1.9 times their modelled size**, the size the player said looks right
  beside the van. Each has its side and one end, named for the way its model is turned: shut and trunk head
  up the screen with the rear to the viewer, hood and rusted down it with the front.

**Which table holds what.** `VehicleKit` holds a vehicle's pictures: their names, page, shadow point,
margins, and the small pictures of its doors and of who moves in it. No size is in it: the plan asks for one
table of the vehicles' sizes, `VehicleFootprint` (section 4.1), and the step that draws a vehicle writes its
measures there, from the table below, and works out from that table the box the vehicle is in her view by,
which `ModelledVehicle` takes. `VehicleDoor` holds where a door is and when it opens, `VehicleSpec` how a
row's car drives. The police car's pictures are still in `EventPictures.MODELLED_VEHICLES`; step J moves it
into `VehicleKit` as a row, builds `ModelledVehicle` from the rows and removes that table. Both already name
its pictures through `VehicleKit`.

**The step that draws a vehicle holds its page** for as long as anything of it is drawn: the long shadow is on
that page, and `GroundShadow` holds only the shadow page.

**The models' measures**, in px of ground, 25 to a metre. Long is over the bumpers; wide is over the body or
the tires, mirrors left out, which is the plan's measure of a footprint (section 4.1); high is to the roof.

| Vehicle | Long | Wide | Over mirrors | High | Measured in |
|---|---|---|---|---|---|
| unmarked van | 138 | 52 | 60.8 | 58 | `brisk-toad-unmarked-van-real-size-2026-12-21` |
| army truck | 172 | 55 | 60.8 | 71.9 (its canvas) | `brisk-toad-army-truck-real-size-2026-12-21` |
| riot van | 148 | 54.4 | 61.2 | 69 (71.6 over its hatch) | `brisk-toad-riot-van-real-size-2026-12-21` |
| delivery van | 142.3 | 54.7 | 58.9 | 62.7 | `sandy-lynx-every-vehicle-beside-a-person-2026-12-21` |
| boxy truck | 148 | 54.2 | 61.2 | 80 (83.2 with its vent) | `busy-marten-boxy-delivery-truck-real-size-2026-12-21` |
| mail truck, parked | 158 | 54.4 | 61.2 | 70 (73 with its vent) | `brisk-toad-a-mail-truck-2026-12-19` |
| moving van, ramp down | 220.1 (169.7 without) | 54.4 | 61.6 | 76.5 (77.3 over its bows) | `brisk-toad-moving-vans-real-size-2026-12-21` |
| ice cream truck | 145 | 53.6 | 61.2 | 71.5 (98.3 with its cone) | `rosy-kestrel-ice-cream-truck-real-size-2026-12-21` |
| repair van with its site | 196 (the van 138) | 54.4 | 61.6 | 75 (84.8 over its pipes) | `quiet-bunny-sewer-repair-van-real-size-2026-12-21` |
| its row of cones | 191.8 | 8 into the road | | 16.4 | `silver-alpaca-the-worker-goes-up-and-down-2026-12-21` |
| backing truck | 176 | 56 | 61.6 | 82.2 | `brisk-toad-backing-truck-real-size-2026-12-21` |
| burnt-out car | 88.5 | 46.4 | 46.7 | 34.6 | the crowd's car, `sandy-lynx-every-vehicle-beside-a-person-2026-12-21` |

A burnt-out car is the crowd's car: 46.4 wide over its body and 46.7 over its mirrors. The plan's table of
sizes writes the crowd's car at 46.7, over the mirrors, where its own measure of a footprint leaves them out;
one table takes one of the two for both.

**Left out, each with what holds it.** The larger fire truck, whose lamps are being remade. The police car at
real size, whose light bar is being changed; the police car the game draws stays. The crash of two cars,
whose real-size arrangement and arguing drivers are not answered. The mail truck that drives, with its driver
and turning wheels. The cable and power crews' vans, which are not modelled.
