# plaid-chipmunk — A phone frame record before and after the shadow page · 2026-11-30

Drawing her, the pram, the crowd's walkers and its cars' shadows from one baked disc on the shadow layer
cut draw calls on the desktop (`docs/evidence/plaid-chipmunk-shadow-page-2026-11-30/README.md`: 453 to 396
at the median over one stretch of street), and the frame time there did not move. Whether it makes
anything faster is the phone's to say, and the phone was not measured.

**What the phone is asked for.** The closed entry asked for the frame record on the phone's web page
as well as the desktop's; the player dropped only the USB browser trace ("the frame record is enough",
tiny-lark #931), so the phone's frame record stays asked for. The two builds to compare are both live
once this has merged, so the comparison can be made whenever the player plays: the root site
(`https://nappy.josuakrause.com/`, the released build, which draws the shadows as polygons for as long
as `tools/root-release.txt` names a release older than this change) against `/rc/` (`main`, which draws
them from the shadow page). On the phone open each with `?debug=1&framerecord=1&seed=4242&day=2`, walk
the same stretch both times (the arterial, north, a little over a minute), and press `save frames` on
each, so that two records are kept, one per site. Does the `draw` and `render` time of a drawn frame
fall on `/rc/`, and do its draw calls fall by about the desktop's fifty?
