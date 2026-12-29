# round-newt — The turn bubble comes as she crosses, before she is stopped · 2026-12-29

**What the player gets** in the game in Rust: on day 1 the thought "Both sidewalks are blocked. I'll turn here." goes up as she steps off
the near curb of the crossing street, about a second and a half before she would walk into what blocks her. Before, it waited for the far
corner, and on the sidewalk the truck sends her to it mostly never came. What the bubble shows is as it was approved (#3094).
Clips of both and the numbers: `docs/evidence/round-newt-the-turn-bubble-in-time-2026-12-29/`.

**The player's words:** "in the tutorial right now the turn bubble doesn't show up on time. it should show up roughly when you cross the
street to the blocked side so the player doesn't actually have to touch the blocking street segment. if the blockage was further in then
the bubble showing up late would make more sense since it would only show up if you actually went that wrong way" (inbox #3062 in
amber-hedgehog). It replaces the far corner of sandy-quail-tidy-lark (the turn has its reason), which rested on inbox #2688 in
azure-sparrow. "a late warning is better than a confusing or incorrect warning" (inbox #2593 in tiny-pelican) holds on: it is said only
when she can see that both sidewalks are blocked.

## The rule

Once a walk, on the way out, off the near curb of the crossing street where the route turns while she still heads straight on, or on either
corner past it (`game/crates/hints/src/watchers/turn_here.rs`):

- half of what blocks her own sidewalk is in the picture, and any of what blocks the other;
- the barriers of a shut street count as what blocks it, and so does a thing that stands farther in, once it is in the picture;
- not while she already heads the way the route takes, not after the turn, not on the way home.

**Why it was late and mostly missing:** it asked for half of both blocks. The game's picture is 640 by 360 px of the city on every screen,
a phone held upright included, where it is turned. From the lower sidewalk that holds half of the lower block and a strip of the upper
one. The bubble's own tests asked with a picture of 1,200 by 1,200 px and did not see it; they ask with the game's own now.

## Measured

A walker that goes straight on, in cities 1 to 100, before and new. "The sent side" is the sidewalk the truck sends her to.

| | before | new |
|---|---|---|
| it comes, on the sent side | 20 of 100 | **100 of 100** |
| it comes, back on her own side | 90 of 100 | **100 of 100** |
| of these the 7 cities whose street is shut by barriers | 0 of 7, either side | **7 of 7**, either side |
| how long before she is stopped, in the middle | 0.6 s | **1.6 s** |
| the shortest and the longest | 0.6 and 1.0 s | 1.4 and 2.4 s |
| it comes to one who turns by herself on the near sidewalk | never | never |

With the two lower corners of the picture under the joystick it comes in as many cities. In none of the hundred is the way straight on open.
In 3 of them (46, 53 and 99) the scaffolding on the upper sidewalk stands past the middle of the street. The first build looked only
as far as that and stayed silent there, as the old game does; now it comes there too.

## Where the arrows of day 1 point

The player, of the whole of day 1: a place that shows a new direction must have no opening in that direction, since somebody may simply go
the arrow's way; it is shut softly, and from house to house only on the inner side of the way's bend, where the straight way to the park is
(inbox #3111 in breezy-llama). So what lies the arrow's way within two streets was looked at from
where she stands as each arrow comes up, a tile to each side included.

**The turn's own arrow leads into the street that is meant and nothing else, in all 100 cities and from either sidewalk.** Who follows it
within about the first second stands on the crossing street's road, and the thought about the crosswalk comes after it: in 197 of 200 walks
who turned at once, and in the review's 43 other cities in 170 of 172 who turned after 0.5 or 0.8 seconds, in none of 86 after 1.2. The
turn's sign then stands for about a third of a second. Who goes on for longer first is on the far sidewalk. No moment on the way across
avoids that.

The openings that are left are teal-badger's (the straight way shut) to shut. "First corner" is the junction at the end of her street,
"last corner" the one at the park.

| Arrow | Where it points into a side street | Side of the bend | Cities |
|---|---|---|---|
| to the other sidewalk, before the truck | first corner, **open** | inner | 25: 1, 12, 16, 18, 21, 23, 32, 38, 45, 49, 50, 54, 56, 61, 63, 65, 67, 70, 76, 78, 81, 83, 87, 90, 98 |
| the same | first corner, a thing on each sidewalk, the road open | inner | 20: 3, 5, 7, 10, 14, 27, 34, 36, 41, 43, 47, 52, 58, 72, 74, 85, 89, 92, 96, 100 |
| the same | first corner, shut from house to house | inner | 6: 9, 25, 29, 30, 69, 94 |
| the same | first corner, **open** | outer | 48: 2, 4, 6, 8, 11, 13, 15, 17, 19, 20, 22, 24, 26, 28, 31, 35, 37, 39, 40, 42, 44, 46, 48, 51, 53, 55, 57, 59, 60, 62, 64, 66, 68, 71, 73, 75, 77, 79, 80, 82, 84, 86, 88, 91, 93, 95, 97, 99 |
| to the park, as it comes into view | last corner, straight on past it, **open** | outer | all 100 |
| back to the way, for one who went straight at the park | first corner, over her own street into the street away from the park, **open** | outer | 93: all but 16, 18, 23, 45, 54, 67, 74 |
| the same where she has walked into a block there | the same street, **open** | outer | 60 |

The arrow away from the shouting man points at a house or into a street with a thing on each sidewalk. The arrow of the thought on her
doorstep, for one who stands there for 8 seconds, points along her own street, where the truck stands. **Not measured:** the arrows that
come to somebody who strays elsewhere than straight at the park.

## Against the old game

This is the first change to how the new game plays that the old one does not get. One recorded walk holds it: `turn` of the large set of
`game/recordings/hints/`, whose bubble comes at step 334 now. `SAID_OTHERWISE` in `game/crates/hints/tests/old_game/main.rs` names it with that
step; until then it is equal to the bit, and what follows in it is not compared.

## Picks, open to the player's overturn

- The bubble comes at the near curb and not in the middle of the crossing. From the curb she has a second and a half, and one who turns within the first second is on
  the road; from the middle she would have one second, and be on the road for half a second. A first-time player reads before they turn.
- It comes when any of the other side's block is in the picture (question 3 of the plan for day 1).
- On a far corner it is asked whichever way she heads but the route's, as before.
