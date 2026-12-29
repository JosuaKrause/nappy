# Visual presentation

**PNG assets normally have a corresponding SVG asset authored and reviewed first.** SVG-first
authoring followed by style transfer is the default graphics workflow. A player-authorized
PNG-first family instead keeps its reviewed generated source, prompt, hashes and deterministic
registration as evidence. Rooftop equipment and fallen trees are the current
bounded exceptions, and the crowd's pedestrians, the policeman on foot, the robber, the guard, the parents, pushing the stroller and carrying the baby, the police car, the event vehicles at real size, the burst water main, the fallen house fronts, the fence round street works and the long shadows, rendered from models, and the burning building's fire, computed by a simulation, have no SVG either. Keep source SVGs editable for ordinary transfers and record every source pair;
generated source sheets remain generation evidence.

The game draws whichever raster the bake chose: a registered PNG where one exists, the authored
SVG's own raster everywhere else. **The choice is made before the game runs and nothing at
runtime can move it** — see "Baked atlases" below.
The garbage sacks and the litter are rendered from models
(`docs/GRAPHICS.md`, "Garbage sacks and litter"). The ground
of the streets, alleys, squares, courtyards, her steps and the parks' paths is a family rendered from models
(`art/illustrated/ground/`, `docs/GRAPHICS.md`, "The modelled ground"); the grass, the forest and the spoiled ground
are under `art/tiles/`, with registered PNGs, and the land round the city with its tunnel and its bridge is rendered from models too (`art/illustrated/city-edge/`).
Trees, the overhead bollard cap and the ground tree bed have comic transfers. The rooftop water
tank, HVAC units, skylights, vents, service bulkhead, pipe manifold and mounted duct run are a
direct PNG family. The crowd's cars and pedestrians, the people of the parks, the policeman on foot, the robber, the guard and the police car are rendered
from models in Blender, in the drawn street's line and colors ([GRAPHICS.md](GRAPHICS.md), "The modelled
car", "The modelled police car", "The modelled pedestrian", "The park's people", "The modelled policeman", "The modelled robber" and "The modelled guard"), and so are the
parents, pushing the stroller in sixteen directions and carrying the baby in eight, and the stroller in sixteen, with no mirroring ("The modelled
parents and the stroller" and "The modelled parents carrying the baby" there). Other families use SVGs unless their catalogue row says otherwise.
The logo, social card and exported stroller icon sizes use the comic identity mark, documented
with their SVG source mappings in the
[identity generation record](evidence/comic-identity-2026-09-12/GENERATION.md).
Compare directions, gait frames and state variants together so each parent carrying the baby
reads as the same person pushing the stroller. The female presentation wears red; the male
presentation has short brown hair and a blue overshirt. A run selects one with equal probability
from an independent seeded stream, before its player is placed; days and state changes only read it.
Both use 32 pictures of the walk and one standing; of the run, pushing uses eight and carrying 32.

## Reference roles

The source SVG defines the subject, recognizable color identity, pose, direction, canvas and
functional placement. Transfer that idea into the references' comic drawing language, including
redrawn forms, expressive outlines and deliberate shadow shapes. Adding texture to the SVG's
primitive drawing is insufficient. Preserve anchors, gameplay boundaries and tile joins;
interior marks and contours should be authored in the reference style.
`style-references/graphics-reference-urban-01.jpeg` supplies the diagonal illustrated urban style;
`style-references/graphics-reference-cardinal.jpeg` supplies the style-transferred gameplay reference.
Use these for the illustration style. Exclude their interface, debug notes and annotations.
Keep the game's perspective and the SVG subject's identity.

The [player authoring sources](graphics-creation/player/README.md) preserve the drawings the parents' models were made
after.

## Where the pictures live

**The authoring sources are not in the game.** `art/` holds every picture the bake reads —
`art/<family>/<name>.svg`, the illustrated transfer beside it at
`art/illustrated/svg-transfer/<family>/<name>.png`, and an authorized direct PNG below
`art/illustrated/<family>/` — and carries a `.gdignore`, so the engine
imports nothing there, keeps no `.import` sidecar there and exports nothing from it. *"they
should cease existing in the build once they get baked into an atlas."* Nothing in `src/` names
one: a consumer holds the region name its picture is baked under, `<family>/<name>`.

What stays under `assets/` is what the engine itself reads at runtime: the gitignored baked pages
with `assets/atlases/baked/regions.json` beside them, `assets/atlases/membership.json`, `assets/ground_tileset.tres`,
`assets/ground_layers.json` and `assets/shaders/`. The identity images — the wordmark, the
stroller icon sizes and the social card — are `art/`'s too; the application icon is the
repository root's own `icon.png`, which the engine does load, as it does the noise the harbor's water is worked out
from (`assets/shaders/harbor_noise.png`).

A region changes no picture: it reports its source's own size, the empty part of its canvas
included, so scale, offsets, mirroring,
anchors, shadows and sorting read exactly the numbers they read from a texture of its own.
Drawing transforms, animation timing, ground anchors, sorting, collision and camera framing
remain the existing game's responsibility.

## Baked atlases

`tools/bake-atlases.sh` writes one PNG page per group of `assets/atlases/membership.json` into
the gitignored `assets/atlases/baked/`, beside `assets/atlases/baked/regions.json` — where each picture sits on its
page, how big it is and which part of it the page holds — and `assets/atlases/baked/bake_manifest.json`, which records the SHA-256 of every input the
bake read. The bake is the engine itself, headless: each authored SVG goes through
`Image.load_svg_from_buffer()` at scale 1.0 and `fix_alpha_edges()`, which is the same
rasterizer and the same alpha treatment the import pass gives the same file under
`svg/scale=1.0` and `process/fix_alpha_border=true`. That is what makes a baked pixel the pixel
the import pass produces. Sprite groups get a transparent one-pixel border around each region
and opaque tile families an extruded one, so a filtered sample at a region's edge reads the
picture rather than its neighbour.

**A sprite is on its page as the part of its canvas that is not empty**, with one empty pixel round
it so that a filtered edge fades as it does on the whole canvas. Most of a walker's canvas is empty,
and a page's memory is its area whatever is on it. `assets/atlases/baked/regions.json` holds the
canvas's size and where on it the part begins, `AtlasLibrary.region()` hands the picture out as the
whole canvas (the `AtlasTexture`'s `margin`), and nothing that draws one knows of the cut: a picture
is anchored, mirrored, scaled, turned and cut into slices by its canvas. Two kinds are laid whole.
**The pages with an extruded border** (a group whose `padding` is `extrude` in
`assets/atlases/membership.json`) hold tiles and the parts of a front, whose edge pixels are repeated
round them; the ground compositor, the torn posters, the roofs' shadows and the interior's `TileSet`
take theirs off a page by rectangle. **And a picture its group lists under `whole`** in `assets/atlases/membership.json` is one drawn by coordinates on the page: the burning
building's smoke (`EventDrawer.paint_faded()`), a strip that begins again where it ends. The cut
saves memory on the graphics card and not download, since empty canvas costs next to nothing in a
compressed page.

**The presentation mode is the bake's, and there is no other.** The default bake takes the
illustrated PNG wherever one exists beside the SVG and agrees with it on size, the authored SVG's
raster everywhere else, and direct PNG members in both modes. `tools/bake-atlases.sh --svg`
selects authored rasters for paired assets while retaining direct PNGs, which have no vector fallback.
That is a custom local build, and `tools/export-web.sh` refuses to export one. A run cannot ask
for the other mode, because the pixels on the page are the ones the build chose;
`AtlasTable.bake_mode()` is how the ground compositor finds out which it got.

**And a page holds what its own mode draws.** A group in `membership.json` lists the pictures
both bakes carry under `members` and the ones only one of them draws under `members_png` and
`members_svg`; a bake reads, hashes and packs its own mode's two lists and never looks at the
other's, so changing a picture only the other mode draws leaves this tree up to date. The
`ground` group is the one that needs it: a default bake composes 46 of the 58 TileSet sources
out of layers, so the whole authored pictures of those 46 are members of an `--svg` bake alone,
and the layers they are composed from are members of a default bake alone. Any other key in a
group record, or a picture listed twice in the mode being baked, fails the bake by name.

**The new game's bake cuts some of these pages further** (`tools/bake-without-godot/cuts.json`,
read by that bake alone): the policeman, the guard, the robber, the man who shouts, the man with the
leaf blower, whoever walks a dog (with the dog) and the charging dog, each with his long shadow, what is in the parks with
its shadows, the ground at the city's edge and the smoke of the burning building lie on pages of their own, so that a day
fetches nothing of a page it cannot show, and a run's first picture waits for nobody who is not in it. A page of
which the cuts leave nothing (`men`) is none of the new game's. A cut names the beginnings of paths, so a new picture in
such a folder goes to its page by itself. The pictures keep their names and pixels.

**The pages are baked on demand and never committed.** Every tool that starts the engine calls
the wrapper first — `tools/check.sh`, `tools/test.sh`, `tools/run.sh`, `tools/shot.sh` and
`tools/export-web.sh`, and `tools/serve-web.sh` through the export — so nothing has to be
remembered. It compares the recorded hashes against the tree without starting the engine, and
bakes only when a source has moved, an illustrated PNG has appeared beside an SVG the last default
bake drew from its own raster, or the mode on disk is not the mode asked for. The two that
open a window repair the way they already repair a stale import cache: through `tools/check.sh`,
which bakes *and* imports, since a freshly baked page is a file a windowed run would otherwise
draw the previous import of.

`AtlasLibrary` reads the result: `acquire(group)` loads that group's page, `release(group)`
drops it on the last reference, `region(name)` hands out an `AtlasTexture` over the page, and
the region table (`AtlasTable`, read once per process) answers a picture's own size with nothing
loaded at all. One library is held by the `Sitting` and handed down from `main`; a node handed none
makes its own. **Every family but the ground and the events draws from it directly.** `Stroller` acquires
the run's own parent (`mother` or `father`, and in the escape `mother_carrying` or `father_carrying`), `stroller` — the pram, which either parent pushes —
and `ui`, where the marks over her head sit beside the screen furniture. `Crowd` acquires
`crowd` on its first day and every `CrowdAgent` reads its region off the page the owner is
already holding. `src/city/prop.gd`, `src/city/litter.gd` and `src/city/city_decals.gd` ask
`region()` and `native_size()` on region names rather than on loaded textures. Buildings, the
street kit (the city edge, closure markers, traffic lights), the UI (`ModeButton`,
`TouchControls`, `SaveIndicator`) and the interior (`InteriorScene`, `InteriorTileSet`) each
acquire their own group as they enter the tree and release it as they leave. The events are three
pages, `events` (the whole catalogue, the checkpoint kit and the finale's crater), `men` (those
drawn from a model, whose walks of 32 pictures do not fit beside the rest) and `dogs` (the three
dogs, for which the men's has no room), and
`EventManager` holds one reference on each for its own life, which the screen-edge badge's
silhouettes draw from too, so the thing at the edge of the screen and the thing in the street are
the same pixels. The policemen who carry the barrier's poles on day 12 are a page of that day alone,
`cordon_men` ("When a page loads"). The ground composes its tiles from regions of the `ground` page's
image on every repaint.

## Colors by number

**A long loop of large pictures is held as numbers in place of colors.** The burst water main's water is 192 pictures as large as
the hole it is in, 48 for each kind of street it may stand on, all of them needed on one day: 5.7 MB on the graphics card in full
colors and 1.4 MB by number, one byte a pixel in place of four. What stands still of it is one picture each, in its colors.

- **The sources** hold at most 255 colors a page, chosen over all the pictures of the page together
  (`docs/evidence/curly-walrus-the-main-washes-out-the-street-2026-12-24/colors.py`). A half-clear edge is a color of its own.
- **A group with `"by_number": true`** in `assets/atlases/membership.json` is baked as a gray page: a number for each pixel, 0
  where the picture is quite clear, and in four rows below the pictures the red, the green, the blue and the clearness of each
  number. A 256th color fails the bake.
- **`AtlasLibrary.material_of()`** answers what a canvas item has to wear to draw a picture, null for one from a page of
  colors, and is the only place that hands out the shader, `assets/shaders/colors_by_number.gdshader`. It is also the only one that
  hands out such a picture, by `region_by_number()`, to a canvas that wears that material: `region()` refuses it with an error, since
  whoever lays it like any other picture shows black and white noise. The boot draws the shader once (`warm_material()`).
- **What is shown small is never one of them.** A thought bubble and a badge lay every picture as it is on its page and filter it, so
  the water main has a small picture of its own for those, in its colors (`StreetLoop.icon()`).
- **The shader reads whole pixels**, whatever filter the canvas has, since a mix of two numbers is the number of some third
  color. So a page by number suits pictures drawn at their own size, and its colors keep the day's light, the dye of the canvas
  item and the draw order of any other picture.
- **The page has to reach the card as it was baked**, gray and with no smaller copies of itself; `tests/test_atlas_library.gd`
  holds that and reads the colors back.

## A fallen house front

**The heap lies on the ground right under the gap its wall left** (inbox #2800 in brisk-alpaca). A house shows its front in the lowest
`floors` times 64 px of its lot and its roof above that, so a roof is drawn as much farther up the screen than the ground under it as the
house is high, and every side follows from it (`FallenWall`):

- **A west or an east wall** leaves a gap in the roof's side edge, `floors` times 64 px farther up the screen than the heap. At three
  floors the two do not meet, and the edge between them is torn down to the heap. No house of more floors loses one.
- **A south wall** is the front itself: it stands open floor by floor over the heap at its foot, the windows beside the break empty and
  the lowest boarded. There is such a front for each number of floors up to three, and a higher house keeps its own.
- **A north wall** leaves its gap in the roof's far edge, and what shows past that edge is the ground right behind the wall. There the heap lies.
  It says nothing of how high the house is, so a house of any height may lose it.

Which walls a house may lose is asked of the pictures there are (`FallenWall.shows()`). A wall that fell outward leaves no brick on its roof. A heap is as deep on the sidewalk under a roof as on the other one.

## When a page loads

**A page is read from disk at startup or between two days and at no other moment.** Between two days
is a resumed day's brief and the continue that ends a day, its screen still up, both of which open the
`day brief` window, and the building of the day that follows, which `main._start()` does inside a window of its own, before
a frame of it is walked (at the boot, the `startup` one).
`acquire()` is a blocking `load()` in whatever frame calls it, so a page that arrives on the
frame it is first drawn in is a stutter the player sees. `AtlasLibrary` is told which moment is
open — `startup`, `day brief`, or `escape` for the `--start-escape` boot, which is that mode's
own startup — and an `acquire()` that still has to read from disk with no window open loads it
anyway, writes `OUTSIDE` in the run log and raises an engine error, which makes the test gate
red. A library no boot has claimed the moments on is `unmanaged` and loads freely: that is the one
a suite builds, or the one a `City` or `Stroller` it builds by hand makes for itself, where no frame
is being watched.

**The ground's composition recipe follows the same rule.** `GroundRecipe` reads
`assets/ground_layers.json` once, on the first ask, which is the city's first build; the `Sitting`
holds it for the life of the process and `main._new_city()` hands it to each city
(`City.use_ground_recipe()`), which passes it to `GroundLayers.build_tile_set()`. So a day's repaint
composes from the held page and the held recipe and reads nothing from disk.

**`main`'s boot holds every group an ordinary day can draw for the life of the process** —
`main.RESIDENT_GROUPS`, plus the run's own parent — so nothing is ever unloaded between one day
and the next, and a consumer's own `acquire()`/`release()` pair is only ever a count on a page
that is already there. The residency is what makes that true by construction: a consumer's
release can drop the count to the residency underneath it and no further, so a city torn down
between two runs or a node re-entering the tree costs no reload.

**These groups are not in that list.** The **other parent's** page — the choice is fixed for a
run, so the run that draws the mother never loads the father's views, and a held restart
that rerolls the choice gives the previous one back. The page of the run's parent **carrying the baby**, which the escape's boot holds in
the place of the one that pushes the stroller, and no day loads. And the **interior**, which only the escape
sequence draws; it is held from the `--start-escape` boot, and moves to that sequence's own
brief when M102, the finale, has one. And **`cordon_men`**, which only the park's day, day 12, draws
(`ResistanceHappenings.pages_of()`): it is taken at that day's boot, at its brief where it is resumed,
or at the continue that ends the day before, and let go as the next day starts. The table of the
officers' hands in its pictures, `assets/cordon_hands.json`, is read with it, so the touch that sends
for them reads nothing. And the three pages of **the crane** that shuts a street (`crane`, `crane_load` and `crane_load_shadow`,
about 2 MB together), which only a day with a crane draws: which day that is, is known once its streets are shut, so what stands
in the street takes its pages as the day is built and gives them back when the last crane goes, and a day after a day with a
crane that has one too keeps them.

The run log carries one `texture` line per page actually read, with the moment, the milliseconds
the read took and the page's size, and one per page actually dropped, with how long it was
resident.

`tools/audit-pck.sh` reads an exported `.pck`'s own file table and answers two questions about
it: whether any baked constituent is still in it — a member's source, its `.import` sidecar or
its imported `.ctex` — and whether any baked page in it is one the pack's own `assets/atlases/baked/regions.json`
names no group for, which is what a group folded into another leaves behind.
`tools/export-web.sh` runs it with `--fatal` after every export, so either fails the export.

`GroundLayers` builds a presentation TileSet from the authored source resource, which names each
source's baked region and holds no texture of its own. Every floor, everything that lies on one and every
grass feature is a region of `AtlasLibrary.page_image(&"ground")`, read once per build, and the pictures go to the GPU as one
sheet, on which each picture of the modelled family (`GroundKit`) is a source of its own. Only two things are composed: the
grass of parks and forests, whose base and clumps `assets/ground_layers.json` names, and the curbs' twins with the yellow of her
route. That manifest stays under `assets/` because the game reads it at runtime, and the Web preset's `include_filter` names it
so the export keeps it. Curbs, street paint, crossings and damage are not composed into tiles: they lie on the floors, where
`GroundPaving` puts them. Parks and forests have sparse clump
arrangements selected by city seed and tile coordinates. Daily repaints start from the authored
resource, keeping composition stable.

**The modelled families and one whole tile are in both bakes**: `spoiled` is
its transfer in a default bake. **Grass and
forest are in a default bake as their base and clumps alone**, so each is its composition or nothing: a recipe that cannot be
carried out, for a missing base or grass feature, is a `push_error` naming the source and what was missing, and the test gate is
red for it. A `tools/bake-atlases.sh --svg` page carries the two whole and no layer. Source IDs and gameplay geometry stay fixed
in both.

Each runtime replacement matches the SVG's native dimensions and functional anchors.
Identity/export variants retain their documented source-derived canvas sizes. Registration preserves
the redrawn artwork's real transparency rather than stamping the SVG's primitive silhouette
over it. Opaque ground stays opaque; outlines, transparent gaps, internal placement and visual
quality require inspection alongside dimension and anchor checks.
Each parent has a baked page pushing the stroller and one carrying the baby, and the stroller is
a page of its own; `Stroller` acquires the parent's one it is drawn from as it enters the tree, and the stroller's. The bake mode and the
pose selector never reroll a presentation.
The [record of the parents in the game](evidence/golden-magpie-parents-in-game-2026-12-14/README.md)
documents the rendered pushing pictures: the models they come from, how a render becomes a picture of the
game, and the captures. The stroller's shadow and the baby's cue share its drawn place, that of the view
drawn; the collision body keeps its separate ground-plane position.
The [city prop record](evidence/comic-city-props-2026-09-12/GENERATION.md) covers trees,
their opaque ground bed, the overhead bollard cap and rooftop equipment.
The [tile generation record](evidence/style-transfer-tiles-2026-09-12/GENERATION.md) preserves
the terrain sheets, source-pair manifest and native/repeated-neighbor comparisons. Ground tiles
use fixed cell extraction because every pixel belongs to a filled tile, including its edges.
The [ground component recipe](evidence/layered-ground-2026-09-12/GENERATION.md) retains the
grass clumps the game draws, among components it has no use for. It also prepares
the soft grass base offline by blending four quarter-turn orientations with equal
contributions.
The [engine layout recipe](evidence/layered-ground-layout-2026-09-12/GENERATION.md) assembles
those components in generated streets, junctions and grass patches; of these the game draws the grass.
The [forest runtime probe](evidence/grass-runtime-2026-09-12/GENERATION.md) checks the actual
Main scene's loaded forest and park materials and records the ground cells around a reported location.
The [quiet-square recipe](evidence/quiet-square-2026-09-12/GENERATION.md) documents its muted
cool-stone paving and repeated-neighbor review.
The [plaza recipe](evidence/plaza-paving-2026-09-12/GENERATION.md) retains its larger slab layout
and the same muted-stone constraints, with frozen neighboring materials for repeat review.
The [paving joint recipe](evidence/paving-boundary-joints-2026-09-12/GENERATION.md) owns the final
boundary joints across the paving family and reproduces the accepted runtime tiles from frozen
materials. The [shared damage review](evidence/shared-damage-2026-09-12/GENERATION.md) compares
the common hairline, cracked and broken stencil variations over every supported floor base.
The [stoop step-face recipe](evidence/stoop-bottom-face-2026-09-12/GENERATION.md) appends an
existing brown riser band and compresses the tile back to its native height; its verifier checks
the complete runtime paving family against the registered materials and this final stoop derivative.

## Review

Review the detail at gameplay size, consistency across animation frames, transparent gaps,
ground contact and unchanged placement. Pixel registration alone does not establish acceptance.
A conversion to PNG waits until the player finds a use for one. Since that rule they have asked for
the crowd's car and the crowd's pedestrian, which are in the game. [PLAYTEST-51](playtests/PLAYTEST-51.md) records the
approval and source-first requirement. Workflow approval does not replace each asset's review.

Use the [illustrated PNG skill](../.claude/skills/illustrated-png/SKILL.md) for integration.
Historical artwork and instructions are indexed in `DECISIONS.md`; the rejected graphics
archive is evidence only and must not become a style reference.
