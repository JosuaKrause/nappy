# cozy-raven — A repair van at the kerb, three crews from one row, a wall by fit · 2026-12-02

The player listed a "sewer/cable/electricity repair van with orange cones and manhole" among the
events they wanted (minty-hedgehog #450). The design for the entry's six (its section 6, written by
Fable) made it the parked van's decision in three more faces: a utility crew's site at the kerb that
takes its sidewalk whole, silent, so the street it stands on is one she walks the far side of, drawn
as one of three crews. That is what is built here, by Opus. **It was the entry's last event**: with it,
every event of the player's list is built (the crane as a road closure, cozy-raven-tawny-chipmunk),
and the entry's folder, `docs/todo/2026-10-03-cozy-raven/`, goes in the same pull request.

## What was built

**A row, `repair_van`, RECURRING, from day 2 with no last day**, placed on the map (`MAP`) on
sidewalks, pinned to the kerb lane (`in_the_lane(AT_THE_KERB)`) and weighed 0 in a junction box. Solid
at 24px, one disc, half of the 48px the drawn site meets the ground across, walked round and parked.
Field `FieldSpec.of(0.0, 40.0, 150.0)`: peak 0 at the parked van's radii. Not lethal. The parked van's
1.3s warning. Weight 1.0, cap 9. No caret and no badge: a silent body, its picture says what it is.

