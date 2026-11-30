# coral-newt — The art tools: a defect check that names a defect where it is, and rulers in the preview · 2026-11-30

The chirp study's two art ideas (pxl's critic, vex's and kiln's rulers) are built as three tools, rebuilt from the published descriptions in the project's own Python with Pillow (already a dev dependency); none of the studied code is imported or run.

**`tools/art-defect-check.py`** reads a rendered PNG and names each defect at its pixel box (and in asset units with `--scale`), with an overlay picture `<name>-defects.png`. Kinds: stray pixel, speck, pinhole, off-palette flat colour, near-duplicate flat colours, edge clip, a gap in a `--tile`, a baked checkerboard. Exit 0 clean, 1 defects, 2 bad usage. An SVG is refused: the check reads a render, and a render is the thing svg-art asks the agent to look at.

**`tools/svg-preview.sh`** renders SVGs with the game's own parser (`Image.load_svg_from_string`) in a scratch project with no autoloads, so no import pass is needed first, and writes per scale the raw render and a `-rulers` picture. **`tools/art-rulers.py`** draws the rulers: labelled ticks in asset units at a step of 1, 2 or 5 times a power of ten that keeps labels apart, over a neutral background, in a margin so the art is never covered; `--grid` adds a faint line.

**Picks, open to overturn** (the entry named the kinds and left their thresholds and wiring open):
- **Antialiasing is excused by construction**: the palette and near-duplicate checks read only *flat* pixels, those whose four neighbours are exactly their colour, so a stroke's blended edge is never reported as an off-palette colour. Rejected: a tolerance on blended pixels, which either misses real stray colours or reports every edge.
- **The palette is given**, by `--palette` or learnt from a family's flat colours (`--family`, a colour counts from `--min-pixels`), never guessed from the one picture, which would make every colour of a wrong picture its own palette.
- **The check reads the raw render, not the rulers one**; the preview writes both side by side so the rulers never become defects.
- **Output is capped** at twelve listed and boxed per file and kind, with a count standing for the rest, so a checkerboard does not print a page of lines.
- **Rendering is its own script**, not a flag of the check: the check also reads PNGs drawn by hand or by an illustrated-PNG pass.

Both tools are in the using-tools catalogue, and svg-art's `references/drawing-and-rendering.md` says to run the preview where it asks the agent to look and the check before judging by eye; a clean report is not a review, since the check cannot see a wrong silhouette.

Tests: `tools/test_art_defect_check.py` builds small images with each defect drawn in and runs the check on them; `tools/test_art_rulers.py` checks tick positions against asset units at several scales and that the picture's pixels stay untouched; `tools/test_cli_help.py` and `.sh` hold the help and rejection cases. Evidence: `docs/evidence/art-checks-2026-11-07/` holds a truck render with rulers and a defect overlay.
