# The day's map and the debug view on the new game's page

Why: the new game in Rust has the old game's debug view (`docs/TELEMETRY.md`, "The debug view") on its page: the
number keys' layers, the readout and the map on `M`. These show that each is there and upright on a phone. They were
drawn by a browser without a graphics card, so they prove nothing about how fast it is.

- `across.webp`: day 5 on a wide window, `M` pressed after a walk to the main road, whose way is the yellow line.
- `upright.webp`: day 12 on a phone held upright with `?layers=map`; the game lies on its side there, and the map with
  it. A tap on the map takes it away.
- `layers.webp`: day 5 with all seven layers of `?layers=`, the readout and the graph of the pictures among them.

Where: commit 3413e09f42249d4a3b17561cd91c4ca78804e3ec, seed 4242.

How: `tools/game.sh page`, then `game/crates/the-game/page/look.mjs --browser <a Chromium>` with

- `--query "day=5&no-title&invincible" --size 1280x720 --walk "ArrowDown:20000,ArrowRight:100000,KeyM:900" --each across`
- `--query "day=12&no-title&layers=map" --touch --size 390x844 --ratio 2 --walk "Stand:1500" --each upright`
- `--query "day=5&no-title&layers=1,2,3,4,5,6,7&meters=30,20" --size 1280x720 --walk "ArrowDown:4000,ArrowRight:6000"
  --each layers`
