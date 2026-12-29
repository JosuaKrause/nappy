# plaid-swan — The burst water main is a pipe come apart in the hole it washed out, between two rows of barricades · 2026-12-25

The whole entry: the burst water main modelled anew after the player's design, "Let's start from the pipe excavation model and put a break in the pipe" (inbox
#2800 in brisk-alpaca), and in the game in place of the pictures of the record fluffy-rabbit (curly-walrus, "The burst water main is drawn from its model, and
its water moves", #2792). The second pass beside real footage stays the entry freckled-otter. The pictures and clips are in
[the evidence folder](../evidence/curly-walrus-the-main-washes-out-the-street-2026-12-24/).

**What is built.**

- **The model.** An old iron main lies bare in a hole in the middle of the street; two of its lengths have come apart at their joint and stand out of line, and the
  water shoots out of that gap, falls back into the hole and stands a little on the bottom, where it runs off along the main at both ends. The
  hole is ragged, its walls are washed out, and plates of asphalt with their yellow line, curbstones and sidewalk slabs lie tilted in it. The street round it is dry
  and clean up to the broken edge.
- **A straight row of the closed road's barricades on either side**, from house to house with their lamps, and nothing else.
- **Only the water is a loop**: 48 pictures of 50 ms, as large as the hole. The hole and each row are one picture each. So `StreetLoop` holds a thing's parts,
  and `StreetLoopLook` lays each on a node of its own, sorted where it stands: the hole and the water under her, she behind the row below the hole and before the one above it.
- **On a street running across, a row stands in sixteen parts, a trestle each, at the trestle's own feet**, since there it goes away from the camera and she comes to it
  from the side. First the whole row was sorted at one point, the middle of the street, and its lamps and legs lay on the hood of the stroller where she was stopped; the
  review found it, as the closed road's review had found the same of its barriers (the record crisp-wombat). Both are cut by one function now
  (`StreetFilling.one_under_the_other()`). The closed road's table of feet does not fit here although the canvas has the same lines: its barriers divide the street evenly, and
  these are two on each sidewalk and four on the road, so they have a table of their own, held against the picture (`tests/test_street_loop.gd`).
- **The ground it shuts reaches from the outer foot of one row to the outer foot of the other**, 226 px along a street running across and 146 along one running up, so
  that nobody walks through a barricade. It was 154 and 132, the torn road and the water one could not see through, with cones past it that she walked
  among; the rule that kept garbage out of those cones (`StreetLoop.reaches_past()`) went with them.

**What it takes on the graphics card**: 1.4 MB for the water of all four streets, by number (5.7 in full colors), and 0.5 MB for the holes and rows in theirs, beside 6.2 and 1.0 for
the pictures it replaces.

**Its pace.** Every drop falls as gravity has it at 25 px to a meter, 0.4 to 0.8 seconds in the air; the evidence's README says how that was measured in the pictures. In the model
before it each drop flew for 1.2 or 2.4 seconds whatever its height.

**Where it stands**, over ten cities on days 1, 3, 5, 9 and 13 (`tests/probes/curly_walrus_ways_in_by_the_burst_main.gd`), on one tree with the length alone changed (before #2793, since when a closed street
has its barriers and no seal, so that every row loses a few mains):

| Length across, up | Burst water mains | Before a house's door | Across an alley's mouth |
|---|---|---|---|
| 154, 132: the pictures before | 786 | 125 | 30 |
| **226, 146: from row to row, built** | **695** | **197** | **48** |
| 206, 146: the rows across moved in to 94 px from the middle | 699 | 199 | 45 |

- **The rows stay 104 px from the middle**, as in the clips the player said yes to: moved in they win three mains and no door. The built line has the rule for trees below; without it, it was 696, 199 and 49.
- **The same streets are shut**, 6461 in all three, 6099 of them whole. 91 mains gave way to another picture: 16 to a works fence, 5 to a fallen tree, 7 to a crash,
  and the other 63 to burnt-out cars (1888 bodies in place of 1638).
