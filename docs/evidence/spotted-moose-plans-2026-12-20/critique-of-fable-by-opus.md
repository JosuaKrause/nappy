# The Fable plan read against the code, the records and the readings (by the Opus planner)

Read: `plan.md` whole, after `plan-opus.md` was finished. Code on origin/main at `41f6959f5`. One game run, below. "Its" is the Fable plan's.

**The two plans agree on the frame**: one owner, a pure function of the map, fixed for the run; its own roll for each kind; the event's site keeps off the thing; one thing with a body at most to a side, at one end; nothing saved; nothing
placed is moved afterwards. What follows is where it is wrong, where it is silent, and where it is better than mine.

## The run that decides the walkers

Both plans left the walkers' cost unmeasured and chose opposite ways: its walkers change to the lane along the houses, mine bend a little round the thing. I built both as a prototype on today's
streets and ran them once (`opus-bend-probe.gd`, `opus-bend.patch`, `opus-bend-run.txt` here). 12 streets of 6 cities, day 1's crowd, **a thing in the second clear tile of every block on her side**, which is about
twice as dense as its plan, she at a fixed line at walking speed, 626 s for each line, the same crowd for each way. Contacts with a walker in 40 s:

| Her line, px from the road | As main | Walkers change lane | Bend to 24 | Bend to 30 |
|---|---|---|---|---|
| 32, the middle | 0.06 | **0.19** | 0.83 | 1.02 |
| 36 | 0.06 | 0.26 | 0.51 | 0.83 |
| 40 | 0.26 | 0.89 | 0.19 | 0.70 |
| 42 | 0.26 | 0.96 | 0.19 | 0.57 |

The counts are small (1 to 16 contacts a cell), so 0.06 against 0.26 says nothing; 0.19 against 0.83 (3 and 13) does. She is held to her line and not pushed off it. The new streets are not measured.
The runner marks the probe failed only because it left its own listener and list behind; there was no script error.

**Reading: on today's streets changing lane is the better way for the line she walks without care, and I give up the bend.** Its price is the line near the houses, where she meets those who step over.
It also shows that the change of lane **works on main as it is**: I only recorded the thing's curb tile as taken (`CityMap.obstruct_tiles()`). So its step 3 need not wait for curly-marmot's steps C and S (point 3).

## What is wrong

1. **Nothing keeps an event off a lamp, a bin or a light.** Rule 4 refuses a day's body the cross-section of a thing **with a body**; rule 5 refuses "a mark, a person or a danger" a tile whose **middle** lies on a thing's ground. A lamp
   (12 by 8), and a bin (15 by 9) at 6 px behind the road, cover no tile's middle (16 px from the road today, 18 to 20 later). So a delivery van is drawn standing in a lamp and on a bin. A bin is on one side in three. Its lamps stand in the junction's corners, and 456 of the
   2241 events of the census stand on a junction box: about 19 a city each day, so up to about 5 of them at the lamp's corner.
   *Right:* a standing body, or the ground under a parked vehicle's picture, is refused wherever it would touch **any** thing's foot; the whole cross-section only for a thing with a body.
2. **So step 2's check proves the hole.** "`placement_rows.gd` equal to main" for lamps and bins can be equal only because nothing is refused. With point 1 put right the day's rolls shift.
   *Right:* the check is main's count within what the seeds differ by, and a test that no body of the day overlaps a foot.
3. **The spots wait for too much.** Steps C and S are the sixth and seventh of curly-marmot's, just before the switch, so hydrants and mailboxes come at the end of it. The player wants to see all of it in the game soon. The run above needs neither.
   *Right:* a record of its own of the curb tiles the things take, for the run, beside the record of the day's bodies; that one is cleared each dawn (`clear_day_obstructions()`).
4. **Eight poles at a crossing under a cap of six.** Table 3.1 puts two lights for people at each crosswalk over the main road. A crossing has two such walks, so four, and four traffic lights: eight; its own table 5.4 counts them too. So the cap is broken at every crossing of the main road, and "the lamp is left out"
   means the busiest street has a lamp only in the middle of one side in four, and is the darkest at night.
   *Right:* no cap. Main-road crossings have eight poles and no lamp; every block of the main road has one lamp on each sidewalk, in the middle.
5. **Doors are not known where the owner stands.** Rule 6 keeps every thing off "a door". The owner is a pure function of `CityMap`, but a house's door is rolled in the drawn house (`Building._build_entrance()`: from its variant, its place on the screen, its free bays and its fire escapes). `StreetTrees` knows her door only. Nothing in the plan's steps or files says so.
   *Right:* the rule for every door waits for a step that makes the doors a fact of the map, needed before the large trees (its step 5). The things under 39 px high stand at the road, 40 px and more from a door, and need no such rule.
6. **The day's places do not all go through the one answer.** 4 and 5.1 say what the day places, and what arrives on the walk, "is sited through the same answer", in place of `footprint_tiles()`. Others never asked it: the masts (`dawn_masts.gd`, lines 91 and 102, ask the map for closed, held and home ground only), the
   raid's two vans, set by counting three tiles each side of her door (`happenings.gd`, 293), the spoilers and figures in parks, the officers of day 12. No spot stands on her street, but bins and lamps may, and the raid's vans would stand in them.
   *Right:* name them; each asks the owner; her street has lamps only.
7. **The bin against its own rule 2.** "A box or a rack below her head has a body." A bin is a box 18 high, nearer a mailbox than a pole, and has none. It is the stoutest thing she would walk through in plain view, on one side in three. The slide, 65 by 10 and 38 high, is the other.
   *Right:* a bin has a body and counts as the side's one spot, or stands in it.
