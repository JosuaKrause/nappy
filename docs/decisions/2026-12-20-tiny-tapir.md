# tiny-tapir — A walker leaves a precinct by a sidewalk · 2026-12-21

The first item of tiny-tapir. Somebody who came out of a street paved for people walked on in the middle of the road among the cars, for blocks. Nobody asked for this: the fix of curly-marmot's step W2 (pull request #2478) found it. The entry's other item, a car over a precinct's paving, stays in the queue.

**The cause.** In a precinct a walker may go down any tile across the street, and the middle ones are the road's past its end. His lane was drawn once and nothing asked for it again where the precinct stops. Only a walker with a body close ahead was measured against the sidewalk, and he went back to his old lane once past it. A second way in: a walker brought back into the crowd draws his lane before his place, and one with a middle lane could be put down on a crosswalk outside the precinct, or on the precinct's last rows on his way out, with no room left to step over.

**Built** (`WalkerStrategy`):
- Four tiles before the paving ends, the distance at which he goes round a body, he steps over to the nearest sidewalk lane and keeps to it. One already on a sidewalk's lane shifts 8 px onto the line that lane has on every other street.
- A lane with a body close ahead is passed over for the next nearest. Somebody whose way round a body has taken him across the street stays on that side.
- A step aside for her near the end stops at the curb, as on any sidewalk.
- A walker is put down only on a lane he can go on down: one the street has there, and on his way out of a precinct none of its middle ones in the last four tiles.

**Measured**, six crowds of a minute for each width and direction, `docs/evidence/tiny-tapir-walkers-past-a-precinct-2026-12-21/`:

| | today's 64 px roads | the player's |
|---|---|---|
| walker-frames on a road tile, before | 14,176 | 19,804 |
| after | 0 | 0 |
| walkers on the five tiles past the junction and on the next five, after | 2.05 and 1.90, 3.33 and 3.10 | 3.97 and 3.95, 4.19 and 4.19 |
| the same, before | 2.00 and 1.85, 3.21 and 2.99 | 3.76 and 3.77, 4.05 and 4.06 |

- Nobody goes sideways faster than a walker steers, and nobody stands still.
- Walkers closer than a contact, per walker: 0.060 to 0.088 past the junction, 0.056 to 0.083 before.
- With a body one to five tiles wide at every place in a precinct's last seven rows (2,065 walks of a throwaway sweep), nobody is on the road, where 40,929 walker-frames were.
- In two cities on three days, with no precinct in the walk, every agent is where it was to the bit, and the crowd's tick takes no longer (1.2% less, within the noise).

**Tried and not kept.**
- **Either lane of the sidewalk, drawn at random**, so that the middle's walkers would not all come out along the curb. The share on the curb lanes was 0.38 against 0.40, so it bought nothing.
- **Only the sidewalk's own two lanes as the way round a body near the end.** A body over both would have stopped people there for good, with the middle of the paving open beside it.

- **Counting the road as the end of a lane when he looks for a way round a body.** It did nothing beside the rule that a lane with a body on it is passed over: with a body one to seven lanes wide and one or two rows deep at every place in the last nine rows (9,758 walks), nobody was on the road and nobody stood still without it. The other way about, the road counted and the body's lane not passed over, two walkers stood for good; with neither, walkers were on the road.

**The picks are open to the player's overturn:** the four tiles, the nearest lane, and that he steps over rather than being made to turn the corner.

**Seen and left.**
- A walker who meets a body four or five tiles wide with three rows to get round it can stand at its corner for good (8 of the 2,065 walks, before and after alike): the check that keeps him out of a body refuses both halves of his step.
- The morning puts nobody on a precinct's middle lanes, since the lane is drawn before the place. They fill as walkers come back into the crowd.
