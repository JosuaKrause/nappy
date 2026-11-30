priority: now

# gray-badger — The remaining shadows are drawn from the shadow page · filed 2026-11-30

Filed from plaid-chipmunk, shadows are drawn from pictures on their own atlas page (closed;
`tools/decisions.sh plaid-chipmunk`), whose ask was [velvet-marten](../../playtests/2026-10-11-velvet-marten.md),
#700: "We should draw shadows in pictures (move it into it's own atlas at build time). We will want better
shadows anyway soon. The ellipse ones don't work well." and [tiny-lark](../../playtests/2026-11-01-tiny-lark.md),
#931: "the frame record is enough".

**Context.** Her, the pram and the crowd draw their shadows from one baked disc on the shadow page, on
the shadow draw layer (`GroundShadow`, `DrawLayer.Layer.SHADOWS`), which cut about fifty-seven draw calls
from a street scene. These still fill a polygon inside their own drawing (`GroundShape.draw_shadow()`,
`Sprites.draw_shadow()`), each a draw call between the sprites around it: the props
(`src/city/prop.gd`: park trees, the playground swing frame's two A-frame ovals, a bollard, garbage
sacks), the traffic light (`src/city/traffic_light_drawer.gd`), the closure marker
(`src/routes/closure_marker.gd`), the cordon officer (`src/resistance/cordon_officer.gd`) and every
event under `src/events/simulation/views/` (`EventLook._draw_body_shadow` and `_draw_shadow`, the vehicles'
wheel-pair ovals, the birds' shrinking shadows, and the shapes that are capsules or rectangles).
**Read as:** the same player's ask applied to the rest of the game's shadows. **The band `now` is the filer's proposal, not asked for:** it is the closed entry's own band, and the player named none for the leftovers.

**Proposed, not asked for:** that each converts as the crowd did (an oval is the baked disc drawn into
its rectangle; a capsule or rectangle shadow that is not an oval gets its own listed picture on the
page or stays a polygon), and that a prop, which is many canvas items, is measured before it gets a
child node each: a picture alone saves no draw call, and a node per tree can cost more than it saves.
The plainer alternative is leaving the shadows of things that are few on screen as polygons.

Evidence: the frame record's draw calls before and after as in the closed entry's evidence folder
(`docs/evidence/plaid-chipmunk-shadow-page-2026-11-30/README.md`), and a still of a stretch of street
with trees, a traffic light and an event before and after. When the last of these has moved,
`GroundShape.draw_shadow()` and `Sprites.draw_shadow()` can be deleted.
