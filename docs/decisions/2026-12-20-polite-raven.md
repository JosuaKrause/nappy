# polite-raven — The parent pushing the stroller and the stroller are drawn in sixteen directions · 2026-12-25

The entry's one item: her facing turned evenly, and the picture jumped by 45 degrees.

**Built.**
- The mother, the father and the stroller have eight more ways, one between each two: standing, the walk of 32 pictures, the run of eight, and the stroller with its three pictures of the wheels. They are rendered from the same models by the same scripts, camera and light, with the pair turned by 22.5 degrees more (`docs/evidence/polite-raven-sixteen-ways-2026-12-26/`). The eight there were are untouched, byte for byte. None is mirrored.
- `SixteenDirection` picks the way, beside `EightDirection`, which the crowd, the cars and every other family keep. The figure says how many ways it is drawn in (`ParentFigure.way_facing()`, `way_after()`, `way_name()`): `PushingFigure` sixteen, `CarryingFigure` eight.
- The stroller has a place for each of the sixteen, as rendered, and it, the picture of the parent and both shadows change in one tick.
- **The hold is 5 degrees, as the eight's is**, in proportion twice as large. What it holds against is an angle, a thumb's tremble on a stick, and does not shrink with the sector. The way drawn is at most 16.25 degrees off the way she faces, where it was up to 27.5. The keys' eight ways are each the middle of a sector, so no hold keeps her from one.
- The parents and the stroller cast ovals and no long shadows, so there is no shadow picture to render; the stroller's oval stands at the sixteen places.

**How a turn looks.** Her facing turns 12 radians a second and the game ticks 30 times a second, so a tick turns her by 22.9 degrees, a little over one way: every way between shows, in its order, for one tick, 33 ms. A turn by 45 degrees has one picture between, by 90 three and by 180 seven, where there were none, one and three. At 30 pictures a second each is seen. At 12 to 15 a second a turn by 90 degrees lasts one or two drawn pictures, so one or two of its three ways between are seen, and the turn by 45 degrees may still show none: there it is the phone's rate that jumps, not the ways. The largest gain at every rate is on a stick or a thumb, where she walks at a slant between two of the eight and turns slowly.

**What it costs.** The playing parent's page is 816 by 1037 px for the mother and 830 by 1046 for the father, in place of 500 by 842 and 511 by 848: 3.4 and 3.5 MB in memory, 1.7 more. The stroller's is 268 by 242 in place of 150 by 201, 0.14 MB more. In the download the three pages come to 1.15 MB more (mother 0.54, father 0.57, stroller 0.03, as PNG), since both parents are in it. That is under the 2 MB from which a smaller cut was to be looked for, so none was made.

**No rule moved.** Her facing, speed, bodies and places are untouched: the recorded day (`test_observers`) and the recorded walk (`test_route_rig`) pass unchanged.

**The handle beside the south.** Going south the bar is left out, since it stood as a black edge over the hood. In the two ways beside the south it is drawn: from there it stands before the parent's coat, a hand on either end, and without it the farther hand would hold nothing.

**Not taken.**
- A hold in proportion, 2.5 degrees: half as much tremble would then flicker the picture.
- Slowing the turn so that a slow phone shows more of it: a rule of hers, and the crowd's ways past her read it.
- `EightDirection` made to answer for any number of ways: every walker and car asks it every tick, and the sixteen are for one figure.

**What the entries that follow need.** bouncy-lark (carrying the baby in sixteen ways): `CarryingFigure`'s three answers taken from `SixteenDirection` as `PushingFigure`'s are, and rows in `tools/render_models.py` that ask `carry.py` for the views `between.py` adds. downy-puffin (the run in 32 pictures): `--gait run --frames 32` on the five rows of the pushing parents, `between.py`'s two included, and the run's count in both `pictures.py`; its pages then grow twice as much as with eight ways.

## What the player said of it

- "maybe create 8 directional sprite sheets for all assets" (PLAYTEST-30): every family keeps its eight; for her and the stroller it is replaced by the sixteen.
- "when going diagonally the graphic flickers -- only change the graphic once it goes over 50 degrees or below 40 degrees and stick with the previous graphic otherwise." (the record `docs/decisions/2026-09-02-she-stops-flickering-on-the-diagonal.md`): the same 5 degrees of hold at each of the sixteen boundaries; `tests/test_sixteen_direction.gd` swings a heading by 4 degrees over each and nothing changes.
- "also the stroller needs to be closer now -- just draw it much closer so the hands actually connect" (PLAYTEST-65): the hands are on the bar in all sixteen, standing, walking and running, for both parents; the two sheets in the evidence folder.
- "he should have a blue shirt to easily distinguish him from his wife. the style etc should match." (the record `docs/decisions/2026-09-19-M157-peregrine-may-be-the-father.md`): the blue overshirt in all sixteen; the father's sheet.
- "the handle is shown in the south facing stroller when it should be hidden." (inbox #442 in minty-hedgehog): hidden going south as it was; in the ways beside it the bar stands before the coat with the hands on it. Whether it should be hidden there too is asked in the review item.
- "it kind of makes sense since now the hands actually connect precisely. how can we make it less jumpy, though? should we add more directions for the player only (not everything needs this treatment)?" and to sixteen for her alone "sgtm" (inbox #2485 in teal-ferret): sixteen for her and the stroller alone; a turn passes every way between in its order (`tests/test_stroller.gd`). Whether it still jumps is theirs to see.
- "the new parents look good" (inbox #2340 in amber-lemur), "the diagonal parent faces look good now" (inbox #2297 in tiny-lemur): the same models, faces and steps, seen from more sides.
- "only chin looks like a recessed chin in the diagonals" (inbox #2262 in sandy-heron): looked at in the eight new ways; the chin stands forward in each.
- "hmm, the turning of the stroller needs to change right now you're warping the handle that doesn't look good" (inbox #2219 in sandy-ibis): the stroller is the one solid model in every way, turned and never bent.
