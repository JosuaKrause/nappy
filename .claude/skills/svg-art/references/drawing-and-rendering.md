# Drawing an SVG family and rendering it

Read this before drawing or revising an SVG and before rendering one for review: how a family is
drawn so its views and states agree, and how a source preview is made with the baker's painter.

## Draw and compare

Start with the silhouette, then major material planes, then sparse details that remain legible
at gameplay scale. Match the family’s muted palette, dark outlines, light direction and detail
density. Sample existing SVG colours and stroke widths; do not impose one width on every scale.
Use transparent margins for decals and actors, but preserve a tile's required ground fill.

The renderer mixes overhead ground with upright actors. Draw a vehicle's side and end views as
separate projections; rotating a side-view picture does not create an end view. Keep people
upright in scenes spanning either road axis. Check how the caller interprets the suffix:
checkpoint gate suffixes name the **road** axis, whereas a scene suffix may name its canvas axis.
For an orientation correction, swap existing bindings when that is all the request requires.

For modular states, preserve the shared canvas and the meaningful fixed point: a gate's hinge,
a person's feet or a hut's ground anchor. Annotate non-default anchors inside the SVG. Ground
decals use their centre; standing sprites usually use bottom centre through `Sprites`.

Compare a character's state variants as one family: each parent carrying the baby must be
recognizably the same person pushing the stroller, preserving clothing and proportions across
every facing. Keep shared head geometry consistent between gait frames. Trace each leg
continuously from hip to shoe instead of using a color swap as an opposite step (see the
illustrated-png skill's [walking-frame correction toolbox](../../illustrated-png/references/leg-contact-corrections.md)
for donor selection and diagonal-contact anatomy). Review the whole facing/frame/state matrix
together. PNG transfer is on hold (`SKILL.md`); what a transfer asks of a reviewed matrix, shared
generation grids and matching existing derivatives, is the illustrated-png skill's.

Use contact shadows beneath individual objects. A scene containing empty roadway should not
inherit one full-width ellipse across its people, cars and gaps. Check whether runtime code adds
a shadow or redraws the body for a halo before baking one into the texture.

**Separate partial motion from its stationary picture.** When only part of a sprite changes, the
static owner omits those moving pixels and retains the stationary scene while a separate registered
sprite or layer animates the moving part. A composed city block stays a still drawing. Static
layers may overlap the moving crop to supply background revealed between phases or foreground
occlusion in front of it; remove duplicate moving pixels rather than cutting holes in unchanged
art. Compare every recomposed phase with the complete sources and preserve painter order. A moving
part's bounding box does not prove that all static pixels inside it belong to the animation.

Review material recognition rather than detail count: pipes need visible hollow mouths, a skip
needs an open rim, wrecks need readable damage, and craters need uneven broken ground and concave
shading. Regular concentric rims or radial spokes can read as manufactured structures. Choose
details for the particular object rather than treating these examples as mandatory decoration.

## Render with the baker's painter

Validate XML separately from rendering. `./tools/lint.sh` checks tracked SVGs; for a newly created
untracked file use `xmllint --noout path/to/file.svg` or pass its path explicitly to the lint tool.
XML comments cannot contain double hyphens.

Render with `tools/svg-preview.sh --out <scratch> [--scale N]... [--grid] <svgs>`: it draws them with
the painter of the bake without Godot (`tools/bake-without-godot/`), so no engine and no import is
needed, and writes per scale the raw `<name>@<scale>x.png` and `<name>@<scale>x-rulers.webp` (`--png`
writes it as PNG), the same render over a neutral background with rulers in the SVG's own user
coordinates (its viewBox origin and size applied) along the top and left.
**Open the rulers picture where this skill asks you to look**, and read a position, a width or a gap
off its ticks (`--grid` adds a faint line at each labelled step), which is the coordinate to write in
the file, instead of guessing it; the raw picture is the one the defect check reads, and it refuses
a rulers picture. One call takes SVGs of distinct names only.

**The old game's pages are still Godot's until the new game takes its place**, and Godot's reader is
not this one:

- **A drawing the painter cannot paint fails by name** (a text, a mask, a filter, an image, an element
  or attribute it does not know, a color name it does not know, XML that is not well formed), though
  Godot's reader may draw it without what is named. Change the drawing: the new game's bake stops
  on it.
- **A paint Godot's reader does not read, it paints black or not at all, without a word.** It reads a
  color's name, `#rgb`, `#rrggbb`, `rgb()` of three values with commas, `hsl()` of three values with
  no unit on the hue, `none`, `currentColor` and `url()`, as far as drawings made for it showed.
  The preview names any other paint in a `note:` line: `rgba()`, a hex color with an alpha,
  `transparent`, `inherit`, `rgb()` without commas or with a fourth value, `hsla()` among them. Write
  `none`, or a color with `fill-opacity` or `stroke-opacity`.
- **Smoothed edges differ a little, a dash on a curve begins a pixel or so otherwise, and where a
  stroke crosses itself Godot's pixel is the more solid one.** To see the old game's own pixels, bake
  (`tools/bake-atlases.sh`) and read the page.

**Open and inspect the saved images.** A successful command only proves that a file was written.
Run `uv run python tools/art-defect-check.py --scale <render scale> --overlay-dir <scratch> <raw PNGs>`
on each raw render first (`--family` the neighbouring family's PNGs, or `--palette`, for the palette check;
`--tile` for a tile): it names stray pixels, specks, pinholes, off-palette and near-duplicate flat colours,
art cut off by the canvas edge and a baked checkerboard at their coordinates, in asset units too, and boxes
them on an overlay to open (the asset units here are pixels over the render scale, not viewBox
units; the rulers picture has those). A clean report is not a review: it cannot see a wrong
silhouette, and its palette checks read only flat pixels, so a detail under three pixels across (a
2x2 patch, a line one pixel wide) is never off-palette and reads clean; the box of a palette finding
is the flat interior, one pixel inside the patch's edge.
Review native size for recognition, enlargement for malformed joins and clipping (read the rulers
picture for where), and a neutral
or representative ground background for transparency. Contact sheets help compare families;
label fitted cells as fitted, since they do not establish shared world scale. Render every
changed directional/state variant from its current SVG, not an earlier cached PNG.

For an existing runtime binding, take the smallest useful gameplay capture through `verify`:
choose a reproducible seed, day, location and normal camera scale that actually exposes the object.
Check both axes when direction matters. Prepared unbound assets need source previews, not invented
runtime behavior just to photograph them. Iterate on visible defects, rerender the changed parts,
and preserve the final evidence through `session-captures` where it is a gameplay run.
