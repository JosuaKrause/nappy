# Player SVG authoring sources

This is the active authoring directory for both parents carrying the baby. Pushing the stroller, they are
rendered from models (`docs/GRAPHICS.md`, "The modelled parents and the stroller"), and the pushing sources
here are the drawings those models were made after: no game picture is paired with one. The female sources preserve
the high-fidelity F (carrying) and P2 (pushing) artwork used to create the accepted PNG sprites.
The male sources supply a short-haired parent in a blue overshirt, with the same functional
registration and complete pushing/carrying pose matrix. The runtime catalogue supplies the game's
vector artwork. Every state contains contact and together poses for every authored direction.

The runtime SVGs under `art/rig/` are what a `tools/bake-atlases.sh --svg` bake carries, and the
accepted PNG counterparts beside them are what the default bake takes when their dimensions
match. Keeping
the authoring copies under `docs/graphics-creation/player/` prevents high-fidelity generation
references from becoming an implicit runtime fallback.

`manifest.json` records the byte hashes, native canvases, runtime-to-authoring pairing, frame
roles, accepted PNG hashes, and the generation recipe for both carrying families.
The player-approved final father B overrides record their accepted generated source and the
preserved original registered PNG, so provenance does not rewrite historical output. The existing
carrying front-diagonal SVG remains an editable fallback: its same-side leg tracks
were aligned after the approved raster removed the rejected crossed pose, so it is not claimed
as the raster's generation source.
The recipe links point to the retained P2 pushing, F carrying and
[male player records](../../evidence/male-player-2026-09-19/GENERATION.md), which preserve source
inputs and reproduction instructions. Male authoring SVGs and runtime fallbacks are byte-identical;
the female high-fidelity creation references remain separate from their runtime fallback artwork.
