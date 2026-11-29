# The crosswalk between its curbs, and the move across it

The crosswalk and cross-the-street pictures read badly (inbox #1830 in 2026-11-29-jolly-llama): the cream stripes vanish into the white paper, and a square cut from the middle of a crosswalk has neither the road it lies on nor the two curbs it joins. For crossing the street the player's words give two options, an arrow drawn on top of the street spelling out the move, or a symbolic way to indicate switching the side.

**What the item builds** (it builds on #1828, the signs the bubble carries and the arrows item before it):

- **First, a look sheet** of both layouts below, with and without the arrow, beside the two-by-two of #1828, at the bubble's size, before any code. If a layout does not read, the fallback is built for it and the pull request says so with the sheet: the symbol for switching sides for cross the street, and the upright layout on every street for use the crosswalk.
- **The crosswalk is drawn between its two curbs, laid the way the street runs on screen**: for a street running up the screen, a half curb tile, two crosswalk tiles and a half curb tile, over a quarter road tile at each end; for a street running across the screen, the same turned, with three crosswalk tiles so the stripes are wider than the arrow that lies on them. All of it is the street's own composed tiles, and a layer of a picture may be a part of its tile. A ground with no crosswalk tile answers no picture. Proposed: the layouts; the risk is that a stripe is under two pixels thick where the street runs across the screen.
- **Cross the street carries a blue arrow drawn on the stripes**, from her sidewalk to the far one, as it lies on screen (the player's first option, proposed as the pick; the alternative is the symbol), and comes down on the far sidewalk. The direction is the way across the street she stands in, on each of the four sidewalks a street can give her.
- **Use the crosswalk shows the same picture with no arrow**, since it claims no direction; the two differ only by the missing arrow and give the same advice. The arrow is one SVG under `art/ui/` with its atlas line, and a sign is laid on the picture at its middle.
- **The Review-tab item** gains these two bubbles and replaces the one of #1828.

**Left open, named in the pull request**: cross the street still answers any solid body on her sidewalk, a checkpoint hut among them, where the hut bubble's advice is the right one (the record cozy-finch names it); not in this build.

**Looked at**: use the crosswalk, stepped into a road running across the screen and into one running up it (day 1); cross the street at the delivery van on day 3, and on day 1's lesson where her sidewalk is shut just past the junction, each with the arrow pointing at the far sidewalk as it lies on screen. Whether the crosswalk between its curbs reads at the bubble's size, most of all where the street runs across the screen, is what only a run answers.
