# Hedged parks (feathery-hawk): the Opus planner's critique

Read: `plan-fable.md` whole and the outputs in `fable/`. One new probe, `opus/h3_the_other_gap.gd` with its output: 10
cities with blocks of 10, days 1 to 14, 13 parks chosen by Fable's rule, 167 park days.

**In short.** I give up my corners for gaps in the middle of two sides. My measurement against middles asked the wrong
question. The two sides should always meet at a corner and never face each other; that is the one thing still open
between us. On which parks, the hint and the order of the steps I take Fable's side. One question goes to the player.

## 1. Where the gaps are

**What I measured and what it missed.** I counted steps from each corner of the block to a gap, found no difference
between corners for facing middles, and called that "nothing for the route".

- It does not hold for two sides that meet. My own table has 9 tiles between the best and the worst corner there. I set
  that kind aside for other reasons.
- It is the wrong question. What matters is Fable's: something stands at one gap, so what does the other cost her?

**The new measurement.** One gap is held, with everything within 3 tiles of it outside. She turns back 8 tiles short of
it and walks to the other gap by the streets, with the day's closures, walls and roadblocks standing:

| Gaps | middle value | 9 in 10 under | longest | longer from her door, mean |
|---|---|---|---|---|
| middles, facing sides | 25 tiles | 55 | 125 | 7.7 |
| **middles, sides that meet** | **14** | **25** | **30** | **2.7** |
| opposite corners (my plan) | 28 | 82 | 150 | 8.3 |
| two corners of one side | 16 | 51 | 127 | 5.7 |

In every kind the other gap can nearly always be reached (at most 2 of 334 cases fail). What differs is the price. For
sides that meet it is about 5 seconds and never over 11, which is a way round she can weigh. For facing sides and for
opposite corners the roadblocks in the streets between the gaps can make it 40 seconds and more.

**So: the middles of two sides that meet.** Besides the table:

- It keeps the paths of the picture the player liked ("the small park in front of home makes so much more sense", inbox
  #2388 in jolly-otter).
- The park gets a front, with both gaps near one corner, and a back.
- Each such park has one path running up the screen and one running across, so the bench beside a north-south path
  (dappled-gecko) has its place in every one. With facing sides half the parks have no such path.

**What corners still have in their favor**, and why the player decides:

- They keep the player's rule to the letter: "a street adjacent to a park is not on a route" (inbox #1950 in
  lilac-koala). Middles need an exception of half a street.
- They leave the roadblocks almost alone. Under today's rules, opposite corners lose 9 of 222 park days and facing
  middles 64 (Fable's `zz_hedged_parks.out.txt`). Keeping the stretch clear brings middles to 0 of 607, and touches a
  roadblock on 472 of those 607 days.

## 2. Which places

I take over Fable's rule: every one-block park but day 1's and the swing's.

- **Day 2's park has a hedge.** 174 of 200 cities then have one, against 86. My reason for leaving it out was only that
  it is a taught walk.
- **No woods.** The player spoke of parks. I had added woods only to reach enough cities, and day 2's park does that
  better.
- **No upper limit.** Only 17 of 200 cities have three or more.
- **One condition to add:** at day 2's park the gaps are chosen so that the corner her drawn line ends at lies on a side
  with a gap. If they are only rolled, the line can end at the back corner, about 17 tiles from a gap. Not measured.

Fable is also right that no generated city has a park in front of her home. My plan speaks of one.

## 3. Does a closed side or corner read as "go round"?

**Not by the picture alone, in either plan.** A screen reaches 10 tiles to each side of her and 5 to 6 up and down. From
the middle of a crossing beside a block of 10:

- **Middles:** the gap of a side running across is in view, 7 to 9 tiles off. The gap of a side running up the screen is
  not, until she has walked two or three tiles.
- **Corners:** an open corner is in view whole. From a closed one the next gaps are not.
- **The back corner of a park whose gaps are on two sides that meet** shows two closed sides and no gap. It is the worst
  place, and no planned route ends there, since a route starts at a corner of a side with a gap.

So I take over Fable's thought with the arrow ("The way in is around the corner"), as the player asks of every thought
that names a way (inbox #2393 in jolly-otter). My "no hint, the picture must say it" was wrong. The picture is judged on
a phone for one thing: that the hedge looks like a wall. That it means "go round" is the thought's work.

## 4. No route through a park (rosy-swan)

**Agreed: it goes first, and waits for nothing.** I had put it second, for a file both steps write; that is no reason to
hold a wish of the player's. The last resort it removes was used 0 times in 24 cities with blocks of 8 and 0 times in 16
with blocks of 10 (h1, h2), so no city needs the generator changed for it. Fable gives the stronger reason for the
order: the route search does not see the hedge, so it must never plan across a lawn.

## 5. What is built before the bigger city

| When | What |
|---|---|
| now | rosy-swan; the picture |
| after the player's answer, on today's city, with no hedge in any generated city | the edge of a calm area says where a route ends; the hedge in a test city; the route led to the gap with both gaps kept clear; what stands inside the park; the thought, after feathery-sparrow |
| with the bigger city | the hedge's art; the switch, with every count run again |

I take back my "`WaysIn` can be built now": where a route ends depends on the answer.

## 6. Also taken over from Fable

- The hedge is a full tile thick, not 20 px. Mine left 12 px of lawn that she could stand on and every planner took for
  blocked.
- `free_ground()`, the ground inside the hedge, asked by whatever is stood in a park. I had each reader widen its own
  margin.
- Roadblocks keep clear of both gaps even on a day when only one route comes. I had no such rule.
- The questions go onto `CalmEdge`. A second object beside it, as in my plan, splits one answer in two.

## 7. Wrong or weak in Fable's plan

- **Facing sides or meeting sides, rolled.** The plan calls both fine because both keep the guarantees. Its main reason
  for the hedge, walking round the block to the other gap, costs about twice as much with facing sides and up to 125
  tiles (the table above).
- **`ways_in()` is empty for an open park, and there is `is_hedged()`.** Every reader then has to ask which kind of park
  it has. An open park should answer with its whole edge as one way in, a courtyard with its archway, and `is_hedged()`
  goes.
- **Step 6, the fence at the gaps, is hardly a step.** `ParkClosure` already fences only where she can stand on both sides
  of the edge, and that question sees the hedge. It is a test in step 3.
- **Three questions to the player are too many.** Day 2 is built on the pick, as the plan itself says, so it is told and
  not asked (inbox #1831 in dotted-raven). The first two need the same picture and are one question.

## 8. Open between us

1. **Always two sides that meet (mine), or rolled (Fable's).** The table is my whole case. Against it: all hedged parks
   are then of one kind, turned four ways.

Neither of us has measured a chase into such a park, or the dangers inside a used one.

## 9. The one question only the player can answer

**Gaps in the middle of two sides, gaps at two corners, or no blocking hedges?** It blocks everything but rosy-swan and
the picture, because the pick makes an exception to their own rule on routes beside a park.

- **The picture:** one park of 10 tiles at the game's size, drawn both ways, with her on the sidewalk and the curb's tint
  where her route ends; for each, the view from the corner her route comes to and from a corner with no gap. It is made
  from the arranged picture's script, with no game code.
- **Middles of two sides that meet** (my pick): the paths they liked, and a way round of about 5 seconds. Cost: the route
  runs half a street along the hedge.
- **Two opposite corners:** their rule stands as written. Cost: other paths than in the picture, and a way round that is
  often 10 seconds and at worst 50.
- **None:** the parks stay open, and the new city's parks are drawn without a hedge.
