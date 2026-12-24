# cozy-raven — The halo goes round every child of the schoolchildren · 2026-12-23

The player asked of the pack on the page of pictures, the first child alone outlined: "why is there
only one kid with halo btw?" (inbox #2737). The record cozy-raven-frosty-badger had the halo trace
the leader alone, its builder's pick, since the pack's field stands there.

## What was built

`FigureLook._draw_schoolchildren()` draws the same five children on the rim's canvas as on the
event's: each in its own picture, at its own place, mirrored as there. The branch that stood the
leader alone on the rim's canvas is gone, and nothing else was needed: the shadows are already
refused on a canvas the event does not stand on. The rim lies behind the event, so where two
children overlap the inner lines are covered by the children and the pack has one outline there. The
field, its one source and the rim's strength and color are unchanged. The bounds the look and the
row already hold (the 56px of trail and the halo's margin) hold every child's rim, which
`tests/test_event_views.gd` checks on all eight headings.

*Read as, the assistant's pick, open to the player's overturn:* the halo goes round every child,
since the pack is one thing to her. The alternative is the leader alone, where the field stands.

## Other things drawn as several, and what their halo goes round

No other look branches on the rim's canvas to draw a part, but the two below. Each is traced whole
where every figure is part of what costs her:

- the dog walker (walker, lead and dog), a cafe's tables and sitters, a protest's ranks, a
  firefight's two gunmen, the pigeons and the squirrels, a checkpoint hut and its guard, a man and
  the passer-by he holds, and every spread across a street: all of them;
- **the street chase: the robber alone.** The policeman behind him costs her nothing;
- **a roadblock**: the barrier and both guards while nobody has set off; the guard who set off
  alone once he has, since the field goes with him and what he left costs nothing; the barrier's own
  rim once he walks away.

The last two stay as they are: what is left out there costs her nothing, where each child of the
pack is the thing that costs her.

## Measured

`tests/probes/cozy_raven_pack_halo.gd` stands one real pack, lights its rim as a pass does and
times the rim's `_draw()`, in a 1280x720 window on a loaded desktop, three runs each way:

| | leader alone | all five |
|---|---|---|
| recording the rim, median per frame | 466 to 498 µs | 835 to 848 µs |
| render CPU time, rim shown less rim hidden | 0.09 ms | 0.08 to 0.11 ms |
| draw calls, rim shown (hidden) | 4 (3) | 4 (3) |

So a lit pack's rim costs about 0.36ms a frame more than a lit leader's, in the script that records
it, and nothing that shows in the render time or the draw calls. A pack is on screen for about 2.4s
and there is never more than one. The GPU time was not reported by the driver, and a browser was not
measured. The picture, the leader alone beside all five, is
`docs/evidence/cozy-raven-pack-halo-2026-12-23/`.
