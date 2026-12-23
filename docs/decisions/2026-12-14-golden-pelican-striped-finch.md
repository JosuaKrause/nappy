# golden-pelican — The vehicles' pictures at real size stand in the game's pages · 2026-12-23


The player, 2026-12-23: "move what we have already in the game so we don't constantly get old versions of
things in mockups" (inbox note 2706). Before the steps that park the vehicles, drive them and wreck them at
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
  beside the van.
- **The table is its own class**, `VehicleKit`, and not part of `VehicleSpec`, which is how a row's car
  drives. The crowd's cars, the police car and the fire truck join it as rows.

**Left out, each with what holds it.** The larger fire truck, whose lamps are being remade. The police car at
real size, whose light bar is being changed; the police car the game draws stays. The crash of two cars,
whose real-size arrangement and arguing drivers are not answered. The mail truck that drives, with its driver
and turning wheels. The cable and power crews' vans, which are not modelled.
