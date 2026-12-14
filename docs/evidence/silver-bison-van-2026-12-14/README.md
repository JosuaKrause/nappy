# The unmarked van before and after the body fix

**Claim and its limits.** The van with its shadow going east, south-east and south, over the body it
had (a capsule of a spine of 11 round 14, 50 by 28) in the top row and over the body it has
(`GroundShape.segment(10, 13)`, 46 by 26) in the bottom row. The picture stands 1px higher going east,
1.7px south-east and 2px south, and the shadow is a little shorter and narrower. It is a rig's
composition from the authored SVGs and the game's own calls (`EventLook.shadow_outlines()`,
`EventLook.body_anchor()`), not a frame of a run; it says nothing about how the van reads in
motion.

**How.** `tools/test.sh probes/silver_bison_van_sheet.gd`, which writes both files to its `user://`
folder. `van-before-after-large.png` is 4 times the game's pixels; `van-before-after-on-screen.png`
is the size on screen.

**Where.** Source revision 66363110e57d7675d59e33a9d96dce832a9423a2, the head of pull request 2274
at the time (`refs/pull/2274/head`).

**Retained:** both PNGs, the only outputs of the rig.

Footprint: 3 files.
