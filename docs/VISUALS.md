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
`art/illustrated/<family>/` — and none of them is among the files the page is served. *"they
should cease existing in the build once they get baked into an atlas."* Nothing in `game/` draws
from a source: the game asks for a picture by the region name it is baked under, `<family>/<name>`.

What stays under `assets/` is what the bake and the page read beside the pictures:
`assets/atlases/membership.json`, `assets/ground_layers.json`, `assets/ground_tileset.tres`, which says
which region each number of floor is, `assets/cordon_hands.json`, where the officers' hands are in their
pictures, and the noise the harbor's water is worked out from (`assets/shaders/harbor_noise.png`).
The identity images — the wordmark, the stroller icon sizes and the social card — are `art/`'s too;
the application icon is the repository root's own `icon.png`.

A region changes no picture: it reports its source's own size, the empty part of its canvas
included, so scale, offsets, mirroring,
anchors, shadows and sorting read exactly the numbers they read from a texture of its own.
Drawing transforms, animation timing, ground anchors, sorting, collision and camera framing
are the game's, not the picture's.

## Baked atlases

`tools/bake-atlases.sh --without-godot` writes one PNG page per group of `assets/atlases/membership.json` into
the gitignored `build/bake-without-godot/`, beside `build/bake-without-godot/regions.json` — where
each picture sits on its page, how big it is and which part of it the page holds —, the compact form
of that table the game reads (`build/bake-without-godot/pictures.txt`), and
`build/bake-without-godot/bake_manifest.json`, which records the SHA-256 of every input the bake
read. Without the flag the script runs the old game's bake. The new one is a program of its own (`tools/bake-without-godot/`), run on our machines only: a
PNG is taken as it is, an authored SVG is painted at its own size, and the colors of a picture's
clear edges are filled in. Sprite groups get a transparent one-pixel border around each region
and opaque tile families an extruded one, so a filtered sample at a region's edge reads the
picture rather than its neighbor.

**A sprite is on its page as the part of its canvas that is not empty**, with one empty pixel round
it so that a filtered edge fades as it does on the whole canvas. Most of a walker's canvas is empty,
and a page's memory is its area whatever is on it. The table holds the canvas's size and where on
it the part begins, `paint::Region` answers the whole canvas's size, and nothing that draws one
knows of the cut: a picture is anchored, mirrored, scaled, turned and cut into slices by its canvas.
Two kinds are laid whole. **The pages with an extruded border** (a group whose `padding` is
`extrude` in `assets/atlases/membership.json`) hold tiles and the parts of a front, whose edge pixels
are repeated round them. **And a picture its group lists under `whole`** in
`assets/atlases/membership.json` is one drawn by coordinates on the page: the burning building's
smoke, a strip that begins again where it ends. The cut saves memory on the graphics card and not
download, since empty canvas costs next to nothing in a compressed page.

**The presentation mode is the bake's, and there is no other.** The default bake takes the
illustrated PNG wherever one exists beside the SVG, the authored SVG's raster everywhere else, and
direct PNG members in both modes. A PNG whose size is not its SVG's fails the bake by name rather
than being quietly swapped for the SVG, since the game has no second copy to fall back to.
`tools/bake-atlases.sh --without-godot --svg` selects authored rasters for paired assets while
retaining direct PNGs, which have no vector fallback. That is a custom local build:
`tools/game.sh page` packs the default bake. A run cannot ask for the other mode, because the
pixels on the page are the ones the build chose.

**And a page holds what its own mode draws.** A group in `membership.json` lists the pictures
both bakes carry under `members` and the ones only one of them draws under `members_png` and
`members_svg`; a bake reads, hashes and packs its own mode's two lists and never looks at the
other's, so changing a picture only the other mode draws leaves this tree up to date. The
`ground` group is the one that needs it: grass and forest are the layers they are put together from
in a default bake, and two whole pictures in an `--svg` bake. Any other key in a group record, or a
picture listed twice in the mode being baked, fails the bake by name.

**The new game's bake cuts some of these pages further** (`tools/bake-without-godot/cuts.json`,
read by that bake alone): the policeman, the guard, the robber, the man who shouts, the man with the
leaf blower, whoever walks a dog (with the dog) and the charging dog, each with his long shadow, what is in the parks with
its shadows, the ground at the city's edge and the smoke of the burning building lie on pages of their own, so that a day
fetches nothing of a page it cannot show, and a run's first picture waits for nobody who is not in it. A page of
which the cuts leave nothing (`men`) is none of the new game's. A cut names the beginnings of paths, so a new picture in
such a folder goes to its page by itself. The pictures keep their names and pixels.

