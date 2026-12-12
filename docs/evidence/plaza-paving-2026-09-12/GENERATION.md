# Plaza paving registration

The runtime plaza tile is generated with the built-in image generation tool. The retained raw
output is `source/plaza-generated.png`; registration is a direct LANCZOS downsample to a 32×32
fully opaque PNG with no recoloring or paint-over. The authored `assets/tiles/plaza.svg` remains
the subject authority: one tile-wide top and left edge joint around a larger slab, rather than
the quiet square's four-quarter center seam.
The [paving joint recipe](../paving-boundary-joints-2026-09-12/GENERATION.md) owns final runtime
registration for the paving family. The plaza has complete joints and retains these material pixels.

The exact generation prompt was:

```text
Use case: style-transfer.
Asset type: seamless top-down 32×32 game ground tile, generated at high resolution for direct downsampling.
Input images: Image 1 is the existing plaza PNG, comparison only; Image 2 is the accepted quiet-square PNG, identity and muted-material constraint only; Images 3, 4, and 5 are neighboring sidewalk, asphalt, and grass base materials for value comparison only. Approved urban/cardinal comic references were inspected separately for style only. The authored plaza SVG is the subject/layout authority.
Primary request: Regenerate plaza paving as darker muted cool gray stone with low-contrast fine texture and clean repeating joins.
Subject/layout: Preserve the authored plaza tile's larger slab layout: one broad slab spanning the tile with a single tile-wide edge joint along the top and left edges, rather than the quiet-square four-quarter center cross. The joint must repeat cleanly across horizontal and vertical neighbors. Full-bleed tile.
Style/medium: crisp hand-inked comic-game ground material, top-down orthographic, pixel-friendly after direct downsampling, restrained authored stone variation.
Color palette: neutral/cool muted gray slate, aligned with the accepted quiet-square's darker cool stone; darker and less warm than the old plaza; between charcoal asphalt and warmer sidewalk, compatible with the muted grass base. Avoid pale beige and bright whites.
Lighting/mood: flat diffuse overcast lighting; uniform illumination; no directional gradient, glare, vignette, or bright focal patch.
Materials/textures: subtle fine stone grain and restrained slab wear, low contrast so actors and route markings remain legible.
Constraints: fully opaque 32×32 tile after registration; only plaza paving and its slab edge joint; no curb, road paint, crosswalk, grass, trees, furniture, people, vehicles, shadows, border, watermark, text, or transparent background. Do not alter the SVG or invent additional slabs.
```

The built-in generator's raw output is retained, recompressed (a palette, scaled to 1129×1129) to fit the 1 MB file cap. The registration script records its hash,
the source SVG render, approved style references, the old plaza brightness reference, the approved
quiet-square identity reference (SHA-256 `ab2778c32eba5d5719211a501baeb6fd85153a34cf736370c62174f568961029`),
and frozen neighbor materials. A later rebuild copies only these frozen inputs and does not read
installed runtime textures. The fresh-output guard refuses an existing output directory, and
`install` requires the explicit `--replace` flag. `-h`, `--help`, and unknown arguments are handled
by argparse.

Source render and registration commands:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script docs/evidence/plaza-paving-2026-09-12/render-plaza-source.gd -- \
  --output /private/tmp/plaza-svg-8x.png \
  --source assets/tiles/plaza.svg
uv run python docs/evidence/plaza-paving-2026-09-12/register.py build \
  --input-bundle docs/evidence/plaza-paving-2026-09-12/bundle \
  --raw docs/evidence/plaza-paving-2026-09-12/source/plaza-generated.png \
  --output-dir /tmp/nappy-plaza-rebuild
diff -ru docs/evidence/plaza-paving-2026-09-12/bundle/registered /tmp/nappy-plaza-rebuild/registered
diff -ru docs/evidence/plaza-paving-2026-09-12/bundle/review /tmp/nappy-plaza-rebuild/review
uv run python docs/evidence/plaza-paving-2026-09-12/register.py verify \
  --bundle-dir docs/evidence/plaza-paving-2026-09-12/bundle \
  --target assets/illustrated/svg-transfer/tiles/plaza.png
```

`review/repeat-neighbors-native.png` and `review/repeat-neighbors-4x.png` show repeated plaza
tiles and the neighboring sidewalk, asphalt, and grass materials. The manifest records dimensions,
opacity, source hashes, and mean RGB brightness for comparison with the old plaza and shared bases.