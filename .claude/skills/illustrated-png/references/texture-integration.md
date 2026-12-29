# Texture integration procedure

## Preserve inputs

Read `docs/VISUALS.md` for reference roles. Preserve the SVG, its native and enlarged raster, and
the exact prompt and reference paths; rejected-graphics governs which generated outputs and drafts
are retained.
Generation need not reproduce identical pixels; extraction must be reproducible from the saved
output.

For a direct-PNG family explicitly authorized under illustrated-png, preserve the reviewed
generated source, exact prompt and references, hashes, native dimensions and registration
recipe in place of an SVG source. The exception is scoped to the authorized family.

Each family's generation, registration and rebuild commands are in its own evidence folder's
`GENERATION.md` or `README.md`. Run Python recipes with `uv run`, and choose a
fresh output directory each time. Inspect retained highlights and transparent gaps; registration
alone does not establish faithful interior geometry or sufficient gameplay detail.

## Integrate

Place reviewed derivatives at `art/illustrated/svg-transfer/<family>/<name>.png` for the
corresponding `art/<family>/<name>.svg`. Keep the native canvas dimensions and placement.
Authorized direct PNGs use a named `art/illustrated/<family>/` folder and direct atlas membership;
their reviewed dimensions and anchors define registration without a placeholder SVG.
Do not change draw offsets, camera scale or animation to compensate for a misregistered transfer.

## Verify the player's checkout

Read the verify skill, then run from the folder the player will use:

```sh
tools/bake-atlases.sh --without-godot
tools/bake-atlases.sh --test-without-godot
tools/game.sh shot <out.webp> 4 --seed 4242 --walk 2s3e
./tools/lint.sh
git diff --check
git status --short
```

The flag is the new game's bake; without it the script bakes the old game's pages, with Godot.

Inspect every error, the bake's included. The full suite runs in CI. The commands that build the
page bake in the default PNG mode, so an `--svg` bake cannot be captured through them. Compare against
the SVG with source previews at the same scale (**svg-art**, `references/drawing-and-rendering.md`,
"Render with the baker's painter"). Keep captures bounded to one or two shots. Preserve only the relevant artifacts with the provenance
session-captures requires, and record build, flags and coverage in the entry's decision record under
`docs/decisions/`.

For comic redraws, preserve generated alpha within the native canvas and align functional
anchors. Save the actual registration script with each family. Opaque terrain retains full
coverage and directional joins retain their functional alignment.

Review appearance at gameplay scale, frame consistency, silhouettes, transparent gaps and ground
contact. A still does not verify smooth motion or every facing. Keep unverified gates explicit,
and review each family before accepting its derivatives into the asset catalogue.
