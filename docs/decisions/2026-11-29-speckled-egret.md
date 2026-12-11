# speckled-egret — A sign beside each thought bubble's picture: the wider frame, the question mark, the sound lines · 2026-11-29

**The words.** "different bubbles serve different purposes so it's important to distinguish them"
and the chalk mark with a "?" "could encourage to check it out" (inbox #1830 in jolly-llama), with the
street under the chalk mark to go. Fable's design (`cozy-finch-bubbles-two`,
local to the orchestrator's checkout and never committed) split the answer in three pull requests; this is the first,
`a-sign-for-each-purpose` of the entry.

**Built.** A bubble is the cloud, the picture of the thing and at most one sign, and the sign is the
verb: the picture says what, the sign says what about it. The frame (`art/ui/thought_bubble.svg`) is
66x46 with its foot at the middle and a paper of 44x20; a picture alone is fitted in 34x20 as before, a
picture with a sign beside it in 28x20, the sign at its own size in a seat 14 wide two pixels from the
picture, the pair centred (`ThoughtBubble`). `HintSigns` is the one place that says which hint
carries which sign (`HintSign`, a region of the `ui` page): a "?" in the outline's near-black beside
the chalk mark, three amber sound lines (the loudspeaker's sound pulse, drawn for a small seat)
beside the thing under the amber caret in the walk-wide bubble; every other hint is a picture alone.
The chalk mark is its own picture, with no alley tile under it, laid twice in the outline's near-black
through the layer tint and fitted by its drawing and a pixel of margin (26x26 of its 32x32 region).
The cues skill says what a bubble never holds (no "!", no caret, no ring, no frame or tint per
purpose) and that the signs are the bubble's own row of the vocabulary: **a skill change, flagged to
the player.** `docs/EVENTS.md` (the bubble's row and the sound-lines row), `docs/GRAPHICS.md` and
`docs/ARCHITECTURE.md` say the same. The look sheet came first
(`docs/evidence/speckled-egret-signs-2026-11-29/probe/`): it moved two numbers, the sound lines' spacing
(the first drawing ran its three arcs together at 12x20) and the chalk mark's fit (one faint pass
became two, fitted by the drawing and not its empty border).

**Picks, each open to the player's overturn** (the build-first rule, inbox #1831 in dotted-raven):
- **P1:** one cloud for every bubble, the purpose a sign beside the picture; the alternatives are a
  frame or a tint per purpose, which borrow the meaning of the danger cues.
- **P2:** no "!" and no caret inside a bubble.
- **P3:** the "?" in the outline's ink, the sound lines in the caret's amber.
- **P4:** the frame ten pixels wider (a skip beside a sign is drawn at 0.64, not 0.41).
- **P12:** the chalk mark in ink; the alternative is chalk white with an ink edge. The mark is dark in
  the bubble and pale on the ground: the shape matches, the colour does not.
- **P11, P13:** walk wide and the hut: the sound lines for the first, nothing beside the picture for
  the second.

**Not built, by a later design.** The way-to-park bubble's arrows (P7 of the bubbles design) are not
built here or in the next pull request: the design `tutorial-first-city` (local to the orchestrator's checkout and never committed; inbox #1841)
has day 1 teach finding a park with what exists every day, so the park tree stays with no arrow.

**Left open.** The captures cover every bubble in play (the evidence README), but not the walk-wide
bubble over a crowd body: seed 4242's day 3 puts the pigeons first, and a walk-wide bubble is rare
otherwise (a search of seeds 6 to 18 on day 4, west along the doorstep street, and of a few other
days and seeds found none). The suites hold the bubble's tint for a crowd body's layers. The turn-back
capture stands against a road closure's barrier on day 1 (the barrier and its closed sign), not the
scaffolding of the first captures: the day-1 city moved, and the walk of the first captures no longer
ends against a seal.
