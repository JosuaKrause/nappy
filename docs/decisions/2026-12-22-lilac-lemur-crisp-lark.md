# lilac-lemur — The large fire truck's lamps fade until their next turn, one run beside two · 2026-12-23

The large truck is in no day yet, so this is clips, the script that makes and measures them, and what the install needs. It takes
the place of the short glow of the record lilac-lemur-bouncy-ibis; that record's lamps, their pictures and the player's order stand.

**The player's words**: "I can't find the police car lights anywhere -- did we settle that one? last question was to double it up and have a long
fade. we should do the same with the fire truck lights" (inbox #2752). Shortly after, of the police car's clip, in which one run (A) stands above two
runs (B): "I like A" (inbox #2752). Asked then of the clip "Fire truck's lights (clip, twice as large)", with four lamps on each side, A one run
above B two runs: "Fire truck's lights (clip, twice as large). Compare -- A" (inbox #2752).

**Built.** Two ways, A above B in every clip. In both, a lamp is at full for its turn and then fades evenly, in steps of 0.05 seconds, until it is
dark for the last step before it comes on again; a lamp of the row is on for 0.1 seconds, in the player's order 5, 7, 4, 2, 6, 8, 3, 1, numbered from
left to right as one looks at the truck's front; the three pairs (the middle two, the two over the headlights, and at the back the red and the blue of
both sides) go by turns, 0.3 seconds each, and fade over the other's turn.

- **A, one run.** A lamp of the row fades over the seven other turns and comes on 1.25 times a second.
- **B, two runs half a round apart.** A lamp fades over three turns and comes on 2.5 times a second. The row has eight lamps, so half a round is four
  whole turns: the two runs light two neighbors on one side at the same moment (5 and 6, then 7 and 8, then 3 and 4, then 1 and 2), and the order
  the player gave cannot be read from it.

A pair's lamp comes on 1.67 times a second. No lamp comes on more than three times a second, which the guidance on seizures from flashing light
(WCAG 2.3.1) holds safe, and all the truck's lamps together cover at most 0.32% of the screen at the play zoom, under its bound of 2.8% for a flash
too small to count. Evidence: `docs/evidence/lilac-lemur-the-larger-trucks-lamps-2026-12-23/`, `runs.py` and the clips it makes.

**The answer.** A, one run, is the player's: "Fire truck's lights (clip, twice as large). Compare -- A" (inbox #2752). B stood beside it in the clips
because a row of eight takes longer in one run than the police car's five.

**What the install needs** (golden-pelican's step J, the event vehicles that drive; the item is brisk-toad's "the vehicles of the events"). For A,
`VehicleLamps` needs rows for this truck and no new code: the row as `Row.new(turns, 0.1, _fading(14), 2)` with `turns` the eight names in the
player's order, and each pair as `Row.new(pair, 0.3, _fading(6), 6)`. That class's own `Row`, run headless on these rows, lights the same lamps as
the clips at every step, brightness within 0.01. The truck's lamps are seen in every way, but for the two over the headlights, which are seen heading
east, south-east, south, south-west and west. Up to 14 lamp pictures lie on the truck at once, and a truck on a call asks for a new drawing 20 times a
second, where the small drawn truck asks 8 times.

**Rejected.**
- B, two runs half a round apart: the player chose A. In B two neighbors on one side always come on together, so the player's order cannot be seen.
- The short glow over two turns: the player asked for the fade.
- A quarter of a second for a pair: 0.3 is three turns of the row, so the whole truck comes round in 2.4 seconds.

**Set aside.** A second run that starts other than half a round after the first, so that the two do not light together in B: nobody asked for it, and
the player chose one run.

**Picks, open to the player's overturn.** The speeds; the pairs' fade over the other's turn; the fade's steps of 0.05 seconds; both sides of
the pairs at the back in step. Four lamps on each side or two is still the review item lilac-lemur-speckled-lark; with two on a side, two runs would
bring a lamp on five times a second, so B holds only for four.
