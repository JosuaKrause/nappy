# The thought bubbles' signs: the look sheet, and the bubbles in play (speckled-egret, pull request A)

(Captures are added below once taken.)

## The look sheet, before any game code

`probe/look-sheet.png` fits every picture and sign by the bubble's rule into the 66x46 frame at 4 times
its size, from the baked pages of the branch, and `probe/look-compare.png` sets the wider frame's 28 pixel
box beside a sign against the 18 pixels the old paper would leave. **It is a Python re-statement of the
fit rule (`probe/look-sheet.py`, run from the repository root after `tools/bake-atlases.sh`), not a
capture of the game**: it is for judging the pictures and signs as files. What it settled:

- the wider frame keeps the six approved pictures at their old size (34x20 alone) and gives a wide
  barrier 28 pixels beside a sign where the old paper left 18 (a skip at 0.64 against 0.41, the moving
  van at 0.43 against 0.40 with its middle only);
- the first noise sign, drawn on the mast's own spacing, ran its three arcs together at 12x20; the arcs are
  spaced 3.4 pixels apart and the backing narrowed, so the three read apart;
- the chalk mark alone in the outline's ink at one pass of the chalk's own opacity is faint (the first
  of the three chalk cells); laid twice and fitted by its drawing and a pixel of margin (26x26 of its
  32x32 region, scale 0.77 against 0.62) it reads as the same crossed circle beside the "?".
  The cell of "chalk white, ink edge" is the design's named alternative, shown roughly (a thresholded
  edge), not as it would be drawn.
