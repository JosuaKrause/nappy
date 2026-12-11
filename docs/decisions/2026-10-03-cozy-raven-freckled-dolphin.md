# cozy-raven — A food cart at the kerb of her sidewalk, a pinch she squeezes past · 2026-12-02

The player listed "food cart" among the events they wanted (minty-hedgehog #450), with nothing more
said of it. The design for the entry's six (its section 5, written by Fable) made it a pinch: a cart
at the kerb that takes one lane of her sidewalk and leaves her the other, so it is friction and stands
on the sidewalks her routes run along, priced by the lane the crowd has to share at it rather than by
its own small field. That is what is built here, by Opus. One of the entry's events remains: the
repair van.

## What was built

**A row, `food_cart`, RECURRING, days 2 to 7**, placed on the map (`MAP`) on sidewalks, pinned to the
kerb lane (`in_the_lane(AT_THE_KERB)`) and weighed 0 in a junction box. Solid at 14px, half of the
28px the drawn cart meets the ground across, walked round and parked. Field: intensity 10 over 16 to
38px, constant: the vendor and the grill, heard at the cart and not across the street. Not lethal. A
one-second warning, where the contract asks (38 - 16) / 92 = 0.24s of a stationary row. Weight 1.2,
cap 8. No caret and no badge: the umbrella is its own cue the length of a street.

**It comes out friction by each of the three readings `EventScheduler.role_for()` makes**, all off
the row's own numbers and none written: by fit, pinned 16px in from the kerb edge, the 14px body leaves
34px to the frontage, over the 28px she needs (`RouteSidewalkRule.HER_LANE_CLEARANCE`); by what it
charges for, its `line_reach()` is 16 + 22 * sqrt(1 - 6 / 10) = 29.9px, short of the far lane's 32px;
by cost, walking through its middle nets about 1.7 points (`docs/COSTS.md`), far under
`WALL_WORTH_OF_COST` and over the zero that "nothing is cheaper to walk through than around" asks.

**Two drawings**, `art/events/food_cart.svg` and `art/events/food_cart_end.svg` (36×44, anchored at the
bottom middle): a dark green two-wheeled cart with a cream band lettered in red, a steaming pan on its
plank top, the vendor behind it in a cream shirt and green cap, under a yellow and green striped
umbrella with a scalloped rim. The side picture has one wheel and a front leg on the ground; the end
picture two wheels edge-on. `FigureLook` lays the side picture where the cart's own reading of its
street says it lies along it (`EventInstance.runs_vertically()`, true on an east-west street outside a
junction, the same reading a spread's axis takes) and the end picture otherwise, so the cart's long
side lies along the kerb. Still: no part moves. `food_cart.svg` is the badge silhouette.

**Docs**: the row's line in `docs/EVENTS.md`'s act I table, the cart named among the kerb rows and in
the role table's friction row, its drawing line in `docs/GRAPHICS.md`, the kerb lane's own doc in
`EventDef`, and `docs/COSTS.md` regenerated.

**Tests**: `tests/test_events_catalogue.gd`, that the cart is friction on every day it stands and that
a line past it is left on its sidewalk; `tests/test_events_placement.gd`, that over every day it stands
on seed 4242's city, a cart on a sidewalk her routes run along leaves at least
`HER_LANE_CLEARANCE` between its body, stood where its stance puts it, and the frontage, and that no
cart stands in a junction box; `tests/test_event_views.gd`, that it is drawn in its side picture on an
east-west street and its end picture on a north-south one, each meeting the ground inside twice its
body. `tests/test_events_costs.gd` and `tests/test_events_solid.gd` hold it as they stand.

## Measured

All in `docs/evidence/cozy-raven-food-cart-2026-12-02/`.

- **The pinch, first, since the design rests on it.** The crowd funnels at the cart: walkers of the
  kerb lane step round it into hers (50 of 51 on day 3, 37 of 38 on day 5, 6 of 6 on day 9; none
  turned back or waited). **The toll is small**: within 96px of the cart, about 0.15 more contacts
  with walkers a pass and about a point more of what the crowd charges her, on a day of act I and of
  act II (day 3 +0.14 contacts and +0.91 points, day 5 +0.15 and +1.15, over 120 passes each on six
  cities), and nothing on day 9, when the cart does not stand and the streets are emptied. A whole
  pass costs about a point more. Two earlier runs on a rig row of the design's numbers agree.
- **The four density measurements** (`tests/probes/cozy_raven_food_cart_density.gd`, eight cities):
  3.3 to 6.5 carts placed a city a day on days 2 to 7; at most 3 or 4 within 900px of her and 1 or 2 on
  screen at once; a route meets 0.08 to 0.40 of them, and 8% to 29% of routes meet at least one.
- **The placement rows** (18 cities, `tools/compare-placement-rows.py`): 3.2 to 4.8 carts a city a day,
  every one on a sidewalk, about two in three on her route; friction on her route rises by about half
  on days 2, 3, 5 and 6 (6.02 to 7.00 a city a day over the run); walls on her route 12.55 to 12.12,
  within noise; no other row's cell moves beyond two standard deviations.
- **The zero-cost line** (`tests/probes/m129_zero_cost_line.gd`): every route of every act keeps one
  on main and on the branch (299 of 299); counting a pacing row's whole beat, act II's rises from 41 to
  46 of 89.
- **Fingerprints**, main against the branch: rows and looks equal but for the cart's own lines; unit
  draws moved on days 2 to 7 only. **The design expected the director placements equal**: they move
  on days 6 and 7, because the neighbor's start and the roadblock guard's spots are drawn again where
  the pick lands on a standing body (`CityMap.is_obstructed()`), and the carts are standing bodies on
  those days. **The design expected open-ground units equal on every day**: a few junction and
  open-ground units beside street units holding a cart move by one placement (a yeller to a leaf
  blower, a busker), the day's spacing between plans read across units. The route mix moves by one
  meeting on three seed-days of twelve seeds.
- **Every new test fails under a mutation**, listed in the evidence folder's README, but one: the
  junction weight left out alone fails nothing, since the kerb lane already refuses every junction
  tile (`RowGround._wants_this_side()` refuses a tile with no kerb side). The weight is kept as the
  design writes it, a second guard.
- **Two recorded baselines move with the day's plan, and are re-recorded**: the observers' run log
  (`tests/fixtures/observed_run_log.txt`), whose line listing the rows day 2 plans now holds four
  carts, and fewer of some rows and more of others: `construction` 53 to 52, `delivery_van` 50 to 47,
  `ice_cream_van` 5 to 3, `pigeon_flock` 4 to 3, while `homeless_yeller` rose 9 to 11 and
  `market_stall` 47 to 50; and the route rig's day-6 walk on run seed 4 (`tests/test_route_rig.gd`).
  On main that walk stood still for four samples a third of the way in for the chatting mother's
  designed five-second chat at tile (71, 54); on the branch, the day's plan moved by the carts, she
  walks on there. The new walk carries a stall of its own: from its 33rd sample she
  stands at about (1683, 98), wedged between two moving vans with the charging dog on her, which the
  rig's own planning reaches on main's code too, so it is the rig's, not the cart's (the review of
  #1940). The new walk repeats across runs (two runs, 154 checks each). Its comment's figure for a re-plan every second, the first sample off, is now 14 of 40
  rather than 18, measured with that mutation.

## Picks, each open to the player's overturn (inbox #1831 in dotted-raven)

The design's, read from the player's two words "food cart" (minty-hedgehog #450), which say nothing of
where, when or what it costs:

1. **A pinch that is friction**, priced by the lane and not by its field, so she meets it on her own
   sidewalk. The measurement found the funnel the pick rests on, so the design's fallback (below,
   "Rejected") was not built; the toll it found is small, which is the first thing a run should judge.
2. **At the kerb, on sidewalks only.** The alternative adds squares, which have no kerb lane.
3. **Days 2 to 7**: day 1 stays as it is, and the cart is gone with act III's emptied streets.
4. **A still picture with no line of customers.** A line would be drawn people with no body, or a body
   long enough to be a wall.

The design's numbers (body 14px, field 10 over 16 to 38px, a one-second warning, weight 1.2 and cap 8)
are built as written.

The builder's, where the design was silent:

- **The drawing itself**: dark green with a cream band, the yellow and green umbrella, the vendor's
  cream shirt and green cap, one wheel and a leg on the side, two wheels edge-on at the end, the steam
  still. Read for it: the design's "a two-wheeled cart with a striped umbrella, a steaming pan, and the
  vendor standing at it", and that it must not read as the ice-cream van (pale blue) or the market
  stall (a red and cream awning).
- **Which picture on which street is read off `EventInstance.runs_vertically()`**, the reading a
  spread's axis takes, so the cart at a junction-less end of a north-south street lies as everything
  else there does.
- **The pinch was measured walking the middle of the open lane**, 32px from the cart, the crowd
  stepped by its live tick (`Crowd.step()` and her half of the tick, which decides her contacts), on
  six cities, days 3, 5 and 9.
- **"Met on a route", for a row placed on the map**, is a cart on a tile of the route's own cells,
  that is a cart on the sidewalk she walks.
- **The look test reads the baked page**, the pictures' ink in their bottom 3px, as the vehicles'
  grounding test does, rather than the SVG.
- **The row is listed in `docs/EVENTS.md`'s act I table** though its days run into act II, as the
  schoolchildren's are.

## Left open

- **Whether the pinch is worth a choice.** Measured, it adds about a point a pass and a sixth of a
  contact on a crowded sidewalk; a run judges whether she ever chooses to wait or cross at a cart, or
  walks past it as if it were scenery. The review item cozy-raven-downy-goose asks it. If it is
  scenery, the levers are the cart's own (a wider body that still leaves her lane, up to 20px, or the
  fallback below), each a change to this pick.

## Rejected

- **The design's fallback, a louder cart that is a wall by what it charges for** (the café's shape,
  intensity 12 over 38 to 64px), which the day would stand across the street from her route: kept
  for the case the crowd did not funnel. It does, so the fallback was not built; it would be a second
  café in another picture.
- **Steam that moves**: a picture only part of which moves needs its still and moving pixels in
  separate layers, which this row does not earn (the design).
- **A rig row in the pinch probe once the row existed**: the parked probe reads the shipped row, so a
  re-run measures what ships.