**It comes out a wall by fit alone**, read off the row by `EventScheduler.role_for()` and written
nowhere: pinned 16px in from the kerb edge, its 24px body leaves 64 - (16 + 24) = 24px to the frontage,
under the 28px she needs (`RouteSidewalkRule.HER_LANE_CLEARANCE`), while walking through it costs
nothing (`docs/COSTS.md`), so it is no wall by cost and is spread along streets as the parked van is,
never pulled to the junction rims (`EventScheduler._is_a_wall_by_cost()`'s note). The build adds no
placement rule: `RowGround` already offers a wall no ground on a cell a route runs along.

**One row, three pictures.** `LookSpec` gains `in_variants(count)`, a count of pictures (1 for every
other look) copied by its refinements like its other settings. The live event answers which picture
it is drawn in, `EventInstance.picture_variant()`, a number from 0 to count - 1 read off the tile its
body stands on by the look itself (`LookSpec.variant_at()`, the one place the reading is made), set
when it is set up and again when it is moved, so the same site is the same crew every time it streams
in, nothing is saved and no stream of the day is drawn from. A look with one picture answers 0
without hashing. `EventVehicleLook` draws the row as a stationary vehicle, and
`EventPictures.stationary_vehicle_texture()` maps the number to the crew's side or end picture; every
picture of the family is in `EventPictures.family_sources()`, so the footprint the streaming reads
covers all seven and the van never pops in. `FakeEvent` answers the new question and copies it in
`answering_as()`. Nothing is keyed on the row's id.

**Seven drawings**, under `art/events/`: `repair_van_sewer.svg`, `repair_van_cable.svg` and
`repair_van_power.svg` (48×40, side on, for an east-west street), their `_end` pictures (34×50, the van
from its rear, for a north-south street), and `repair_site.svg` (30×24), the badge silhouette: the
guard frame over the manhole with two cones and no van. In every picture the same site: the open
manhole in a yellow guard frame barred in red, a worker in a yellow hard hat and an orange vest
waist-deep in it, the cover leaning on the frame, three orange cones. The sewer crew's van is
grey-green with a hose reel and a fat suction hose into the hole; the cable crew's white with a blue
stripe, a cable drum on an A-frame stand; the power crew's yellow with a roof ladder, a lightning-flash
plate and a red generator box. Each meets the ground inside 48px. The contact shadows are baked into
the pictures and the row casts none of its own (`casting_no_shadow()`), since the runtime vehicle
shadow would land as wheel ovals across the frame.

**Docs**: the row's line in `docs/EVENTS.md`'s catalogue, the van among the kerb rows and in the role
table's wall-by-fit row, `look()`'s refinements and answers there, its drawing line in
`docs/GRAPHICS.md`, `LookSpec`'s own docs, `docs/COSTS.md` regenerated.

**Tests**: `tests/test_events_catalogue.gd`, that the van is a wall on every day it stands, leaves no
line along its sidewalk, and is no wall by cost (not ending the day, not reaching the far lane, its
walk-through cost under `WALL_WORTH_OF_COST`); the stationary vehicles' picture test, made for each of
the van's crews, that every crew has a side and an end picture of its own and no picture is drawn by two
crews. `tests/test_events_placement.gd`, that over days 2, 5, 9 and 14 on seed 4242's city no van stands
in a junction box or on a tile a route runs along. `tests/test_event_views.gd`, that along twelve tiles
of an east-west street each van is drawn in its crew's side picture and of a north-south street in its
end picture, all three crews along each; that a van stood again where it stood, and at another pixel
of the same tile, is the same crew; that a one-picture row answers 0 wherever it stands; and that each
of the six van pictures meets the ground inside twice the body. `tests/test_look_spec.gd`, a suite of
`LookSpec`'s own, that a one-picture look answers 0 on every tile, that a tile answers the same picture
however often it is asked, that along four north-south and four east-west streets every picture is
drawn and none holds more than four tiles in a row, and that a refinement keeps the count and the
reading. `tests/test_events_solid.gd` and
`tests/test_events_costs.gd` hold it as they stand.

## Measured

All in `docs/evidence/cozy-raven-repair-van-2026-12-02/`.

- **The four density measurements, and the crews** (`tests/probes/cozy_raven_repair_van_density.gd`,
  eighteen cities): none on day 1; 1.5 to 3.7 vans placed a city a day on days 2 to 14; at most 2 or 3
  within 900px of her and 1 or 2 on screen at once, 0.015 to 0.055 on screen on average. **No route
  meets one, and none stands on a tile a route runs along**, on any day. The crews: sewer 170, cable
  174, power 205, about a third each.
- **The placement rows** (18 cities, `tools/compare-placement-rows.py`): 1.84 vans a city a day, every
  one on a sidewalk; by the view of its street, 0.86 on a street her routes use (its far sidewalk), 0.24
  beside them, 0.61 off them. Only the van's own cells move beyond two standard deviations. What the
  other street rows gave up, a city a day: walls 12.12 to 11.64 on her route (-4.0%), 22.39 to 22.13
  beside it (-1.2%), 21.04 to 20.60 off it (-2.1%); friction 7.00 to 6.75 on her route (-3.6%, within
  noise), unchanged beside and off it. With the vans, walls on her route are 12.12 to 12.50 (+3%).
- **The zero-cost line** (`tests/probes/m129_zero_cost_line.gd`): every route of every act keeps one on
  main and on the branch (299 of 299). Counting a pacing row's whole beat as blocking, which the probe
  reads as a second view since she passes a pacing row by timing, all routes 166 to 161 of 299, act IV
  27 to 21 of 46 on its one sampled day, act III 46 to 48.
- **Fingerprints**, main against the branch at `e213e4239`, whose code still had the getter
  `LookSpec.variants()` that the review of #1942 had removed (a run at a later commit prints no such line):
  every row gains the `variants` answer and nothing else moves in it; the seal and region planners stand the same rows on the same seeds and days (`RFP`), each
  hash moving only for the new answer in the row's dump; the looks are equal but for the van's own lines.
  Unit draws, placement cells and the day walks move from day 2 on street units and are equal on day 1,
  on every alley unit and every open-ground unit; six junction cells move by one placement, the day's
  spacing read across units, as the food cart's build found. **The design expected the director's picks
  equal**: they move on days 6 to 14 (the neighbor's start, the roadblock guard's spots, and a task's
  contact and a mast's ground on days 6, 10 and 11), because each pick is tested against what stands
  (`CityMap.is_obstructed()`) and drawn again when it lands on a standing body, and the vans are
  standing bodies; the food cart's build found the same cause on its days. What every source charges
  her is equal on day 1 and on every sampled day of seed 4242 once event ids are read past. The route
  mix moves by one meeting on two seed-days of twelve.
- **Three recorded baselines move with the day's plan, and are recorded again**:
  - **The observers' run log** (`tests/fixtures/observed_run_log.txt`). Its line listing the rows day 2 plans now holds one repair van, and other rows moved by one or two as the unit draws spaced round it: `construction` 52 to 54, `food_cart` 4 to 5, `chatting_mother` 3 to 4, `pigeon_flock` 3 to 4, `homeless_yeller` 11 to 9, `market_stall` 50 to 48, `ice_cream_van` 3 to 2. Its line for the neighbor leaving for work goes from 138 to 142 tiles of walk to the station door. His way is laid round what stands at the dawn (`StationWay.lay_the_way()`, keeping him to sidewalks), and what stands on day 2 changed with those rows.
  - **The route rig's walks on day 6, run seed 4, and day 8, run seed 777** (`tests/test_route_rig.gd`). **No van stands in her way on either: each day's one van stands more than 800px from her walk.** What moved them is the van's share of the street bags, which changes which row a unit draws where no van is drawn (traced by the review of #1942 from inside the suite's walk test, printing what stood within 220px of her at every sample):
    - **Day 8, from its 11th sample.** The branch's draws stand a market stall at (2640, 1504) and a roadblock at (2544, 1472) at the corner where main's walk turned west, so she goes on one block north before turning and comes back down a street further on.
    - **Day 6, from its 15th sample.** Main placed a charging dog at (2384, 1648) by the café corner, which charged and followed her from sample 11; the branch places none there, and its café tables stand a tile and a half further north. At sample 14 a second dog charges her from the north: on main, with the first already behind her, the rig kept north; on the branch, facing only the one ahead, its re-plan turns her back onto the next street.
  - **The stall's makings are still on day 6**: the two moving vans either side of the road and the charging dog stand on the branch as on main. The new walk reaches the gap between the vans at its 32nd sample and passes it. Run about a tenth of a second out of phase (the review's scratch run), the branch's walk wedged there as main's golden did, which was the rig's own aim at a tile centre nearer a van than her radius; #1943, merged here, fixed it (`RouteRigPlanner.to_world()`), and on the merged tree day 6's walk is the branch's sample for sample.
  - **Both walks repeat across runs** (two runs on the merged tree, identical). A re-plan every second instead of every half second still moves her off day 6's walk partway through, measured with that mutation. The walks' comment states no figure.
  - **#1943's check that the walk's route lines name its day** assumed every walk writes one. Day 8's walk on the branch meets nothing it re-plans for and writes none, so the merge reads the lines per walk and asks once that the three walks wrote some between them; with the old label, days 6 and 12 still fail it.
