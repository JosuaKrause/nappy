# plaid-chipmunk — A phone frame record before and after the shadow page · 2026-11-30

Drawing her, the pram, the crowd's walkers and its cars' shadows from one baked disc on the shadow layer
cut draw calls on the desktop (`docs/evidence/plaid-chipmunk-shadow-page-2026-11-30/README.md`: 453 to 396
at the median over one stretch of street), and the frame time there did not move. Whether it makes
anything faster is the phone's to say, and the phone was not measured.

**What the phone is asked for.** The closed entry asked for the frame record on the phone's web page
as well as the desktop's; the player dropped only the USB browser trace ("the frame record is enough",
tiny-lark #931), so the phone's frame record stays asked for. The comparison is made on one build, so
that nothing but the shadows differs: `/rc/` (`main`) carries a switch, `polygonshadows`, that draws
every shadow the page draws (hers, the pram's, the crowd's, the props', the signal heads', the closure causes', the cordon officers' and the events') the old way, as polygons inside each one's own drawing. The
crowd's people and cars then also have the old ovals in place of their long shadows, so the two records compare
the shadows as they are now with the old way as a whole. The desktop's figures here are from before the long
shadows, which are drawn anew about 330 times a second on a crowded street; what that costs on the phone is not known. On the
phone open `/rc/?debug=1&framerecord=1&seed=4242&day=2`, walk a stretch (the arterial, north, a little
over a minute) and press `save frames`; then open `/rc/?debug=1&framerecord=1&polygonshadows=1&seed=4242&day=2`,
walk the same stretch and press `save frames` again. Two records, one per reading, the same build,
seed, day and walk. Does the `draw` and `render` time of a drawn frame fall without the switch, and do
the draw calls fall by about the desktop's fifty to sixty (the arterial walk's saving; a park holds about twenty more)? It can be made at any time once this has merged.
