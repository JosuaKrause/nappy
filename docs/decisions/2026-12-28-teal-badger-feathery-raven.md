# teal-badger-feathery-raven — The straight way is shut at the first corner, and nothing opens where an arrow points · 2026-12-29

**What the player gets** on day 1 of the game in Rust: whoever walks straight at the park they were shown finds the way shut from house to house, in their
sight before they turn in. And whoever goes the way an arrow points gets into no street but the one it means.

**The player's words:** "the direct path to the shown park needs to be hard blocked off (crane/water break/tree/etc)" · "so we need to hard block off that
path so they can't even try" · "paths to other parks should come off the tutorial path only where it is safe / not confusing to a first time player."
(inbox #3053 in mossy-elk) · "in the tutorial any location that indicates a new direction must not have an opening in that direction" · "those can be soft
closures like construction / vans etc. only the concave closures must be full closures so players don't walk on the street" · "yes that's what I mean by
concave" (inbox #3111 in breezy-llama).

## What stands there

`docs/CITY.md`, "Sealing the tree", has it in full. The corners in the order she comes to them:

| Where | What |
|---|---|
| first corner, inner side: the straight way to the park | shut from house to house: a tree of the street's own felled across it, else the burst water main |
| first corner, outer side: the street away from the park | a thing on each sidewalk, the road open; the ways to other parks leave by it |
| where the second van stands, inner side | shut from house to house, as the first |
| last corner, straight on along the park | a thing on each sidewalk, past the cell where her way ends |

They are data beside day 1's lessons. The laid walk carries each only where another park is still reached with it. No other way of the day uses the three streets
of the straight way. **Days 2 to 14 have none of it.**

Pictures of the corners, the map before and new, and the lines of each count: `docs/evidence/teal-badger-the-straight-way-shut-2026-12-29/`.

## Counted

An arrow counts as pointing at an opening where somebody who at once walks that way, from where the thought comes or a tile to either side, gets into a street
or an alley that is not the way meant. "Before" is `main` at a1878172d92b2a3e06c1be4f779c2a168b38a295. Cities 1 to 100.

| Arrow | Where it points into a side street | Side of the bend | Cities open before | New |
|---|---|---|---|---|
| to the other sidewalk, before the truck | first corner | inner | 45: 25 open, 20 with the road open between two things | **0** |
| the same | first corner | outer | 48 | **0** |
| to the other sidewalk, at the second van, for one who keeps to the sidewalk she comes by | where the van stands | inner | 100, the road open between two things | **0** |
| to the park, as it comes into view | last corner, straight on | outer | 100 | **0** |
| back to the way, for one who went straight at the park | first corner, the street away from it | outer | 93 | **0** |
| the same where she has walked into a block there | the same | outer | 56 | **0** |

The alleys an arrow points into, in 16 cities, were shut before and are.

- **One arrow the table of round-newt did not have:** the second van's, to the other sidewalk, for somebody who keeps to the sidewalk she comes by. It points into
  the street that leads over to the straight way, which had a thing on each sidewalk and the road open. It is on the inner side, so it is shut from house
  to house now.
- **Not counted as an opening:** in 3 cities (34, 38, 70) the arrow back, for somebody who has walked into the block, points along her own street past her door. What stands
  there is the block behind her, the entry's next item.
- **The straight way is shut in all of cities 1 to 1000**, by the water main in nine of ten. It starts 39 px from the corner, a tree 24 to 120 px.
- **On the outer side one city in a thousand is left open**, 457: a street tree stands in the middle of the sidewalk and leaves no room on either side of it.
- **The turn bubble**, measured again since the day's draws moved: it comes in 100 of 100 cities on either sidewalk, 1.6 seconds before she is stopped in the middle, 1.1 at the
  least and 2.4 at the most.
- **Another park is reached in all 1000**, 5 to 10 of them.

## Which recordings moved

What is drawn for day 1 after these blocks lands elsewhere all over the city, so day 1 is the old game's no more. Each is left out by its name:

- `steps/small/day-01`, and `4242-day-01`, `11-day-01` and `run-day-01` of the whole days: gone.
- Of the sittings, which are played from the title on, seven begin on day 1. Their screens, the clock, what is saved and counted are held as before; who is out and what
  stands there is not, on that day.
- The plan of day 1 of city 1000 (`day-plan-1000-1`): the test of whole mornings begins with day 2.
- The recorded walks and trees of `routes` are held with the walk laid as the old game laid it, with nothing more shut, so none of them moved.

`game/crates/the-game/tests/real_days/where_arrows_point.rs` holds day 1's rules in their place.

**The meter on the main road** (`game/crates/the-game/tests/her_days/balance.rs`) was held on day 1 of city 4242 to a quarter of what a silent street gives in a minute. It was 1.3 there and is 10.0, of
25. In cities 1 to 24 it was 1.3 to 10.3 before and is 1.3 to 14.3, and she settles in none, so the old bound was one city's. It is 0.6 of it now, which holds in all.

**Days 2 to 14 are the same to the last plan and tile.** Planned by the game before and by this one: 265 dawns, the recorded ones of
the large set, are equal; the 21 first days beside them all differ.

## Tried and not kept

- **The road of the outer street kept for the walk as every other street's near half:** then other ways left by it in 2 of 100 cities, and else behind her, where the next item puts a
  block. With the road let out they leave by it in 95.
- **Its sidewalks free again right past the middle:** a street tree near the corner then left no room for a thing in 27 of 1000 cities. They are kept one cell longer.
- **A water main only where no lamp stands in it:** in 9 of 100 cities none fitted near the corner where the second van stands. It may stand round a lamp there.

## Picks, open to the player's overturn

- **The water main nearly everywhere**, with a tree where one stands. It is the plan's pick, which the player saw.
- **It stands as near the corner as it has room**, before a house's door too. Elsewhere it avoids a door.
- **The street over to the straight way is shut from house to house too**, so a first-time player may see two or three water mains on one day.
- **Other ways may still leave behind her** where that is shorter, until the block behind her stands.