- **`docs/COSTS.md`**: a silent wall's lines, as the parked van's.
- **In play**, two windowed stills of seed 4242 on the merged tree (`--spawn event:repair_van`, the day's first van): day 5's cable crew side on at the kerb of an east-west street, day 4's power crew end on in the kerb column of a north-south one. Each stands at the kerb with its site beside it on the sidewalk, and the van reads about one and a half pram lengths long; whether that reads as a van beside the parked one is the review item's to judge.
- **Every new test fails under a mutation**, listed in the evidence folder's README, but one: the
  junction weight left out alone fails nothing, since the kerb lane already refuses every junction
  tile. The weight is kept as the design writes it, a second guard.

## Picks, each open to the player's overturn (inbox #1831 in dotted-raven)

The design's, read from the player's words (minty-hedgehog #450), which name the trades, the cones and
the manhole and say nothing of where, when or what it costs:

1. **A silent wall by fit, with nothing new for the route**: a pulsing pump or generator would make it
   the ice-cream van again, and a coned-off lane of the carriageway would need the crowd's cars to
   answer an event's cones.
2. **One row drawn as three crews, the trade picked from where it stands**, all three from day 2. The
   alternative ties the trade to the story.
3. **A compact site inside one 48px disc**, so every reader of a body sees a shape it knows. A long site
   down the sidewalk needs a capsule body.
4. **No last day.**

The design's numbers (body 24px, peak 0 at 40 and 150px, a 1.3s warning, weight 1.0 and cap 9) are built
as written.

The builder's, where the design was silent or could not be built as written:

- **The manhole beside the van along the street, not on the building's side.** The design put the
  manhole "on the building's side" of the van; one picture serves both sidewalks of a street, and the
  building is behind the van on one and in front of it on the other, so no one picture can keep it on
  that side. The site is at the van's rear in the side picture and in front of it, down the street, in
  the end picture.
- **The drawing itself**: each crew's colours and gear as listed above, the van drawn about 36px long
  so the whole site fits the disc, the cones and the worker the same in every crew, the badge 30×24.
  Read for it: the design's list of each trade's van and gear, and that none may read as the unmarked
  van, the cones and the frame being in every view.
- **Contact shadows baked into the pictures**, with the row casting none of its own.
- **The crew's hash.** The design asked for a hash of the tile "the way `EventFlock` seeds a flock";
  that hash changes slowly along a north-south street and repeats one crew down it, so the crew is
  hashed with a finalizer that spreads neighbouring tiles (`LookSpec._tile_hash()`, behind
  `LookSpec.variant_at()`), and the flock's own roll is left as it is.
- **Where the variant's setting is tested.** The design named `tests/test_event_parts.gd` for it; that
  suite drives the manager's parts, not a row's look, so the setting and its reading are held by a
  suite of `LookSpec`'s own, `tests/test_look_spec.gd`, and the views suite holds them through the
  shipped row.
- **The placement test samples days 2, 5, 9 and 14**, one of each act and the last.

## Left open

- **Whether the strip beside an end-on van reads as one she cannot take.** End on, down a
  north-south street, the van is drawn narrower than its body (an end picture keeps its narrower
  projection rather than being stretched to the body's width): it draws about 31px of the sidewalk
  free between its picture and the frontage, where its 24px body leaves 24px and she needs 28px. The
  review item cozy-raven-misty-swan asks it.
- **Whether three crews are enough variety on the far sidewalks**, and whether the site reads as a
  sidewalk that is taken from far enough down the street to plan for. The review item
  cozy-raven-misty-swan asks it.

## Rejected

- **Adding the van to `SealPlanner`'s soft-seal pictures** (the pairs of bodies that close the sidewalks
  of the streets off the day's route tree): a picture added there changes which picture every sealed
  street draws, and the design sets it aside for the player.
- **The trade read from the day's stream or saved with the placement**: a hash of the tile needs
  neither, and the same site is the same crew however often it streams in.
