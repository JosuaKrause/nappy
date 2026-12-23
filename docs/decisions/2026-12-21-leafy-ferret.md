# leafy-ferret — A picture lies on its page as the part of its canvas that is not empty · 2026-12-22

leafy-ferret's one item. **Nobody asked for it in so many words**: it came from the player's question "if for all moving entities that are humans we do this what are the estimated costs?" (inbox #2552 in fluffy-koala) and the measurement after it, that much of every page was empty canvas.

**Built.** The bake lays each sprite as the part of its canvas that is not empty, with one empty pixel round it, and the region table says where on the canvas that part begins. `AtlasLibrary.region()` hands the picture out with that as the engine's own margin of an `AtlasTexture`, so its size, anchor, mirroring, turning and slices are the whole canvas's, and nothing that draws one changed.

**What is not cut.** The pages with an extruded border (a group whose `padding` is `extrude`): their edge pixels are repeated round them, and the ground, the torn posters, the roofs' shadows and the escape's floors are taken off a page by rectangle. Cutting them too would have saved 0.3 MB. And the burning building's smoke, which is a strip that begins again where it ends and is drawn by coordinates on the page: a group lists such pictures under `whole` in `assets/atlases/membership.json`.

**Measured**, every page before and now (width × height, and MB on the graphics card at four bytes a pixel):

| Page | Before | Now | MB before | MB now |
|---|---|---|---|---|
| `men` | 1796×1978 | 1371×1448 | 14.2 | 7.9 |
| `shadows` | 1436×2008 | 1074×1919 | 11.5 | 8.2 |
| `events` | 1011×1386 | 1175×1017 | 5.6 | 4.8 |
| `crowd` | 928×1181 | 647×1113 | 4.4 | 2.9 |
| `father` | 750×730 | 603×762 | 2.2 | 1.8 |
| `mother` | 810×626 | 650×704 | 2.0 | 1.8 |
| `street_kit` | 515×561 | 535×483 | 1.2 | 1.0 |
| `ui` | 522×310 | 262×416 | 0.6 | 0.4 |
| `decoration` | 190×220 | 196×134 | 0.2 | 0.1 |
| `stroller` | 212×174 | 224×160 | 0.1 | 0.1 |

A run holds all of these but one parent, and the tiles' pages: 41 MB before, 28.5 MB now.

- **The download does not get smaller.** The ten pages as the engine packs them are 4.49 MB before and 4.57 MB now, and the region table grows by 17 KB compressed: empty canvas costs almost nothing in a compressed page, and walks whose frames no longer stand in a regular grid compress a little worse (`men` 1.39 to 1.49 MB).
- **Start:** decoding the pages takes 63 to 68 ms before and 68 to 71 ms now, the table 3 ms more, the best of ten or more tries each on a busy desktop. The bake itself takes about 14 s in place of 8.
- **Draw calls** are the same where the escape's readout shows them (89 in the chase's frame).

**The check.** Every one of the 5785 pictures was drawn from the old pages and the new on the graphics card in eight ways, with hard and with smooth filtering. At its own size, tinted, mirrored, turned and through the halo's shader it is the same to the pixel with either filtering. Scaled by a fraction with hard filtering, which is what the game draws with, a few single rows or columns of a picture take the neighboring source pixel (about 2,100 of the bytes compared, over all pictures at two scales); with smooth filtering, which only the thought bubble uses for pictures, values differ by one or two steps of 255. Frames of a street (200), a chase (136) and the escape (200) agree but for the same single rows: 2, 112 and 2 frames of them, at most 844 of 921,600 pixels in one. **Moving the old pages' pictures without cutting any does the same** (2, 114 and 0 frames), so it comes with every new bake and not from the cut.

**Picks, open to overturn.**
- **The one empty pixel round a picture is kept**, since the thought bubble draws smoothly and the edge would lose its fade there. Without it the pages would be about 2.5 MB smaller again.
- **The colors under fully transparent pixels stay as they are.** Wiping those no filter reads was tried on the uncut `men`, `crowd`, `events`, `father` and `shadows` pages and takes about 5 percent off their files, more than the cut adds; it is a change of its own, since a picture on the page would then no longer be its source byte for byte.
