# cozy-raven — Schoolchildren run down her sidewalk at her, a pack of five, days 2 to 7 · 2026-12-02

The player listed a "group of school children running on the street" among the events they wanted
(minty-hedgehog #450). The design for the entry's six (its section 2, written by Fable) made it the
loose dog's question with a wide body: a pack coming at her down her own sidewalk that she cannot
out-walk, answered by a route. That is what is built here, by Opus. Three of the entry's events
remain: the robber chased by the police, the food cart and the repair van.

## What was built

**A row, `schoolchildren`, RECURRING, days 2 to 7**, sited by the director down her line
(`TOWARD_PLAYER`) on the sidewalk and squares. It has no solid body, being a mover: a footprint of
a point, 8px, walked through and going on. Field: intensity 24, inner radius 34, outer 120. It
runs at 120px/s, faster than her walk (92) and slower than her run (168) and the loose dog (132).
Its warning is `Tuning.WARNING_ALONE_MAX`, unannounced: spent before it is met, as the dog's is,
deciding only where its run starts. Weight 1.5 in her route's bag, half the loose dog's, cap 6. It
does not telegraph its coming (`docs/EVENTS.md`, "What telegraphs"): fast and toward her, but a
pass is under the heavy-hit line, a quarter of the meter.

**One instance drawn as five children** (`FigureLook._draw_schoolchildren()`): one field and
one source to the baby, so `docs/COSTS.md` prices it like any mover. It is not a `FlockSpec` flock,
whose animals each emit. The children stand at five slots behind the leader (`PACK_SLOTS`, up to
40px back and 12px across), each where the leader stood that much ground ago (`EventTrail`, below).
The two kinds alternate down the slots. The leader is drawn in the view of its heading and each child
in the view of the way it is running where it stands. The four behind the leader weave up to 3px
across, once every 40px of ground. Each child is on its own running frame, the stride and its
opposite every 16px, offset from the next child. Each puts down its own 4px shadow, since the row
casts none. They are painted back to front. Everything is a function of the ground covered, so a
stopped pack is still and the same ground draws the same pictures. The pack redraws every frame
while it moves (`_picture_never_settles()`), since a gate that waits for a change of key would
freeze the strides. The halo traces the leader alone, where the field stands.

**The pack runs round a corner the way its leader ran it.** The review of the first head found the
children laid in the frame of the leader's current heading, so a turn swung the whole pack round the
leader in one frame. On a quarter turn the last child jumped about 73px; on a half turn they crossed
to the far side; and on the way round they were drawn over the building inside the corner. A pack
turns in her view where the director cuts its route short at a stall, a skip or scaffolding on her
sidewalk, and leaves by a turning from there. That broke the player's rule that nothing pops in her
view (olive-hedgehog #598).
- **`EventTrail`, a behaviour**, keeps the places the leader stood, back twice what the row trails.
  It is composed for a row whose look trails along its heading, and it ticks last of its event's
  behaviours, so it keeps the place each tick ends at, whether its route or its departure moved it.
  It saves with its plan, so a pack streamed back in comes back strung out along the ground it ran.
  A move further than the ground it keeps starts it again, straight back behind the heading.
- **`FigureLook` is handed the trail**, as the roadblock's look is handed its barrier post. Each child
  stands at its distance back along the trail. Its place across is laid on the chord of the trail
  `PACK_BEND` (24px) either side of it, scaled by the chord's length over the ground it spans, so on
  a straight run it stands square to the heading and round a bend it turns, and closes in, with the
  ground covered. On a half turn the chord shortens to nothing at the fold, so the child closes onto
  the line and opens out on the far side rather than jumping across.
- **The strides and the weave run on the trail's own ground covered**, which no new route starts again.
  The distance along the route does start again when a departure hands the event a new way.
- **The last child is 40px back, not 50.** Along a bent trail a child can stand as far from the
  leader as its distance back and across together. At 50px that is 65px, past the 56px the row
  trails, which the footprint, the drawn rectangle and the out-of-sight distance read; at 40px it is
  55px.

Measured: a real pack is walked down a route that turns a quarter and one that turns back on itself,
drawn on every tick through a recording drawer. No child moves more than 2.9px between two ticks round
the quarter turn and 2.8px round the half turn, where a frame's run is 2px. Laid in the frame of the
heading, with the same slots, they move 42.7px and 44.3px. `tests/test_event_views.gd` walks a third
pack that ends its route and leaves by a turning, and holds all three to a bound of three frames' run,
6px, and to the row's trail; the leaving case is what fails if the trail is not kept while the pack
leaves, with a child 176.8px from its leader. The bound of three frames' run is a child's own run,
what its weave carries it across and what the bend turns its place across, each under a frame's run. The parked probe `tests/probes/cozy_raven_pack_turn_tracks.gd`
prints every child's drawn place on every tick, and `pack-turn-tracks.png` in the evidence folder
plots both layouts. No windowed burst shows a pack turning in her view: a scene recipe cannot take a
burst, and six forced runs of seed 4242's day 3, stood beside a skip and a market stall, gave packs
that ran straight on.

**What it trails is one number** (`LookSpec.trailing(reach)` and `trails_behind()`, replacing
`trailing_a_lead()` and `drags_a_lead()`). The look, the footprint, the drawn rectangle and the
distance at which the row is out of her sight all read it:
- the loose dog trails `EventCatalogue.LOOSE_LEAD_REACH` (26px, moved from `EventFootprints`, since
  the data layer may not name a simulation class);
- the pack trails `EventCatalogue.SCHOOLCHILDREN_TRAIL` (56px).

A lead lies east or west of the dog, while the pack strings out behind its heading, which may be
any of eight. So the footprint and `drawn_rect_now()` keep the dog's strip and grow the pack's box
by its trail on every side, told apart by a fact of the picture tables
(`EventPictures.trails_along_its_heading()`).

**Out of sight is one question** (`EventDef.out_of_sight_beyond()`: `Tuning.OUT_OF_SIGHT` and
what the row trails). Three behaviours ask it:
- the departure (`EventDeparture.leave()`), which is gone only past it;
- the streaming, which keeps an instance she could be watching (`EventStreaming._could_be_watched()`);
- the retirement of a row sent down her line that she turned away from (`EventUnreachable`, now
  handed the distance when it is composed).

So a pack leaving away from her is not deleted while its last child could be in her view.
`tests/test_loose_dog_arrives.gd` checks a retired dog against that rule (446px), though its far dog,
outrun by her, is past both distances by the time it gives up, so the check cannot tell 446 from 420. **Two
answers move with it, for the loose dog**: its departure and its retirement each end 26px further
out than before. While it is in her view, nothing it draws or does changes.

**Twenty drawings**, `art/events/schoolchild_{a,b}{,_front,_back,_front_diagonal,_back_diagonal}{,_b}.svg`.
They are on a 14×30 canvas (a walker's is 18×42), grounded at (7,30), in the walkers' idiom with the
shared outline:
- child A: dark hair, a navy coat, a yellow satchel;
- child B: ginger hair in a ponytail, a green coat, grey shorts, a red satchel.

Each is mid-run, arms and legs swung and mouth open. Each frame b swaps the legs and arms and lifts
the satchel. `icon_for()`'s silhouette is `schoolchild_a.svg`.

## Measured

**The pass**, `docs/COSTS.md` regenerated with `tools/cost-table.sh`:
- awake, 14.0 points at 0px, 13.4 at 8, 12.1 at 16, 5.0 at 32 and 0 at 64;
- asleep, 4.6 at 0px.

That is inside the 12 to 16 the design asked for, at the design's starting peak of 24, so the
peak did not move. The loose dog's pass is 24.3 awake.

**The caret.** A pack coming down her line at her standing, from where a row sent down her line is
created (180px, `SpawnSiting.least_distance()`), projects 38.8 points over the caret's horizon.
That is under the 40 that earns the amber caret (`Tuning.EXPECTED_IMPACT_POINTS`), so it is
unmarked. On the far sidewalk's nearer lane, 96px across, it projects 11.5; past its outer radius,
0. A peak a point or two higher would mark it on her line; the review item asks.

**The four density measurements** come from the probe `tests/probes/cozy_raven_schoolchildren_density.gd`.
Over 8 cities and whole days of walking, it counts what the director hands out and stands each
pack as a real instance on the day's map:
- **placed per day**: 7 to 9 packs over the 8 cities on each of days 2 to 7, about one a day;
- **met on a route**: every one handed out, the leader coming within its outer radius of her;
- **live inside the stream radius** and **on screen at once**: never more than one;
- **time on screen**: about 2.4s for each pack;
- days 1 and 8 hand out none.

**Fingerprints**, base `826696fd1` against the branch, one Godot at a time. The comparison is in the
evidence folder's `fingerprints.txt`.
- `row_fingerprint`: every row's look answers `trails_behind()` where it answered `drags_a_lead()`,
  and every row answers `out_of_sight_beyond()`: 420, and 446 for the loose dog. So every `RFV`
  digest moves with exactly one line more, and every `RFP` line keeps its key while its hash moves.
  The schoolchildren add their own lines.
- `look_fingerprint`: equal but for the schoolchildren and the loose dog's departure. The dog's
  lines are equal up to the last frame main draws it. Main deletes it 420px from her; the branch
  draws it on, outside her view, to 446px.
- `unit_draw_fingerprint` and `placement_fingerprint`: every placed row equal on every day. What
  moves is which row some of the day's owed moments are. These are director rows with no tile and
  no place, on days 2 to 7: over the probe's 6 cities, 88 of 1084 moments are now the
  schoolchildren, about 8%. Net, the dog walker gave up 36, the cat 18, the patrol 15, the loose
  dog 10 and the cyclist 9.
  **The design expected both probes equal on every day**: it read "no unit draws it" as enough.
  The dawn names each owed moment by weight among the rows the director sites that day, which now
  include this one.
- `director_placement_fingerprint`: equal. It places fixed rows (the cyclist and the loose dog down
  her line) and draws no marble, so a new marble in her bag cannot move it. The design expected it
  to move.
- `excitement_fingerprint`, `placement_rows`, `placement_cells`: equal.
- The run log `tests/test_observers.gd` pins (`tests/fixtures/observed_run_log.txt`) moves the same
  way, on one line: day 2's plan now holds four packs, and the cat, the cyclist and the loose dog
  give up one, one and two. The line is re-recorded; every other line is equal.
- `olive_badger_route_mix`: days 1, 8 and later and the return patrols are equal. Over 12 seeds of
  its days, she meets the schoolchildren 54 times against 50.3 intended, and met a day is 9.8 on
  main and 9.7 on the branch. Met on main and on the branch:
  - the cat, 205 and 177;
  - the dog walker, 369 and 356;
  - the cyclist, 88 and 77;
  - the loose dog, 226 and 218;
  - the charging dog, 30 and 34.

**In play**: one windowed burst of seed 4242 on day 3, with the row forced, shows a pack coming down
her sidewalk at her in the front view, the halo on its first child, running through her and on
behind her. The frames are in the evidence folder.

**Every new test fails under a mutation**, each listed in the evidence folder's README
(`docs/evidence/cozy-raven-schoolchildren-2026-12-02/`).

## Picks, each open to the player's overturn (inbox #1831 in dotted-raven)

The design's, read from "group of school children running on the street" (minty-hedgehog #450),
which says what and where and nothing about how it is met:

1. **On the sidewalk and squares**, never the carriageway, whose cars are lethal and know nothing
   of an event's figures. The alternative is the carriageway.
2. **Days 2 to 7.** The alternatives: from day 1; or gone at the curfew (day 6), a sharper story
   beat that costs two days of the row.
3. **About 14 points a pass, no badge.** The alternative is a heavy hit with a badge, the cyclist
   without the lethality.
4. **Five children, two pictures.**
5. **Coming toward her**, as the loose dog does. The alternative, a pack overtaking her from
   behind, is a thing she cannot see coming and would need a cue of its own.

The builder's, where the design was silent:

- **Which way a trail lies is a fact of the picture**, `EventPictures.trails_along_its_heading()`,
  rather than a second setting on `LookSpec`. It keeps the dog's footprint, and with it every placed
  row of every day, unchanged.
- **The retirement asks the same question as the departure** (`EventUnreachable` handed
  `out_of_sight_beyond()`). The design named only the departure and the streaming. So the loose
  dog's retirement also moves 26px out, beside its departure.
- **The leader runs a straight line and only the four behind it weave**, so the field stands where
  the leader is drawn.
- **The numbers of the drawing**: the slots, a 3px weave every 40px, a stride every 16px offset
  0.37 of a stride from child to child, and a 4px shadow.
- **The drawing itself**: the two children, their colours and satchels, the 14×30 canvas.
- **Each child faces the way it is running where it stands**, rather than all in the view of the
  leader's heading, so a child still coming up to a corner faces the way the leader went only once it
  has turned it. The alternative is every child in the leader's view, which on a half turn draws the
  children behind it running backwards for the third of a second they take to reach the turn.
- **The numbers of the turn**: the chord read 24px either side of a child, the trail kept back twice
  what the row trails, and the bound the test holds, three frames' run.
- **The last child at 40px rather than 50**, so the pack stays inside its 56px trail round a bend.
  The alternative is a longer trail for the row, which moves its footprint and how far out it leaves.
- **The halo traces the leader alone**, which the design's "by the halo's own rule" read as the
  instance's own rim.
- **Where the caret scenarios live**: in `tests/test_event_carets.gd`, whose suite holds the mark
  a live event carries, rather than `tests/test_danger.gd`, which the design named and whose header
  hands an event's own mark to the carets suite.
- **The cost rules are held by the row-by-row checks already in `tests/test_events_costs.gd`**
  (walking through costs something, running past costs more), shown failing for this row under a
  mutation, rather than by a second check that names it, which would duplicate them.

## Left open

**Unmarked by about a point.** On her own line the pack projects within a point or two of the
amber caret's line. It is built as the numbers fall: no caret. Whether it should be marked is the
player's. A peak of about 25 would project past the line, since the projection scales with the
peak, while keeping the pass under 16.

## Rejected

- **Turning the formation's frame toward the new heading over the ground covered**, the review's
  other way: the children would still cut the corner across the ground inside it, the building
  included, where the trail keeps them on the ground the leader ran.
- **Laying a child across the trail's direction at its own spot, unscaled**: on a half turn that
  direction flips at the fold and the child jumps across the line.

- **A `FlockSpec` flock of five**: each animal would emit, the pack would be five sources to the
  baby, and `docs/COSTS.md` could not walk its cost (the design's own rejection).
- **Keeping `Tuning.OUT_OF_SIGHT` for the departure and streaming**: the last child, 56px behind,
  would vanish inside the corner of her view as the pack left.
- **One shape of trail for both rows**, the box grown on every side for the dog as well: it would
  move the dog's footprint, its placement and every day-1 fingerprint, for nothing the dog draws.
