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
  picture whichever way its street runs, cut to its middle; a crowd body as its untinted coat and trim
  (or paint, trim and wheels), never mirrored, since the layers are plain textures.

**Left open.** Two looks read badly at bubble size: the pipe's steam (white on the bubble's paper) and
the loudspeaker's mast (a thin pole); neither is redrawn here. Cross the street still answers any
solid body on her sidewalk, a checkpoint hut among them, where the hut bubble's advice is the right
one; the design's fix (pass over a body that `inspects_her()`) is not built. The evidence is under
`docs/evidence/cozy-finch-game-pictures-2026-11-29/`.