**A page over the limit lies on several sheets** (inbox #3107 in breezy-llama; `tools/bake-without-godot/src/page_limit.rs`), so
that nobody waits for one large file alone. The same `cuts.json` names the limit, in bytes of the PNG the bake writes; the sheet
the page fetches is about two thirds of that. The first sheet keeps the page's name and the next are `<page>-2`, `<page>-3`, so a
page's own name has no `-` in it. **What belongs together is never taken apart**: a folder is one thing, a person with every pose
and their long shadow, and has a sheet of its own where it is heavier than the limit. A folder that holds many things, the parts
of the houses' fronts say, is named there as a kit with how many words of a picture's name its thing goes by; its things fill the
sheets in the order of their names. Two pages stay whole: the ground, some of whose pictures are put together from others, and
the buildings, whose outlines are read off them. So does a page by number, whose pictures share their colors. No code names a further
sheet: a day asks for a page, and the start for a picture.

**The pages are baked on demand and never committed.** `tools/game.sh page`, and so
`tools/game.sh serve`, `shot` and `burst`, calls the wrapper first, so nothing has to be
remembered. It compares the recorded hashes against the tree, and bakes only when a source has
moved, an illustrated PNG has appeared beside an SVG the last default bake drew from its own raster,
or the mode on disk is not the mode asked for.

`tools/page-files.py` packs what the page fetches beside its program from the bake alone: each page
as a WebP sheet without loss, the sheet of letters with its font's license, and the table of what is
where. So no source of a picture is in what the site serves. The table answers a picture's own size
with no sheet fetched at all.

## Colors by number

**A long loop of large pictures is held as numbers in place of colors.** The burst water main's water is 192 pictures as large as
the hole it is in, 48 for each kind of street it may stand on, all of them needed on one day. They are numbers for the graphics
card's memory, one byte a pixel in place of four. The new game does not have that gain yet: it uploads every sheet in full
color, so there a page by number takes as much as any other. What stands still of it is one picture each, in its colors.

- **The sources** hold at most 255 colors a page, chosen over all the pictures of the page together
  (`docs/evidence/curly-walrus-the-main-washes-out-the-street-2026-12-24/colors.py`). A half-clear edge is a color of its own.
- **A group with `"by_number": true`** in `assets/atlases/membership.json` is baked as a gray page: a number for each pixel, 0
  where the picture is quite clear, and in four rows below the pictures the red, the green, the blue and the clearness of each
  number. A 256th color fails the bake.
- **The painter reads the colors** of a picture drawn with `Shine::ByNumber` and the line of its page's colors
  (`game/crates/painter/`). Whoever lays such a picture like any other shows black and white noise, so whoever draws one asks
  `paint::Region::is_by_number` and says that line.
- **What is shown small is never one of them.** A badge lays every picture as it is on its page and filters it, and so does a
  thought bubble with what it shows as the street draws it (a loud van), so the water main's badge picture is a small one of
  its own, in its colors (`rows::StreetLoop::icon()`).
- **The shader reads whole pixels**, whatever filter the sheet has, since a mix of two numbers is the number of some third
  color. So a page by number suits pictures drawn at their own size, and its colors keep the day's light, the dye of what is
  drawn and the draw order of any other picture.
- **The page has to reach the card with every number as it was baked**: the sheet is packed without loss, the browser decodes
  it with no premultiplying and no color conversion, and the card holds no smaller copies of it.

## A fallen house front

**The heap lies on the ground right under the gap its wall left** (inbox #2800 in brisk-alpaca). A house shows its front in the lowest
`floors` times 64 px of its lot and its roof above that, so a roof is drawn as much farther up the screen than the ground under it as the
house is high, and every side follows from it:

- **A west or an east wall** leaves a gap in the roof's side edge, `floors` times 64 px farther up the screen than the heap. At three
  floors the two do not meet, and the edge between them is torn down to the heap. No house of more floors loses one.
- **A south wall** is the front itself: it stands open floor by floor over the heap at its foot, the windows beside the break empty and
  the lowest boarded. There is such a front for each number of floors up to three, and a higher house keeps its own.
- **A north wall** leaves its gap in the roof's far edge, and what shows past that edge is the ground right behind the wall. There the heap lies.
  It says nothing of how high the house is, so a house of any height may lose it.

Which walls a house may lose goes by the pictures there are (the crate `houses`). A wall that fell outward leaves no brick on its roof. A heap is as deep on the sidewalk under a roof as on the other one.

## When a page loads

**A picture is not fetched in the frame that needs it** (*"we cannot start loading something in the
frame we need it"*, M171, the groups and the moments a page may load). The page asks for all a day can show
before the day is walked (`game/crates/the-game/src/play/days_sheets.rs`, `game/crates/shell/src/sheets.rs`):

- **Before there is a city** it asks for the sheets that every title's street is drawn from (`FIRST_SHEETS`, and
  `FIRST_PICTURES` for what lies on a further sheet of its page). That is a head start: what the title waits for is told by its
  picture alone.
- **Before the title** the street behind it is drawn from the first moment there is one, each picture in it as
  soon as it is here, and people and cars move in it. The title waits for all that street draws and for nothing else, the run's
  parent among what comes after it, since nobody walks there. Then its words, its
  buttons, the version and the page's own links come together. No press is heard before that. A page that opens on the walk itself is dark until the whole day is here.
- **As a day dawns** it asks for everything that can show up on it: what stands in the street, the crane
  that shuts one among it, the looks of the events the plan has placed and of those that may still come,
  whom the day can bring (`game/crates/the-game/src/comers.rs`), what every day draws, the run's parent
  and, in the escape, the parent carrying the baby and the pages of the building. Behind the title of a day
  that opens on a shot of the park, the park's own go first.
- **A walk waits for them** (`game/crates/the-game/src/page/wait.rs`), and goes on without
  them only where nothing has arrived for 20 s. Day 1 waits at the park: its press is answered at once, and the opening
  shot rests there for longer (docs/MECHANICS.md, "The opening shot"). Every other walk waits in the dark: the screen
  before it goes with the press, and the picture is black until the day is there, with the pause alone over it where one is
  opened (`Over`, `game/crates/the-game/src/front.rs`). While another city is made after a restart it is black with nothing on it.
- **No sign says that something is loading** (inbox #3107 in breezy-llama). What is still on its way, with its count, is shown under
  `?debug=1` alone. What did not come is said to everybody: *"A picture did not load: what is on it is missing until it
  comes."*, and of a game that never starts *"The game did not load: tap to try again."*
- **Every picture names the sheets it draws from**, and the live events are looked over again every few
  pictures. A sheet the day does not need and no picture has named for half a minute is let go of.
- **A day's sheets are held until the next day asks for its own**, so none that both days need is let go of
  between them (PLAYTEST-109).

**What is not here when it is drawn is left undrawn until it comes.** A sheet that does not come is asked
for again and stops nothing; the run log says which one did not load.

**The other parent's page is never fetched**, the choice being fixed for a run. The page of the run's
parent carrying the baby and the pages of the building are the escape's alone, and `cordon_men`, the
policemen who carry the barrier's poles, is day 12's alone.

The ground is drawn from the `ground` page's own pictures (`game/crates/atlas-and-ground/`):
every floor, everything that lies on one and each picture of the modelled family
(`rows::ground_kit`) is a region of it. What is put together is put together by the bake, once
(`tools/bake-without-godot/src/composed.rs`): the grass of parks and forests, whose base and clumps
`assets/ground_layers.json` names, the curbs' twins with the yellow of her route, and the mountain
above its foot. Curbs, street paint, crossings and damage are not composed into tiles: they lie on
the floors, where the ground's paving puts them. Parks and forests have sparse clump arrangements
selected by city seed and tile coordinates, so a daily repaint keeps them where they are.

**The modelled families and one whole tile are in both bakes**: `spoiled` is
its transfer in a default bake. **Grass and
forest are in a default bake as their base and clumps alone**, so each is its composition or nothing: a recipe that cannot be
carried out, for a missing base or grass feature, fails the bake and names what was missing.
A `tools/bake-atlases.sh --without-godot --svg` page carries the two whole and no layer. Source IDs and gameplay geometry stay fixed
in both.

Each runtime replacement matches the SVG's native dimensions and functional anchors.
Identity/export variants retain their documented source-derived canvas sizes. Registration preserves
the redrawn artwork's real transparency rather than stamping the SVG's primitive silhouette
over it. Opaque ground stays opaque; outlines, transparent gaps, internal placement and visual
quality require inspection alongside dimension and anchor checks.
Each parent has a baked page pushing the stroller and one carrying the baby, and the stroller is
a page of its own. The bake mode and the pose selector never reroll a presentation.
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
The [layout recipe](evidence/layered-ground-layout-2026-09-12/GENERATION.md) assembles
those components in generated streets, junctions and grass patches; of these the game draws the grass.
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
