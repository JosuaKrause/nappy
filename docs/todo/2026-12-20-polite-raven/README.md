priority: now
after: 2026-12-19-curly-marmot
after: 2026-12-14-golden-pelican
after: 2026-12-20-fluffy-marten

# polite-raven — Her and the stroller are drawn in sixteen ways · filed 2026-12-20

**The player's words** (the playtest file is `docs/playtests/2026-12-20-teal-ferret.md`, inbox #2485 in teal-ferret). Direct quotes: "so, before the new graphics the player+stroller sort of indicated the precise heading. now, it is just one of 8 discrete directions. it kind of makes sense since now the hands actually connect precisely. how can we make it less jumpy, though? should we add more directions for the player only (not everything needs this treatment)?". The assistant picked sixteen ways for her and the stroller, rendered from the same models, the crowd keeping eight, blending two pictures during a turn rejected, and the cost named (twice the pictures of her and the stroller: walking, running and standing, for both parents). The player answered: "sgtm".

**Read as** (the assistant's reading, not the player's words):
- Her and the stroller are drawn in sixteen ways in place of eight, and nothing else is: the crowd, the cars and every other family keep eight ("not everything needs this treatment"). The pictures are rendered from the models the eight come from, so the hands meet the bar exactly in each, as the player noticed they do now. A turn of 90 degrees then passes through three pictures in place of one, and a walk at an angle between two keys is within 11 degrees of its true heading in place of 22.
- Blending two pictures during a turn is not built. Her hands sit in different places in each picture and a blend would show two sets of hands.
- What is built (read in the code): her facing turns continuously (`Stroller.FACING_TURN_SPEED`, 12 radians a second) and the picture is one of eight chosen by `EightDirection` (`SECTOR_DEGREES`, 22.5, a sector 45 degrees wide; `HYSTERESIS_DEGREES`, 5, a hold at each boundary so float noise cannot flicker it), through `PushingFigure`, one picture per way, from the `mother` and `father` atlas groups in `assets/atlases/membership.json`.

**It comes after the render tool (the filer's sequencing, a proposal).** Sixteen ways is a re-render of the parents and the stroller, and the player asked for the tool that renders families in one command in the same note ("would be cool to have a script to recreate one or more or all textures from models"), but as a wish and not as a gate on the sixteen ways. So the `after:` line naming fluffy-marten, "One command renders the modelled families again and bakes their sheets", is the filer's; if the player prefers the re-render done first by hand, the line goes.

**What this overturns, if anything:** the record golden-magpie (`tools/decisions.sh golden-magpie`, "The run's parent pushing the stroller is drawn from the models, in eight directions") built eight, the stroller at one place for each direction, no picture mirrored, and counted the cost of 151 pictures a parent; that record's choice of eight for her and the stroller is what the player's words replace. Its other choices stay (no mirroring, the stroller scaled about the bar, the wheels turned by `RollingWheels`, the walk and run pictures chosen by the ground covered). Nothing in the records says sixteen was ruled out; the search `tools/decisions.sh --in all "eight directions"` finds the eight-direction style transfer of M109 and the crowd's families, which are not hers.

**Proposed, not asked for:** the in-between pictures' number and place, sixteen at 22.5 degrees from the eight, and the sector's hold, are the filer's; the player named "more directions". The plainer alternative is any other number (twelve would not land on the eight already there).

**Waits:** the `after:` lines name curly-marmot, whose steps come before the new streets, and golden-pelican, whose step G switches them on. This is the orchestrator's reading of "most important for now is getting the rectangular tiles and the new street / sidewalk design we agreed upon" (inbox #2475 in lilac-hedgehog), that nothing else is built until they are on; golden-pelican's entry holds more than G, so the line holds the queue's print longer than the wait. If the player wants it started now, the lines go.

**The band `now`** is the filer's proposal as for a note from playing, which this one is ("it is just one of 8 discrete directions ... how can we make it less jumpy"); the player named none.

**Items.**
1. [sixteen-ways-for-her-and-the-stroller.md](sixteen-ways-for-her-and-the-stroller.md)

**Her carrying the baby in the escape is not here.** The carrying pictures are the drawn `art/rig/<parent>_carrying_*.svg` set, which the render tool cannot reach; the entry bouncy-lark, "Her carrying the baby in the escape is turned sixteen ways", files them (the orchestrator's reading).
