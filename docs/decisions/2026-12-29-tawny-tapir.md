# tawny-tapir — Nobody comes, goes or jumps before her eyes · 2027-01-02

**What the player gets:** whoever leaves (a dog or a robber who gave up, a cat, a mother who has chatted) goes on until they are out of her sight, a checkpoint's guard who gave up walks back to his hut and goes in at its door, and no mouse, garbage or queued car jumps in the picture.

**The player's words it meets:** "I don't want any pop in" · "just to be clear objects don't spawn "at the edge of the screen" they spawn *offscreen*" (olive-hedgehog #598). That nothing goes in her sight either is the assistant's reading, and the rule of `docs/EVENTS.md`, "Nothing vanishes while you are looking at it." The faults were found by the test of pull request #3075 and not reported by the player.

Clips of the dog and the guard, before and new: `docs/evidence/tawny-tapir-whoever-leaves-2027-01-02/`.

## How many were left

The same walk over 50 cities, all fourteen days of each, 100 seconds a day, asked at every step whether anything came, went or jumped in the picture:

| | before | now |
|---|---|---|
| somebody or something she should not see come, go or jump | 177 | 0 |
| of these: a guard of a checkpoint gone where he stands | 50 | 0 |
| a queued car pushed back, into the picture or out of it | 53 | 0 |
| a mouse put at the wall as it sets off | 31 | 0 |
| dogs, mothers, robbers, policemen, guardsmen, cats, mice, squirrels, a cyclist, a neighbor, the chase in the street, gone after six seconds | 40 | 0 |
| garbage that changed | 3 | 0 |
| a door, or nothing to see: right as it is | 67 | 82 |

Before is `main` as of #3124 and comes to 244 moments; the entry counted 241 three days earlier. What is right and stays, each named in the test:

- **A guard, a policeman or a guardsman steps out at his hut or his vehicle** ("Or guards that pursue her should spawn at the huts", 2026-09-24, in `docs/EVENTS.md`), and now goes back in there.
- **The neighbor goes in at a door or through a hut** (minty-hedgehog #449).
- **A passer-by is taken by the man who came for him**, who is beside him.
- A walker who steps aside at once for a cyclist or a charging dog (#884 in plaid-raven) moves less than the test's bound for a walker, 24 px.

## What was built

- **One end for whoever leaves: out of her sight**, however long it takes. No list of who is held to it, and no second way of leaving. The six seconds end a departure only while there is nobody to see it, behind the title or before she is out of her door.
- **Where somebody cannot get away.** One she walks after as fast as he goes stays as long as she follows. One that finds no way out stands where he is until she has gone. Neither costs her anything, catches her or stands in her way.
- **The checkpoint's guard** goes back the way he came, by the rule that a man let out of a van already has. Cut off from his hut, he walks off as anybody does.
- **A man a van or a patrol car let out** who is cut off from it walks off too, and the vehicle waits until he is out of her sight. Before, he got in from wherever he stood.
- **A mouse** waits at the wall where its dash begins.
- **Garbage** stays as it lies for what is sent at her and only passes. It still gives way to whoever stands there, and to a walk the day itself drew.
- **A queued car** is moved back only as far as she does not see it, and waits otherwise. Most of these pushes came from a fault in the gap: a lane took its last car's length the way that car was turned, so a car in the middle of a turn changed the gap of the whole queue. A car that lacks up to 4 px for braking a little late is still put right anywhere; it reads as slowing down.
- **The neighbor who comes out of a hut** comes out on his own line. He stepped 20 px aside in one step before; the walk over the fifty cities found it after the rest was mended.

## Set aside

- **Shortening the mouse's run** to begin where it waits: the run is laid from wall to wall, and the shorter one is less to see.
- **A list of who is held to her sight**, as cars and barrier guards were: one end for every departure needs none.
- **Only walking off, for the checkpoint's guard**: he still does where he is cut off from his hut.

## Choices left open to the player

- **The guard walks back in at his hut** rather than only walking off. A player understands that best, and the way back was there already.
- **He walks back at 100 px a second**, as the robber and every other guard who gave up.
- **A man who is sent at her and put down on a large heap of garbage runs off it** instead of the heap shrinking. He is out of her picture then.
- **A man cut off from his van walks off**, and the van stands there until he is out of her sight, rather than that he is gone from where he stands.
- **A queued car in her picture may stand nearer to the one ahead than the gap, and even inside it,** until that one drives on. Seen once in 80 walks of 90 seconds: two cars stood 10 px inside each other for 1.7 s (city 27, day 13, 81.9 s). The old rule pushed the one away after a step. **Where it comes from, and it is not mended here:** a car that had stood before a closed stretch of road wanted to turn round there, and another car stood in the lane back, where its half turn would end. After a short wait it turned round on the spot all the same, which is a car's last way out, and slid over into that lane. The wait is short on purpose, since a car that waits for one that stands itself locks the street; so a mend is a rule of its own and not a small one. It is queued as brisk-marten (a car that turns round before a closed street does not end inside another).

## The recordings of the old game it moves

The faults were in both games, so the new one now differs from the recordings on most days. `game/recordings/whole-days/differs.tsv` names each walk, what differs in it, from which step and in how many; the small walks and the sittings have the same in their own lists. There are five causes:

- **A mouse that waits at its wall**, often from the first step of the day, since one is about on most days. After it: who makes room for it, and what the log says of it.
- **The gap of a queue** with a car in the middle of a turn, mostly half a px to 30 px.
- **Somebody who is still there as he leaves**, on fourteen walks: a dog on seven, a robber on six, a mother on two, the neighbor on his way to work on two and a guard out of a van on one.
- **The neighbor who comes out of a hut on his own line**, up to 20 px from where the old game puts him: day 9 in both cities.
- **A truck of day 13's column** that drives on at the city's edge, where the old one turned on the spot (misty-gecko, day 13's trucks leave by the road and out of sight).

Where she and the camera are and all that is planned and shut is the same as before on every walk; the mark over her head comes at another moment on two days, and the baby hears other things on one morning.

**The mouse is left out of the events of these comparisons, by the name of its row, so that every other event of such a day is still held to the last bit** (`LEFT_OUT` in `game/recordings/whole-days/days.py`; the README beside it says so). With it in, the one line "events may differ from step 1 on" let any fault of any event pass on 37 of the 57 days. The small walks that every check plays are cut from the same recordings without it. What the mouse does is held by two tests of its own in `an-event`.

**What differs of a whole day's events is said by their row, and a line of `differs.tsv` holds one row**, with its first step and in how many steps (`events: robber_giving_chase`). With one line for all the events of a walk, the cause written beside it was read off the first step that differed, and another row behind it passed unnamed. A change planted in another row, inside the steps already let differ, is found.

**What is held less than before:** the ten sittings from the title on keep one number for all events of a picture, and nobody kept what it was made of, so the mouse cannot be taken out there. While a mouse waits at its wall, the test writes into that number the place where the old one stood, which its plan names, so eight of the ten hold every event in every picture. Two let the events differ in some pictures, and any fault of any event passes there: the walk by taps in 73 pictures from picture 148 on, where the mouse she comes by sets off later than the old one did, and the last night in 339, as before this change. A line of a whole day passes over any fault of its own row within its steps. The small walks keep a fingerprint of all events and hold the same ones, but the morning after a lost day lets them differ in up to 90 steps where it was 31, for the neighbor who is still there as he leaves.

## What no walk asks

The escape, what comes after a day's first 100 seconds, other ways of walking, and a picture that a phone fetches too late: the entry pebbly-lark (the walks that look for what comes and goes reach the escape and a day's later minutes).
