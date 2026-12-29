# The bake of the pictures with Godot and without it, side by side

**Why:** when the new game takes the old one's place its sheets of pictures are baked without Godot
(`tools/bake-atlases.sh`, the word `BAKER`). This is the last look at the two before that, and at the
preview of an SVG (`tools/svg-preview.sh`), which draws with the second baker's painter.

**Where:** commit `eb57ed1f20fb1e93a6195452ae346395e2d5d5c7` (`refs/pull/3042/head`), Godot 4.7.2 and resvg 0.51.

**How:** `tools/bake-atlases.sh --force` and `tools/bake-atlases.sh --without-godot`, then
`uv run python tools/compare-bakes.py --godot assets/atlases/baked --ours build/bake-without-godot
--out <folder> --worst 10`; the same with `--svg` on both bakes. The previews: every SVG under `art/`
rendered at scales 1 and 4 by `tools/svg_preview_render.gd` (Godot) and by the program
`tools/svg-preview.sh` runs, and each pair measured as `compare-bakes.py` measures (over black and over
white, a pixel's difference the largest channel difference, 0 to 255).

## The default bake

Every picture is compared on its own canvas, so where it lies on its page does not count.

| pictures | how many | what differs |
|---|---|---|
| from a PNG, and the drawn shadow disc | 16997 | nothing |
| from an SVG, the same as seen | 12 | nothing |
| from an SVG, 24 of 255 at most | 166 | nothing over 24 |
| from an SVG, over 24 and at most 64 | 122 | edges smoothed a shade otherwise |
| from an SVG, with a pixel over 64 | 10 | 14 pixels in all, largest 72 |

Of the 320933 drawn pixels of the SVG pictures, 138764 differ at all, 427 by over 24 and 14 by over 64.
Baked with `--svg` (317 pictures from an SVG) the totals over 24 and over 64 are the same.

The bake without Godot also holds pictures Godot's has not, which the old game puts together as it
starts (the grass variants, the curbs in the route's yellow, the mountain above its foot) and the sheet
of letters; its own tests hold those.

- `worst-01-10.webp`: the ten worst pairs, at the game's size and the worst part four times that.
- `by-sheet.tsv`: the numbers for every sheet of Godot's bake.
- `table.tsv.gz`: the numbers for every picture from an SVG.
- `summary.txt`: what `compare-bakes.py` prints.

## Sorted

- **A difference nobody can see:** all of them. Edges are smoothed a shade otherwise, and in ten
  pictures (the cyclists, the pelican on a bike, the flame, a running squirrel) one or two pixels where
  a stroke crosses itself are two thirds as solid as Godot's.
- **To mend in the baker:** none. The crossing pixel is how Godot's painter adds up a stroke that lies
  over itself; taking that on means another painter, for one pixel a picture.
- **For the player to look at:** none needs an answer.

The limit: the pairs are still pictures; nothing was watched moving.

## The preview of an SVG

`preview-ten-drawings.webp` shows ten drawings at scale 4: Godot's reader, the baker's painter and where
they differ. At scale 4, 17 of 365 drawings have a pixel over 64, on edges, and the largest is 114.

Drawings made to find where the two read a file differently gave these; they are not every form there
is:

- A paint Godot does not read it **paints black or not at all**, silently: `rgba()`, a hex color with an
  alpha, `transparent`, `inherit`, `rgb()` without commas, with a fourth value or out of range,
  `hsla()`, `hsl()` with a unit on the hue or a fourth value. It reads a color's name, `#rgb`,
  `#rrggbb`, `rgb()` of three values with commas, `hsl()` with no unit on the hue, `none`,
  `currentColor` and `url()`. No drawing under `art/` writes another. The preview names one that does.
- Godot draws, and the painter refuses by name: a text (`art/logo.svg` and `art/icon_stroller.svg`,
  which no sheet holds), XML that is not well formed, a missing namespace, a color name or an attribute
  the painter does not know, a shape of no width.
- A dash on a curve begins a pixel or so otherwise.
