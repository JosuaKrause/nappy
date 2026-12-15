# brisk-toad — The police car modelled in Blender patrols in the game, through a door the next vehicles use · 2026-12-14

The player said of the modelled police car that it looks good, and that the light line across the hub is not needed if it only shows the turning (inbox #2242 in dappled-kestrel): still wheels, plain hubs. The model is the one of the record brisk-toad-leafy-marmot.

**Built.** The patrol car is drawn from its model wherever it is seen: 16 pictures (a body and its wheels for each of eight ways, none mirrored) and 8 long shadows, installed as rendered. Its eleven SVGs are deleted, the unused end view among them. `ModelledVehicle` is what one vehicle's pictures are, `EventPictures.modelled_vehicle()` answers it for a look, and the drawing, the badge, the bob, the measurements and the shadow ask it, so the next vehicle is one entry and its pictures. Evidence: `docs/evidence/brisk-toad-police-car-in-game-2026-12-14/`.

**What stays as it was.** Where the car drives and stops, its speed, its body, what it costs and its warning are the row's and read no picture. The one thing that read the picture's height is the box that says whether the car is in her view (the badge, the investigating car's stop, how far ahead it is sent): it is 46×26, the drawn car's, written down as a number, since the new canvas shows the roof and is taller.

**Cost.** With the modelled policeman, the graffiti and the new fire on the same pages, the events' page goes from 1357×1449 to 1357×1468 and the shadows' from 722×841 to 767×809, uncompressed about 101 KiB and 52 KiB more graphics memory. Loading the two pages and drawing the car take as long as before, within what a busy machine can tell; that was timed before those three came (the evidence folder's table).

**Rejected.**
- Entries in the drawn vehicles' tables (`WHEELS_BY_LOOK`, a view table, a mirror per family): they know five views and a mirror, and a mirrored west swaps the blue and the red lamp.
- The canvas as the box of what is in her view: the car would count as in view earlier because its roof is drawn.
- The two ovals beside the long shadow: one object casts one shadow. They stay under `--polygon-shadows`, as for the crowd's cars.
- A shadow under the copy in color that a day lost to the car shows over the grey: the copy lies on the car, whose long shadow is on the ground there already, so the copy draws none. That is the rule for every event (`EventLook._stands_on()`), the policeman's included.
- One kind of model for the car and the policeman (`ModelledFigure`): a person's pictures step through poses and frames of a walk, a vehicle's are a body over wheels with a bob between them. They share the way a rendered shadow is cast, `GroundShadow.cast_picture_more()`.

**Picks, open to the player's overturn.** The 46×26 box; no shadow picture for the moment the body rides its bob, the shadow stays on the ground; no change to the badge's layout, which shows the car heading east. The policeman of days 4 to 8 never gets out of a patrol car in play, since none stops for her before day 9, when the man in it is a guardsman; the two together are shown in a staged scene.
