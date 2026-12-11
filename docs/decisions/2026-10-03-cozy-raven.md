# cozy-raven — Squirrels in the park: a group on the lawn of each park she has not used, gone as she comes · 2026-12-02

The first of cozy-raven's six events, the player's "squirrels in the park (that run away when
arriving)" (minty-hedgehog #450), built as the design for it said (the design brief for cozy-raven,
section 1, written by Fable and built by Opus). The other five stay in the entry.

## What was built

**A row, `squirrels`, AMBIENT, days 1 to 11, free.** It is placed by no bag: `DawnAmbient`, the
dawn phase that stands each ambient row where its source says, gains a second source,
`EventDef.AmbientSource.PARK_LAWN`, which stands one group of three in each calm area with park
grass that `CalmAreas.used()` does not hold (the parks she has settled in this act). The group's
tile is drawn on the phase's own stream (salt 9; 1, 3, 5 and 7 were taken) from the park's open
grass at least `SQUIRRELS_INSET_TILES` (3) inside every edge of its calm ground, and a park with no
such tile has none. The phase holds no location for a part that takes no ground
(`EventDef.takes_its_ground()`: a body, a peak or a core rate), decided by the row's data and not
its id.

**A flock kept to the ground** (`FlockSpec.on_the_ground()`, read by `EventFlock`): no animal ever
lifts; they shuffle inside the 36px spread while the group waits and is alert, stand through the
0.2s beat, and while the group leaves each falls into a loose file behind its moving middle (a slot
`10 + 14 * index` px back along the heading, a few px to alternate sides), clamped to the spread, so
none is drawn in a wall the middle walks beside. The middle is carried off by the ordinary departure
(`EventDeparture`), away from her at 170px/s. `FlockLook` draws each animal in its own held view,
sitting while the group waits or is alert and running while it leaves, the two running frames
alternated by distance covered, every other animal on the other foot, each with a 3px shadow.
Fifteen pictures under `art/events/squirrel_*.svg`, drawn in the cat's convention.

**The seam the brief named as least certain holds**: an ambient row had never ended. A group run to
its end through the event manager is spent by `EventStreaming.retire_finished()`, which asks
nothing of a row's kind, and streamed out and back in it does not come again
(`tests/test_event_manager.gd`). Day 12's park cordon passes over ambient rows
(`take_away_the_unseen_within()`), which never meets the squirrels, whose last day is 11.

## Measured

Walked straight at from 300px at her walk (92px/s), on a bare instance: the group waits until she is
119px away, is alert until 76px, stands, and bolts at 58px, before she is among them (its 36px spread
and her 14px body, 50px); it is gone 4.65s later, 420px clear of her. `contribution_at()` is 0 at
every tick. At her run (168px/s, from day 3) the same 0.65s of alert and beat carries her about
109px of the 120 from where they notice her to their middle, so she is among them while they still
sit; the review item asks whether that is fine.

Groups a day (`tests/probes/cozy_raven_squirrel_groups.gd`, eight seeds, no park used): **17
groups in 21 parks.** Every park left without one is a one-block park whose two-by-two lawn three
tiles in is all playground (the swing frame). On the probes' real days the counts run one to three a
city (`unit_draw_fingerprint`), and `placement_rows` sums 39 a day over its 18 seeds on days 1 to 7
and 36, 34, 30 and 30 on days 8 to 11.

Fingerprints, base `origin/main` against the branch, each with `tools/machine-quiet.py` recorded
beside it (the machine was busy throughout, two probe runs side by side; nothing compared is a time):

- `row_fingerprint`: every catalogue row's lines equal but for 13 added on each (the flock's new
  setting and its question, `takes_its_ground()`), so every `RFV` digest moves with a line count
  13 higher, and every `RFP` line keeps its seed, day and row while its hash moves; plus the
  squirrels' own lines. `takes_its_ground()` answers false for three rows besides the squirrels
  (`neighbor`, `playground`, `burning_building`); only the playground is ambient, and it held
  nothing before (its ground is in no location), so nothing it does moves.
- `look_fingerprint`: equal but for the squirrels' lines and the totals (pictures seen 129 to 136).
- `unit_draw_fingerprint`: equal but for 130 added squirrels lines on each of `UF` and `UW`; the
  steps and the draws worked out at their turn are the same.
- `placement_fingerprint`: equal but for 12 added squirrels lines.
- `director_placement_fingerprint`: equal.
- `excitement_fingerprint`: her place and every excitement line equal on every walk; 12 lines
  count one more live event near her, and no line shows a squirrel charging anything. No walk's line
  changed, so there is no list of changed targets to give.
- `placement_rows`: equal but for the daily placed totals, by the groups.
- `placement_cells`: equal.
- `olive_badger_route_mix`: equal.

## Picks, each open to the player's overturn (inbox #1831 in dotted-raven)

The design's, read from "squirrels in the park (that run away when arriving)" (minty-hedgehog #450),
which says where and what they do and nothing else:

1. **Free.** The alternative is a small startle like the alley mouse's, which would make the row a
   park spoiler and the calm rule would then keep it out of every park she has not used.
2. **Only in parks she has not used this act**, which makes them a tell that a park is still clean.
   The alternative is every park.
3. **Days 1 to 11.** The alternative is the whole run.
4. **They run off across the ground**, as the cat does. The alternative, up the nearest tree, needs
   the park's trees as map data, which today are planted while the scene is dressed.
5. **One group of three a park.**

The builder's, where the design was silent:

- **One draw per calm area, in the areas' order, used or not**, so where a park's group stands
  depends on the day and the park alone, never on which other parks she has settled in.
- **What "takes no ground" means**: no body, no peak and no core rate. The design said "no body
  that closes ground and no field".
- **The file's sideways step** (half to one of 6px, alternating sides) and **how fast an animal
  closes on its slot** (90px/s relative to the middle).
- **The drawing**: a red squirrel in the dogs' idiom, the canvases (sitting 18 by 18, front and
  back 16 by 18; running 27 by 14 side, 16 by 16 front and back, 22 by 18 and 22 by 16 on the
  diagonals), the two running frames a stretched and a gathered bound, and each animal on the other
  foot from its neighbour.
- **Where the "stays spent" test lives**: in the event manager's suite, which streams, rather than
  the scenery suite, which steps bare instances.

## Left open

**A one-block park never gets squirrels.** The design wrote both "Where no tile passes, that park has
none" and that groups a day "should be the count of unused parks"; the measurement shows they part
in every one-block park, whose inset lawn is its swing frame. Built as written. The alternative is
an inset of two tiles in a one-block park: its group would stand 80px from the edge of the calm
ground rather than 112px, which still keeps the 64px spacing disc inside it for a candidate that
is a point, but leaves less room for one whose body reaches toward the group, since the spacing is
measured from a candidate's shape (`EventPlan.gap_to()`); it is the player's to take.

## Rejected

- Holding the group's location (`DawnContext.hold_fixed_part()`) as every ambient row's was held:
  it would take a park lawn out of the draw and move every placement round it for a row that
  closes nothing.
