priority: parked

# velvet-wombat — A seal's site is asked none of the line questions · filed 2026-12-12

**Where this comes from.** This is the filer's finding, not a note of the player's: the record tawny-moose (`tools/decisions.sh tawny-moose`) ends "Asking a seal's site the line questions, which this makes possible, has no queue entry", and an agent files it here. The band is the filer's proposal and open to the player's overturn.

**What a seal is in play.** A seal is the wall the day stands across a street its route tree does not use, so that nothing off the tree is a way through: before the region wall's day every such street carries one, from it a share of them (`SealPlanner`, `docs/CITY.md`). It is one of nine pictures (a barricade, a burst water main, a works fence, a car accident, a fallen tree and so on). A **hard** seal stands bodies kerb to kerb, so nothing passes it; a **soft** seal takes both sidewalks and leaves the carriageway, so a walker turns away while a car still drives. She never walks through one by design. On days 1 and 2 the planner seals every side street off the tutorial route at its mouth, beside the junction boxes the route crosses. The seals and the region wall's bodies are stood before any row is judged, so each row is judged among them (`RouteLineGround`).

**What is unchecked.** `SealPlanner`'s own class doc says the winnability of the day is "true by construction": a seal never stands on tree ground or on the home street, so nothing it does can cut the route, and "this placement needs no such rule". That holds for the tiles, not for the reach: a seal's bodies, with hers beside them, reach 3.4 tiles for a burst main, and the line rules measure reach (`EventDef.line_reach()`), not the tile a body stands on. The one reach question the planner asks is that no body covers a tile of a route's end cell (inbox #1950 in lilac-koala). Her line (inbox #1461 in silky-lemur) and a way across the street (inbox #2139 in curly-bison) are asked of every row a unit draws, a dawn phase offers or her walk sites, and of the park spoilers and the scars; never of a seal's site. `tests/test_seals.gd` says so itself: it asks a crossing only where a catalogue row reaches it, "a seal or a wall body is never asked at its own placement".

**What could go wrong for her route.** A seal at a side street's mouth beside a junction box a route crosses could cover the free ground of the box or the first columns of a walked sidewalk, so her line (the free ground from the box to where she leaves) breaks, or a line loses its only way across the street. Every row judged among that seal is then refused wherever it would close more, and where no free tile is left she pays at the box; the player would meet a junction where the wall itself, not an event, took the way.

**What was measured** (`docs/evidence/velvet-wombat-seal-site-2026-12-12/`, main, the commit its README names in full): over 1,960 city-days (the 560 of tawny-moose's evidence and 1,400 more), 126,506 pieces (a junction box a route crosses, or an end of the home street), a seal reaches 28,690 of them (22.7%), and her line and a way across survive among the seals alone, the wall's bodies alone, and both, at every one. **The defect is not reproduced.** It stays open as a question, with what was ruled out.

**Why it is parked, and what brings it back.** The record M129 (`tools/decisions.sh M129`) already decided that a region wall or a seal may cost a route where it stands at a junction, and offered and rejected stepping one back from a route junction (PLAYTEST-140 7); a build that moves a seal for the line questions would revisit it, so it goes back to the player as a question first. It is worth discussing again if the probe finds a piece a seal alone cuts (after a change to the seal pictures, their reach or where `SealPlanner` sites them), or if the player meets a junction a seal closed. This is not authority to build the item.

**Proposed, not asked for** (the filer's, open to the player's overturn): the band `parked`; the plainer alternative is `later`. Neither is a note from playing.

**The items.**
- `ask-the-seal-planner-the-line-questions.md`: what the build would be if the question is reopened.

**Order.** Nothing it waits on.
