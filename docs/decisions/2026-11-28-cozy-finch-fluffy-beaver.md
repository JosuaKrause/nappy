# cozy-finch — Each thought bubble shows the thing as the street draws it · 2026-11-29

**The words.** "the graphics don't look like the in-game counterparts so that's very confusing"
(speckled-elk #1811). The first record of this entry, `2026-11-28-cozy-finch`, took the arrows out and
set each hint's moment; this one finishes the entry: the pictures. Fable's design (`.claude/briefs/
designs/cozy-finch-woolly-owl.md`, local to the orchestrator's checkout) put the answer in its
section 4, built here as its 9.3.

**Built.** A bubble holds the picture the street holds, laid through the same `SceneryDrawer` and
scaled into the cloud's paper, never a drawing in its likeness: a picture drawn twice drifts, which is
how a green disc came to stand for the painted park tree. `HintPictures` is the one place that says
which picture each hint shows: the park tree (`TreePictures`), the street's own crosswalk tile laid
two by two, the closure's three barrier panels with its closed sign (`ClosureMarker`), the chalk
mark over an alley tile (`ContactPoint`), and, as the subject a watcher names, the silhouette the
screen-edge badge draws for the body she is pressed against, the thing under the amber caret or the
door in sight. `EventPictures.silhouette_of()` is that silhouette, body then wheels, and `DangerEdge`
draws from it too, so the badge and the bubble show one picture for one thing. A ground tile is not a
baked region in the release's bake (the region table holds the layers, not a crosswalk or an alley
tile), so `GroundTilePictures` answers it from the composed tile set the street's tile map draws
(`CityDressing.ground_pictures()`). A source under a caret answers its own silhouette
(`ExcitementSource.silhouette()`: an event's instance, a crowd body's look). A hint with no picture to
show (the street's set lacks the tile) is neither shown nor counted and leaves the bubble to the hint
below it. The six simple icons and their membership lines go: nothing draws them.

**The fit.** One scale for every layer of a picture, never above 1, aspect kept; a picture whose width
would take it under a scale of 0.4 is cut to its middle (the paper's width at 0.4, the drawer's source
rectangle), and a picture that is tall rather than wide is only made smaller. The first version cut
both axes and its suite caught it on the crosswalk, which the design's table has at 0.31 and the hut
at 0.36, uncut: the 0.4 floor is for width. The bubble is filtered linearly (the pages are baked at
their own scale and a picture shown small drops rows under the project's nearest filter).

**Picks, each open to the player's overturn.**
- **C3:** the frame keeps its size; the design's probe showed a frame half as large again reads every
  picture clearer and covers about 2.6 by 2.1 tiles of the street ahead of her instead of 1.75 by 1.4.
- **C5:** turning back shows the barrier she is against, whatever it is, at a closure the barrier with
  its sign; the alternative is one picture for every dead end.
- **C1 and C4**, from the first record: leaving the route shows the park tree; using the crosswalk and
  crossing the street share the crosswalk.
- A look is shown as its badge picture: a hut with its door to the front whichever way the hut in the
  street faces; a whole-street scene (the fallen tree, the crash, the burst main) as its horizontal
  picture whichever way its street runs, cut to its middle; a crowd body as its coat and trim (or
  paint, trim and wheels) with the coat or paint in the colour the street draws that body in
  (`AgentLook.silhouette_tints()`, carried by each layer of the `HintPicture` and laid by the bubble
  through the drawer's tint), never mirrored, since the layers are plain textures.

**The review's fixes.** The crosswalk's tile picture is clipped to its region (`filter_clip`, as every
baked region is), so the linearly filtered bubble shows no seam between the four tiles. A crowd body's
coat and paint are white in their art, so a bubble laid untinted showed a white ghost on the white
paper; each layer now carries its tint. Turn back's look-ahead (every day after day 1, while
`ON_EVERY_DAY` is false) names the body that closes its street, the test the press makes, never the
first body on the tile, and names none at a closure; a soft-sealed tile with no such body asks nothing,
instead of showing a barrier that is not there. This narrows the later-day look-ahead on days 2 to 14, open to the player's overturn (the record woolly-owl kept
those days as they were): a soft seal thinned to one body, whose far sidewalk is open, used to raise
the turn-back bubble there and now raises nothing, day 1's rule, leaving it to the cross-the-street
bubble. The Review-tab item sends the player to day 1 for the
timing (the bubble waits until she is against the barrier) and to day 2 for the picture only. The
walker and car silhouette tests compare the silhouette with the regions `draw_body()` asks its library
for in a draw pass. In the walk-wide capture the amber caret on screen is over a crowd car; the pigeons
were the amber source when the bubble went up (events are asked before the crowd, and a bubble stays
four seconds).

**The player's later note** on the crosswalk (it reads badly), the chalk mark (the street should not
be under it) and arrows where they give a real direction (turn back, cross the street) supersedes the
crosswalk and chalk-mark pictures built here, and is a later pull request, not this one.

**Left open.** Two looks read badly at bubble size: the pipe's steam (white on the bubble's paper) and
the loudspeaker's mast (a thin pole); neither is redrawn here. Cross the street still answers any
solid body on her sidewalk, a checkpoint hut among them, where the hut bubble's advice is the right
one; the design's fix (pass over a body that `inspects_her()`) is not built. No capture of a crowd body's bubble beside it in the street is kept: the windowed runs were
stopped by the freeze on main (the run log's `fraction_remaining` error) before one was reached, and a
walk-wide run puts the pigeons first on seed 4242's day 3 doorstep street. The suites hold the tint
(`test_thought_bubble`, `test_hint_pictures`, `test_hint_watchers`, `test_walker_views`,
`test_car_views`). The evidence is under
`docs/evidence/cozy-finch-game-pictures-2026-11-29/`.
