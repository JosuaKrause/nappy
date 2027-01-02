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
- **A queued car in her picture may stand nearer to the one ahead than the gap** until that one drives on.

## The recordings of the old game it moves

The faults were in both games, so the new one now differs from the recordings on most days. `game/recordings/whole-days/differs.tsv` names each walk, what differs in it, from which step and in how many; the small walks and the sittings have the same in their own lists. I looked at the first thing of each kind that differs in each of the 57 whole days. It is always one of three:

- **A mouse that waits at its wall**, often from the first step of the day, since one is about on most days. After it: who makes room for it, and what the log says of it.
- **The gap of a queue** with a car in the middle of a turn, mostly half a px to 30 px.
- **Somebody who is still there as he leaves**, on six walks: two mothers, two dogs, a robber and a cat.

Where she and the camera are and all that is planned and shut is the same as before on every walk; the mark over her head comes at another moment on two days, and the baby hears other things on one morning. **What this costs:** the events of a day with a mouse are no longer held to the bit by the recordings, only how many steps differ.

## What no walk asks

The escape, what comes after a day's first 100 seconds, other ways of walking, and a picture that a phone fetches too late: the entry pebbly-lark (the walks that look for what comes and goes reach the escape and a day's later minutes).
