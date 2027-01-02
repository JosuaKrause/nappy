# Day 1: the block behind her

A plan for what is left of teal-badger (the direct way to the shown park is blocked), in the game in Rust. The straight way is shut at the first corner, and nothing
opens where an arrow points (the record teal-badger-feathery-raven, which says what stands at each corner).

**The picks in it are ours, not the player's,** and open to their overturn. They have seen them and named nothing against them, which is no yes.

**Names used here.** *First corner*: the junction at the end of her own street, where the shown way goes straight on. *Behind her*: her own street from her door to its other end.

## The player's words

- "there should be a softblock behind the player at the start so they don't immediately turn around" · "paths to other parks should come off the tutorial path only where it is
  safe / not confusing to a first time player" (inbox #3053 in mossy-elk)
- "seal off the tutorial route except for the first block (so other routes can be placed)" and "doesn't have to be a full hard seal -- street can be open -- just both
  sidewalks need to be blocked" (inbox #1253 in gentle-owl)

## How it should be

- **Between her door and the other end of her street** stands scaffolding on her sidewalk and a dumpster across from it, the road free. By their sizes they fit (103 and 154 px, in 160);
  this has not been laid in the game yet.
- **The ways to other parks leave at the first corner**, on the side away from the park, along the road between the things on its sidewalks. They can already, and do in 95 of 100
  cities; some of the day's ways still leave behind her.
- **A way always stays:** the block is put down only where another park is still reached with it. In 1 of cities 1 to 100, and in 13 of 1 to 1000, nobody gets through the street away from the park; there it is
  left out and the other ways leave behind her, as today. No city is drawn again for it. The rule is asked as those of the corners are, as the walk is laid.
- **An arrow points there too**, in 3 of 100 cities (34, 38, 70): the one back, for somebody who has walked into the block at the first corner. `BehindHer` in
  `game/crates/the-game/tests/real_days/where_arrows_point.rs` counts it and holds it to nothing until the block stands.
- **Day 1 only.** Its lessons' layout in `rows` says what is shut, the laid walk in `routes` carries it and `seals` puts it down, beside what stands at the corners.

`docs/CITY.md`, `docs/MECHANICS.md` and `docs/EVENTS.md` say what then stands. The turn bubble is measured once more afterwards, since the day's draws have moved.

**The pick a player is most likely to want otherwise** is where the ways to other parks leave: at the first corner, along the road, which leaves one road open beside a first-time player. The other
choice is behind her; then no soft block can stand there.
