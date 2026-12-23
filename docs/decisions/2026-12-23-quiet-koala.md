# quiet-koala — The bars of a ground floor stand flat · 2026-12-23

**What the player said** (inbox #2702 in spry-marten, of the sheets with the cages), direct quote: "hmm, the shadow on the regular non-ac bars buldge out?"

**Why it did.** The model (`bars()` in `houses.py`, `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/`) let the foot of every grille belly 3.4 out of the wall. A camera straight before the window cannot see that, and the shadow on the wall can, so straight bars threw a bent shadow.

**What was built.** The grille stands flat, 1.9 from the wall and 2.8 before shutters, as the one behind a box of flowers does; a burnt window's too, its two heat-bent bars still bent to the side. 54 of the 62 barred windows of `art/illustrated/house-fronts/` changed. The other 8 came out byte for byte: eight of the fourteen barred windows with a box of flowers, whose bars were flat already. The other six of the fourteen are among the 54 and differ by at most 7 of 255: rooms seen through a window with a box of flowers, where the light through the room's second window passes bars that are now flat.

**The second rail's share of the height is 0.24 and not 0.31** (the builder's reading of "rails where they are", open to overturn). The belly stood furthest out where that rail runs, which drew it lower on the picture, so with the old share the flat grille drew it three rows higher. With 0.24 every rail is on the row it was on, the picture of the bars is as it was, and only their shadow and shading changed. Rejected: the old share, which spaces the three lower rails nearly evenly, as behind a box of flowers, and moves a rail nobody asked to move.

**Not done: the fire's barred loops** (`art/illustrated/front-fire/`, `window_barred_*` and `window_open_barred_*`). They lay the bars of this same model before the fire and are still those of the bellied one. Rendered from the flat model, the bars' own picture (`openings.py --only bars`) differs along the foot and the edges of the two bent bars, by up to 56 of 255 in alpha on 83 pixels; side by side the two look alike, and they cast no shadow there. Making the loops again takes the fire's simulation, so `tools/render-models.sh --check front-fire` can be expected to name them as differing. It stands as open in sandy-penguin's plan, "How a front burns".

**What the fire leaves in sight** of a whole window, counted as `measure.py` of `docs/evidence/crisp-toad-the-fire-in-the-new-fronts-2026-12-22/` counts it (the pixels of the window that are solid and that the loop does not cover in every picture), with these loops: the three cages as before, 38 px of the box, 52 of the mesh and 35 of the bellied bars; a window with shutters behind plain bars 15, for 16; every other barred window 6 or 7, for 7. So a house that burns still lays its burnt window under the fire at a cage.

**The sheets of the cages** that set a barred window beside a cage or a machine are made anew, in `docs/evidence/curly-marten-cages-round-the-cooling-machines-2026-12-22/`; the cages keep their form.

**The sheet** is in [quiet-koala-flat-bars-2026-12-23](../evidence/quiet-koala-flat-bars-2026-12-23/README.md).
