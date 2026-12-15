# gentle-plover — A parked vehicle heads the way the lane beside it goes · 2026-12-14

**What was built.** The entry gentle-plover's one item, "The parked vehicles stand along the
direction of the street they are on" (`the-parked-vehicles-stand-along-their-street.md`), whole;
the entry is closed with it. It was asked for in the chat (inbox #2332 in pebbly-otter) and built
at once, and the entry was filed from the same note while it was built. The player's words: "cars should
always be parked alongside the travel direction. ie the ice cream trucks in the vertical example
should be vetical, too. btw the ice cream truck looks good but has the same size issue". The size
is the entries sandy-rabbit's and velvet-magpie's and is not touched here. A second instruction
while it was built (inbox #2335 in pebbly-otter): the sidewalk beside a parked vehicle stays as it is,
what is shut stays shut and what is open stays open, and only the direction it faces changes; the
player decides about whole or half sidewalks separately.

**What was wrong.** A vehicle parked at a curb was sited with the facing every plan starts with,
due east, whatever street it stood on. On a street running up the screen the delivery van, the ice
cream van and day 10's riot van were drawn side on, across the sidewalk and over the curb. The
moving van and the repair van chose a side or an end picture by the street's axis already, but
their side pictures are authored facing west and were mirrored as if authored facing east, so on
either sidewalk of a street running across they pointed west.

**What it is now.** A row says it parks along its street in its body
(`BodySpec.parked_along_its_street()`, the lie `PARKED_ALONG`, asked as
`EventDef.is_parked_along_its_street()`): `delivery_van`, `ice_cream_van`, `repair_van`,
`moving_van` and `night_raid`. Where a plan of such a row is sited, `PlanBuilder.park_along()` faces
it the way the traffic of the lane beside its sidewalk goes (`CrowdLanes.way_beside()`, the right
hand traffic of `CrowdLanes.road_direction()`): right on the south sidewalk, left on the north, up
on the east, down on the west. `PlanBuilder.build()` calls it for everything a day, a unit or a
recipe sites, and `SealPlanner._place_soft()` for the soft seals' pairs, which it places itself.
`EventVehicleLook._draw_stationary_vehicle()` takes `side_faces_west` as `_draw_eight_view()` does,
set for the moving van and the repair van.

**Every vehicle that stands, and what it does now.**

| Vehicle | Before, street running across / running up | Now |
|---|---|---|
| Delivery van | side, nose east / side, across the sidewalk | with its lane: side / front on the west sidewalk, back on the east |
| Ice cream van | side, nose east / side, across the sidewalk | the same as the delivery van |
| Riot van, day 10's scripted raid | side, nose east / side, across the sidewalk | the same as the delivery van |
| Riot vans at her door (`ResistanceHappenings`) | her street runs across; they stand on its south sidewalk, nose east, which is their lane's way | unchanged, and a check holds it |
| Repair van | side, nose west on both sidewalks / end on, its rear | side, nose with its lane / unchanged: there is only a rear end picture |
| Moving van | side, nose west on both sidewalks / end on, its ramp | side, nose with its lane / unchanged: there is only the ramp's end picture |
| Fire engine, police car waiting, unmarked van stopped | they drive in and keep the heading they drove, which is their lane's | unchanged |
| Army trucks | drive through and never park | unchanged |
| Burnt-out cars | lie across the street, a hard seal | unchanged, on purpose |
| Crash | the two cars lie as they struck | unchanged, as the player asked |
| Lorry backing into a building | backs across the sidewalk out of the wall, its tail in the building | unchanged, as the player asked |

**The plans.** The heading is read off where a plan stands, so nothing draws a number for it and a
seed's day is the day it was. `tests/probes/placement_fingerprint.gd` and
`tests/probes/unit_draw_fingerprint.gd` (every unit drawn, six cities, days 1 to 14) were run before
and after: every line is the same but the facing of these five rows, and no other row's line
differs. Nothing is refused that was not; no route guarantee, density or fairness contract reads a
parked vehicle's facing (`BodyStance.of()` reads it only at a junction or off a street, where no
curb turns it).

**The sidewalk beside it.** The bodies are unchanged, so the passage is too, on both kinds of
street, measured with `BodyStance.pieces()` on a hand-laid street on all four sidewalks with the
old facing and the new: the delivery van (a 22px disc at the curb tile's middle) leaves 26px to the
frontage, the ice cream van and the repair van (24px discs) 24px, the moving van (a 28px band, a
24px capsule along the street) 24px, and the riot van (a 44px disc on the band's middle) none. All
are under the 28px she needs (`RouteSidewalkRule.HER_LANE_CLEARANCE`): each shut its sidewalk
before and shuts it now, as inbox #2335 in pebbly-otter asks.

**Pictures against bodies, for the entry velvet-magpie.** The bodies are round. On a street running
up, the delivery van, ice cream van and riot van are now drawn end on, 34px across and 50px down the
screen. The delivery van's picture is 6px longer along the street than its 44px disc, the ice cream
van's 2px longer than its 48px disc; the riot van's is well inside its 88px disc. Across the street
the pictures are narrower than the discs (34px against 44, 48 and 88). Changing a body is that
entry's.

**What the item left to the build.** Which rows park at the curb and the view each takes on a street
running up: the five above, with the front, back and side views their siting's heading selects.
Whether the body turns with the vehicle: it does not, as inbox #2335 in pebbly-otter asks, so the
sidewalk beside each is what it was. The reversing lorry stays as it is, as the item says.

**Considered and not done.** Keying the turn on `AT_THE_KERB` was rejected: the hard seals put
`AT_THE_KERB` on rows that are no vehicle, the food cart is not one, and the riot van's lane is
any. Turning the vehicle where its body's stance is worked out (`BodyStance`) was rejected: the
plan's facing, which the view and the men getting out read, would then disagree with it. New end
pictures seen from the front for the repair van and the moving van were not drawn: the west
sidewalk's vans, which head down the screen, show their rear, a question for the player below.

**Open to the player's overturn:** that the burnt-out cars keep lying across the street; that the
repair van and the moving van show their rear (the manhole, the ramp) on both sidewalks of a street
running up; that a van end on, taller on screen than side on, now hides more of what stands just
above it on the screen. The review item gentle-plover asks the first two.

Held by `tests/test_crowd_lanes.gd` (the lane beside each sidewalk), `tests/test_plan_builder.gd`
(each row turned on all four sidewalks, and the food cart and the burnt-out car not, with no draw
spent), `tests/test_seals.gd` (the soft pairs' vans), `tests/test_event_views.gd` (the views, and
the mirror of the moving van's and the repair van's side pictures) and
`tests/test_resistance_happenings.gd` (the vans at her door). The stills are in
`docs/evidence/parked-along-the-street-2026-12-14/`.
