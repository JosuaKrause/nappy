# The houses' fronts as pictures of the game

For the record `docs/decisions/2026-12-14-sandy-penguin-sunny-otter.md`: the modelled fronts as a family of game pictures,
`art/illustrated/house-fronts/`, and the parts that were missing for it.

**Claim.** Every part a front of the game draws today has a modelled part of the bigger city's size, but for those the list
below names, and `CityKit` (`src/city/city_kit.gd`) puts a house together from them.

**Limits.** No house of the game is drawn from the family yet. The pictures here are put together from its files and are no
captures of a run.

| Picture | What it shows |
|---|---|
| `the-family.png` | Every part of the family beside today's drawings, as large as on the screen |
| `the-family-large-1.png` to `-4.png` | The same three times as large |
| `assembled.png` | A house, a late house and her front, put together by `CityKit`'s numbers alone; the first two are five bays and a half wide, so the half bay of blank wall is at their east end |

## Today's parts and the family's

| Today | In the family |
|---|---|
| Four shops, open (two pictures each, with an awning and without), shut, burnt | five, under an awning, under a board, shut, boarded up; burnt |
| House door in one color, workshop door, burnt door | three colors, steel, burnt |
| Window dark, lit, shuttered, tall, burnt, the neighbor's boarded one | seven dark or lit rooms, flowers, a cooling machine, shutters; tall; burnt, also under the roof's ledge; the neighbor's |
| Ground floor windows, bare | each of those behind bars, but the tall ones and the neighbor's |
| Fire escape, two kinds of a floor and of a platform | a flight and a lowest landing, each with a pot or none, and a ladder to the roof |
| Portico | portico |
| Wall, its foot, its two edges, the roof's south edge burnt | bricks, foot, band, ledge and rain pipe, each whole and burnt |
| Her door in four states | the same four, in the light of her steps and gardens |
| Two low houses beside her doorstep | steps, two gardens with their gates, and their shadow |
| Six sheets, three tears laid over any of them while the game runs | six sheets, each whole and torn three ways |
| Three signs in four pairs of colors, tinted while the game runs | the same twelve, on bricks, on a shutter, on boards and on paper; the small sprout on paper |
| none | a house window boarded up, and one with its panes broken |

**Modelled here** (`missing.py`), since the first folder had them not or in part: the torn sheets (it has 3 of 18), the signs on
shutters and boards (3 of 24) and on paper (5 of 16), the window boarded up and the one with broken panes, each plain and behind
bars. **The gardens' shadow** (`gardens_shadow.py`) is the outline the first folder measured, drawn as the long shadows are.

**The paper of a sign over a sheet is one picture for all six sheets.** The sheets lie nearly alike; what differs is the corner
that came off.

**The half bay of blank wall has no picture.** The strips and the bricks are the same all along, so the first 32 pixels of
each are it, and `assembled.png` shows it at the end of two houses.

**Not in the family:** the roofs and what stands on them, the power station's front, and the fire in the windows, the door and the
shops, which are other steps of the plan (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5: M3, M4 and N).

## Make them again

Made from main at 645ce428f89b71dca3258171f2aad130b3a9a0d6 with Blender 5.2.5 LTS. From the root of the repository, with
`docs/evidence/` in the checkout:

```bash
tools/render-models.sh house-fronts           # renders, installs and bakes; --check compares and changes nothing
here=docs/evidence/sandy-penguin-the-fronts-as-pictures-2026-12-22
tools/svg-preview.sh --scale 1 --out /tmp/today art/buildings/*.svg art/events/posters/*.svg art/props/door.svg art/props/civic_portico.svg \
    art/graffiti/*_wall_*.svg
uv run python $here/sheet.py --today /tmp/today
cp $here/assembled.gd tests/test_zz_assembled.gd
ASSEMBLED=$PWD/$here/assembled.png tools/test.sh test_zz_assembled.gd
rm tests/test_zz_assembled.gd*
```

The family's row in `tools/render_models.py` names its scripts: `make.py` of `azure-lynx-all-the-fronts-2026-12-19` (the shops with
96 rays to a point, the rest with 24), `missing.py` and `gardens_shadow.py` of this folder, and `make_front.py` of
`sandy-penguin-the-ground-2026-12-19` for her front. All but the last render on the graphics card; `--no-card` renders them on the processor. Rendered
a second time, 161 of the 164 are the same bytes; `shop_burnt`, `shop_cafe_boarded` and `shop_signs_shut` differ in one pixel by 1 of 255,
which the card leaves between two runs, so `--check` names those or others like them and exits 1.
