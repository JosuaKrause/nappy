# plaid-chipmunk — Shadows are drawn from one baked disc on their own atlas page and layer (her, the pram, the crowd) · 2026-11-30

*(velvet-marten #700: shadows are to be pictures on an atlas page of their own, baked at build time;
tiny-lark #931: the frame record is enough, the phone profiling is dropped.)* One branch,
`feature-plaid-chipmunk-shadow-page`. It was drafted on 2026-11-07, paused while the minty-quail refactor ran,
and rebuilt on today's main, which had since changed what a vehicle's shadow is (silver-egret, one
level oval per wheel pair) and made every object's fields private behind methods.

**What is built.** Every shadow the crowd, she and the pram cast is a level oval: a walker's, hers
and the pram's one squashed ellipse, a car's two ovals, one per wheel pair. An ellipse of any width
and depth is a circle drawn into its rectangle, so the shadow page (`shadows`, a group
`assets/atlases/membership.json` marks `"drawn": "shadow_oval"`) holds one picture, a white disc of
48px radius that `tools/bake_atlases.gd` draws from `GroundShape.shadow_oval_image()` (the shape
class is a hashed input, so changing how it draws rebakes the page). `GroundShape` stays the source:
`shadow_ovals()` and `paired_shadow_ovals()` give the ovals as rectangles, and `shadow_outline()`
and `paired_shadow_outlines()` give their polygons from the same rectangles, so the debug view
traces what is drawn and the objects that still fill a polygon are unchanged. Each object draws its
own shadow through a child, `GroundShadow` (`src/world/ground_shadow.gd`): culled with its own
small rectangle, hidden with its object, holding the page while in the tree, redrawing only when its
ovals change. The child is on a new draw layer, `DrawLayer.Layer.SHADOWS`, between the halo and the
entities: a picture alone saves no draw call, since a shadow drawn between its own body and the next
body is still a texture switch, and on the layer all shadows are drawn one after another from one
texture. A crowd car's ovals are cast from its look (`AgentLook.shadow_ovals()`, `CarLook`'s
override) in the car's own frame, which the bob's lift never reaches, so the shadow stays on the
ground as before; `CrowdAgent.draw_shadow()` and the halo skip are gone, because the halo traces
`draw_body()`, which no longer draws a shadow.

**Measured** (`docs/evidence/plaid-chipmunk-shadow-page-2026-11-30/`, desktop native, one seed and
walk, before and after alternated, a busy machine): draw calls in a street scene fall from 453 to
396 at the median over the same stretch of street (57, 12.6 percent), primitives from about 4930 to
4030, render and whole-frame times equal within noise. The stills of one scene read 311 draws before
and 247 after, shadows the same by eye (crops in the folder). The phone was not measured: its frame
record on `/rc/` with and without `--polygon-shadows` waits as a review item, since only the USB
browser trace was dropped (tiny-lark #931).

**The switch for that reading** (the reviewer's request, a controlled comparison on one build): the dev
flag `--polygon-shadows`, on the page `?debug=1&polygonshadows=1` in the open bundle, draws her shadow,
the pram's and the crowd's the old way, as the polygons `GroundShape.draw_shadow()` fills inside each
one's own drawing (`CrowdAgent` and `Stroller` then build no `GroundShadow`); every other object draws
that way always. The root site cannot stand in for it, being 819 commits older than `main`.

**Rejected.** The draft's design, one point picture plus a capsule picture per listed segment, was
built for the old capsule shadow of the crowd car and went when vehicles took paired ovals, which
need no capsule. M139's shadow pass (one canvas item spanning the field) stays rejected: it lost the
per-agent culling. Keeping the polygons was the status quo and costs a draw call each.

**Picks, open to the player's overturn.** (1) A 48px disc under the project's nearest-pixel filter,
drawn smaller than the picture so the hard edge the polygon had is kept; the alternative is a
smoother edge. (2) `SHADOWS` sits above the halo and the ground marks and under every standing
figure, so a shadow no longer covers the feet of someone standing just north of it (a walker's
shadow reaches about 3px north of its feet); the alternative is leaving shadows in the y-sorted
entities and keeping the draw calls. (3) A shadow narrower than a pixel casts nothing, as before.

**Still drawn as polygons**, filed as a fresh entry (gray-badger, the remaining shadows are drawn
from the shadow page): props (`src/city/prop.gd`), the traffic light, the closure marker, the cordon
officer and every event look, whose capsule and rectangle shapes need a picture of their own on the
page.