- **Doors:** on day 1 94 in ten cities stand before one in place of 56, on day 3 67 in place of 34, and from day 5 on as many as before, since the burnt-out cars take those places.
  On the first days nothing else quiet shuts a street, and few streets have 240 px between two doors.
- **With #2793 merged in**, where a closed street has its barriers and no seal, the same count gives 690 mains, 196 before a door (94 on day 1) and 48 across an alley's mouth, where the
  old length gives 779, 125 and 30. The probe plans day 3 without the streets kept open for the fire's engine (#2796), where the game stands no main.
- **A mouth shut is not an alley shut**: of the 47 alleys with a main across a mouth in these ten cities on the five days, 32 can still be entered from their other end (14 of 22 on day 1; there the mains cut off 5, and 3 are cut off without them). On the ground she can walk from her door that day, past every seal and closed street, the mains
  alone cut off 10 of 1250 alleys and none of 150 courts; the old length cuts off 12 alleys and no court.
- **None stands where it has no room**: in a street tree, on a fixture or in a body of the region's wall. A main whose street has no such place takes the first of the day's other
  pictures that has one, those that shut the street whole before a pair on its two sidewalks, and the street has no seal where none has (`SealPlanner._in_its_place()`). First only another
  picture that shuts the street whole was asked, and the review found the street with none on day 1 (city 90613, `(5, 9, 0)`: two pits beside the main road, whose fallen trees would
  lie on it) and one whose main shared 16 px with a roadblock of the wall (city 90520, day 14, `(10, 6, 0)`), which stood so at the old length too.
  Counted again over 14 cities on days 1, 2, 3, 5, 9, 12 and 14, both streets among them: 1317 mains, none
  over a pit and none in a body of the wall.

- **A pedestrian street with a way into a park at each end has no seal before the burnt-out cars come (day 4)**: the main and the works fence are both too long to
  stand between the two, and the street stays open, as a street full of trees does. The shorter main fitted. It never happened in the ten cities; `tests/test_seals.gd` makes the case.
