# Day 1: the straight way to the park shut, and what an arrow points into · 2026-12-29

**Why.** The entry teal-badger asks that day 1's straight way to the park be shut in the player's sight, and that nothing opens where an arrow points. These show what
stands there now and how often an arrow pointed into an opening before and does now. The record teal-badger-feathery-raven
(`docs/decisions/2026-12-28-teal-badger-feathery-raven.md`) sums them.

**Where.** New: the game in Rust at commit cf3e3fa6723aed826e84131a1e9b1fa00c12b364, `refs/pull/PRNUMBER/head`. Before: `main` at commit
a1878172d92b2a3e06c1be4f779c2a168b38a295.

- `first-corner-up.webp`, city 4, whose park lies up the screen: the water main as she comes to the corner. `first-corner-down.webp`, city 3, whose park lies down it: the
  same once she has crossed her street. `first-corner-tree.webp`, city 1: a tree of the street felled across it.
- `last-corner.webp`, city 3: the arrow to the park as it comes into view, and a thing on each sidewalk of the street that goes on along the park.
- `map-before-and-new.webp`: day 1 of city 3 from above.
- `arrows-before.txt.gz`, `arrows-new.txt.gz`: cities 1 to 100, what each thought's arrow points into, and in which cities.
- `turn-new.txt.gz`: when the turn bubble comes in cities 1 to 100, in the form of `docs/evidence/round-newt-the-turn-bubble-in-time-2026-12-29/`.

**How.** The pictures: `tools/game.sh shot OUT.webp SECONDS --seed N --day 1 --invincible --no-save --parent mother --walk WALK` with 2.2 and `2.2e` for city 4, 3.6 and
`2.2e1.4s` for cities 3 and 1, and 2.4, `at=4504,5500` and `2.4s` for the last corner. The arrows:
`OLD_SWEEPS=all cargo test --release -p the-game --test real_days nothing_opens_where_an_arrow_points -- --nocapture`, the test put into the earlier tree for "before". The turn: `probe.rs` of round-newt's folder. The map:
`main.rs` and `map.py` of `docs/evidence/teal-badger-plans-2026-12-29/`, two of its panels side by side.

**Limits.** What stands is read at dawn. The walkers are simple ones: an arrow that comes only to somebody who strays elsewhere is not counted. The test was made stricter
after "before" was counted (a dead end counts as a street), so its few lines named `Other` there are places it had no name for. For the last corner she is put down on the last street and walks from there. A headless Chrome that draws by
software took the pictures.

**Footprint:** 9 files.
