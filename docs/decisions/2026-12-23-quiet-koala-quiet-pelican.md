# quiet-koala — The bars before a burning ground floor stand flat too · 2026-12-23

**What the player said** (inbox #2702 in spry-marten, of the sheets with the cages), direct quote: "hmm, the shadow on the regular non-ac bars buldge out?"

**Where it still showed.** The fire's loops of a ground floor's barred window lay the model's own grille before the fire, and were still those of the grille whose foot bellied out, while the windows under them had the flat one. A house that burns wore them over its whole ground floor.

**What was built.** The grille in the loops is the burnt window's, its two middle bars bent by the heat on purpose. The loops are rendered again from the flat model, by the `front-fire` family of `tools/render-models.sh`: the same simulated fire, eight pictures a loop, the same size and ground point. Of its 216 pictures 64 differ, `window_barred_{a,b,c,alight}` and `window_open_barred_{a,b,c,alight}`, and only inside the barred window, from (19, -52) to (45, -18) of the ground point. The other 154 of the 218 files the family renders, the two tables of places among them, came out byte for byte as installed, so the fire itself came out the same and every difference is where the grille is.

**What it looks like.** The change is slight: at the game's size a color moves by at most 41 of 255, at the foot of the grille and along the two bent bars in the middle.

**The family renders again from the repository.** `drawn.py` and `parts.py` of `burning-building-fire-2026-12-14` draw over `window_burnt.svg` and `storefront_burnt.svg`, the burnt fronts of a tile a bay, which left `art/buildings/` when the houses took the modelled fronts, so the `front-fire` and `burning-building` families stopped at those scripts. The two drawings are kept byte for byte with the evidence, and `tools/render_models.py` hands their folder to both scripts. `--check` then finds every picture of both families as installed. Rejected: putting the drawings back into `art/`, where nothing of the game draws them.

**The barred loops of a public building's stone** are made anew with the others, though nothing in the game asks for them yet.

**The captures and the sheet** are in [quiet-koala-fire-flat-bars-2026-12-23](../evidence/quiet-koala-fire-flat-bars-2026-12-23/README.md).