- **`test_observers`' recorded day** has one line changed: on the street `(1, 3, 0)` a crash stands in a main's place (16 mains and 17 crashes in place of 17 and 16). The street is
  320 px long with one house's door; the shorter main ended 19 px before it, every place of the longer one is before it, and on day 2 no quiet picture fits there, so the
  next draw stands, which is the crash. Three other mains moved by 16 to 48 px (the review's trace).

**Choices the words left open, each open to the player's overturn.**

- **More mains stand across an alley's mouth**, 48 for 30 in the ten cities, where the street has no other place. No more alleys are cut off by it (above). The alternative is a crash or
  a pair on the sidewalks there.
- **A house's door between the two rows** where the street has no other place: she cannot stand before it that day, as before a door behind a closed road's
  barriers, which shut the whole street with its doors. The power station's door, her own street and a courtyard's last way in are kept free as before.
- **A thought about it shows the hole**, with the pipe and the water, and not the barricades.
- **A crumb of the wall sliding in now and then** was weighed and not made.

## What the player asked of it

- "don't draw a shadow for water main breaks." (PLAYTEST-66): met, nothing of it casts one, the barricades included; `tests/test_event_views.gd`. Asked again of the main without a shadow
  between its barriers, beside things that have one, "Sits fine on the road" (PLAYTEST-68), so it is not asked a third time.
- "splashing water (from the main break) or puffs of smoke (from the car crash) or steam (from the escape) should have (at least) a two frame animation to convey what they are better" (PLAYTEST-128 12): met for the water, 48 pictures; `tests/test_street_loop.gd`. The crash is the entry sunny-trout's, the steam the escape's.
- "separate the animated parts out and only animate the small bits not the entire texture" (sunny-lynx): met to the letter, the water alone is a loop and the hole and the barricades are still pictures; `tests/test_street_loop_look.gd`.
- "for the water main don't use the previous graphic as reference. start from scratch" (inbox #2763 in spry-hedgehog): met, the model starts from the closed road's dug-up trench and from photographs of washed-out streets.
- "but I'm leaning more towards B" · "it is better than what is currently in the game. we will have to revisit it later. maybe I'll get some reference footage" (inbox #2763 in spry-hedgehog): of B, which this replaces after the words below; the later look is the entry freckled-otter.
- "is that sped up?" (inbox #2800 in brisk-alpaca): no, and the new water falls as gravity has it, "Its pace" above; `across-upper.webp`, `up.webp`.
- "The water main break. Let's start from the pipe excavation model and put a break in the pipe." · "Let's water come out from there." · "Pool a little bit in the hole (the water won't fill up the hole fully. It will wash out the hole instead) the walls will wash out a bit and the asphalt will cave in." · "That's where we're at when she comes by" (inbox #2800 in brisk-alpaca): met, `third-still-street-across.webp` and the clips.
- "you don't have to literally take that model since the hole probably wouldn't stretch the while street like in the excavation and instead of construction equipment there would only be a safety barrier" (inbox #2803 in brisk-alpaca): met, the hole takes the middle of the street, and beside it stand barricades and nothing else; the same pictures.
- "Why is the street wet?" · "Why is the fountain coming from somewhere not the pipe? Breaks would happen where two segments meet" (inbox #2805 in grassy-pelican): met, the street is dry, and the water begins in the gap between two lengths; `third-still-street-across.webp` beside `first-still-street-across.webp`.
- "What is an that random dirt on the street?" (inbox #2805 in grassy-pelican): met, nothing lies on the street; the same two pictures.
- "You don't need the crack in the pipe. The misaligned segments already fully convey the message" (inbox #2805 in grassy-pelican): met, the crack is gone and the joint as it was; `third-still-street-across.webp` beside `second-still-street-across.webp`.
- "New: the burst water main, moving -- looks good" (inbox #2826 in bouncy-bunny), of the two clips of it in the running game, across and up: met, those pictures are the ones in the game, the rows where they stood; `across-upper.webp`, `up.webp`.
- "Broken pipe, street up -- this one looks good" (inbox #2813 in spotted-otter), of the still of the street up, which asked "two rows of barriers, one on each side: good, or is one enough?": met, that model with its two rows is the one in the game; `still-street-up.webp`, `up.webp`.

Their words for every model of its kind:

- "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko): met, the rows reach from house to house, the last 16 px under the roof below.
- "why is it the small cars?" · "why do you keep adding small things?" (inbox #2752 in calm-gecko): met, the clips are the running game with what is still drawn the old way taken off.
- "at the same time a courtyard can be completely sealed off by a barrier because it blocks the entrance alley" · "the same applies to alleys." · "the reachability checks need to take
  alleys and parks properly into account." (PLAYTEST-20 1): met for the courts, none of which a main cuts off, and for the checks, since the day's ways to the calm places and to its task are found
  with these streets shut. Met in part for the alleys: the mains cut off 10 of 1250, two fewer than at the old length, although they stand across 48 mouths in place of 30. It stands
  under the choices and on the review item.
- "the probability of blocking off alleys should be way lower" (PLAYTEST-25 5): the mains keep to it in part, by the same count: fewer alleys cut off than at the old length, more mouths with a main across.
- "should still be possible to avoid them but it should be clear that that road cannot be taken" (PLAYTEST-01 12): met, two rows of barricades from wall to wall, and she is stopped at
  them on both sidewalks and from both ends; `pressed-against-the-barricades.webp`.
- "roofs also should be drawn over objects." · "the barrier looks on top of the roof in those pictures." (PLAYTEST-57): met, the lower house's roof lies over the rows' near ends.
- "the graphics don't look like the in-game counterparts so that's very confusing" (inbox #1811 in speckled-elk), of the thought bubble's pictures: met, `icon.png` is cut out of its own pictures; `tests/test_street_loop.gd`.