8. **"One mailbox at least in every 4 by 4 blocks" is a promise with no way to keep it** when a place is tested and dropped and nothing is mended. *Right:* mailboxes are laid first of the spots, one drawn in each 4 by 4 field from all its sides that pass, and only then the rest.

## What is missing

9. **A chase.** The plan has no word on one. A body stops her, since the engine stops her; a chaser finds its way over tiles, and no tile is blocked, so he walks through the mailbox she slides round. *Right:* the record of point 3 is read by whoever finds a way, so he goes round as well; a check that a chase with a thing on the side ends at the same gap.
10. **The day's figures that walk.** A dog walker or a patrol paces the middle of the tiles for up to ten of them. The plan refuses them one tile and lets them walk through the hydrant. *Right:* the same record; their first place and the ends of their beat are refused, as for a standing body.
11. **A body at the houses just past a spot.** Rule 4 keeps the two off one line, not off neighboring ones. A walker sent into the lane along the houses by a mailbox then meets the poster crew in the next tile: 48 px to cross, at 90 px a second half a second, about a tile. *Right:* two clear tiles between a spot and a body in the other lane (to be read in the crowd's suite).
12. **How an answer by a body's length is paid.** `RowGround` keeps one answer for rows that ask the same question, and a row's length is not in the question. Left out, a van gets the answer made for a person. *Right:* the half length in whole tiles joins it. Section 9 says sites go by their tile and "not yet by the body's length"; rule 4 needs it from the first body on, today's van of 88 included.

## What holds

- **The event's site keeps off the thing**: yes, for every row at the curb. The van of 140 still has three places (tiles 6, 7 and 8) on a side whose spot ends with the fourth tile, and five where the spot is one tile. The census has the worst case, 3 by 2 tiles on every side, at 1.2 in a hundred fewer events over the four days; a van's length is not in that reading.
- **Crosswalks' mouths, closures, seals**: nothing with a body in the first and last tile; the seals step aside as for a tree. Good.
- **Step 1 changes nothing**: true, if the fingerprint of the day is equal. It also shows nothing, so it should go in with the lamps and not be waited for alone.
- **What a tree hides**: freckled-magpie's distances and marks over the crowns, as in mine. That a dangerous row gets no tile under a crown is in both.

## Where it is better than mine

- **Lamps at the crossings' corners.** Mine stand in the middle of a block, and with their feet kept clear a van of 140 has no place left on such a side. My mistake.
- **Walkers change lane**: the run.
- **The mail truck's mailbox** (plaid-stork) and the floor for it; mine has none. **One kind of tree to a run.** **A bench has a body.** **A small mark is not put behind a mailbox.** **A flood with her width** as the check.

# Differences

Each line: where they part, the joint line I propose, whose it is.

1. Round a body: walkers **change lane**, from a run-long record of the curb tiles taken, read by walkers, walking figures and chasers. *Fable's way, my record.* The contacts are read again on the new streets.
2. An event against a thing without a body: refused where it would touch the foot; the whole cross-section only beside a body; by the row's own length. *Opus.*
3. Bin: a body, and it is a spot. Post, lamp, light, tree: none. *Opus; the last four are both plans'.*
4. Bench: a body. Flower bed: a body. Swing, sandbox, seesaw: none. Slide: a body. *Fable for the bench, both for the bed, Opus for the slide.*
5. Lamps: one at a corner of every ordinary crossing, one in the middle of one side in four without a spot; on the main road one in the middle of each block on each sidewalk and none at its crossings. *Fable; the main road is mine.*
6. Lights for people on foot: two a walk over the main road, four a crossing, no cap. *Fable's count, the cap struck.*
7. How many spots: 2 sides in 5, bins among them, about 200 a city. *Fable's number, my bins in it.* A picture with half as many beside it for the player.
8. How long a spot is: two tiles at most, also on the new streets; it ends by the fourth. Two kinds may share one. *Between: mine was one thing, its three tiles.*
9. A bicycle: the stand's body is the size with the bicycle always; which stand has one is fixed for the run. *Opus, then Fable.*
10. No spot: her street, the main road, pedestrian streets, beside an alley's mouth or way in. No bin on her street either. *Both; the bin is mine.*
11. Mailboxes first, one in each 4 by 4 field, then relay mailboxes, boxes, hydrants, stands, bins. *Fable's floor, my order.*
12. Doors: a fact of the map before the large trees; until then the trees of today. *Opus.*
13. Hydrant and its posts: one long body. *Opus* (its three bodies leave gaps of about 13 px a chase can rub on).
14. A thing with a body keeps two tiles from a body in the other lane. *Opus.*
15. Masts, raid, spoilers, park figures, officers ask the owner by name. *Opus.*
16. The steps before the switch:
    a) the owner with lamps, the new traffic lights and the lights for people, the day's sites off their feet; b) the record and the first bodies, hydrants and mailboxes; c) newspaper boxes, bicycle stands; d) bins with their states;
    after it: e) doors, then large trees; f) the parks with feathery-hawk; g) the mail truck. *Its step 1 folded into a); b) to d) without waiting for C and S is Opus.*
17. The larger trees on lower sidewalks wait for the road of 96: both plans wait for the switch; the reason (on a road of 64 the crown covers walkers on the far side) is mine.

# What neither plan settles

- The contacts and the walkers' turns on the new streets, and for a bend there, where it has 20 px more. Only a run after the widths exist can say.
- What each row loses once vans are 140 long and refused by their length.
- Whether a lamp and a traffic light she walks through look wrong: the player's eye.
- How many trees, benches and beds fit a hedged park; it needs the pictures on a lawn.
- A frame's time.
