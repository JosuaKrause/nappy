# round-newt: the turn bubble on day 1, before and new · 2026-12-29

**What it shows:** when her thought "Both sidewalks are blocked. I'll turn here." comes on day 1 of the game in Rust.

- `before.clip.webp` and `new.clip.webp`: one walk on both versions, city 3, on the lower sidewalk, to which the truck sends her. She walks straight on and is stopped by
  the dumpster past the crossing street. Before, no thought comes until she stands against it, and then it is the one to turn back. New, the thought to turn comes as she
  steps off the near curb. Both run at the game's own pace, 12 pictures a second for 3 seconds.
- `before.txt.gz` and `new.txt.gz`: cities 1 to 100, a line for each walk and for each arrow; `door.txt.gz`: the arrow on her doorstep. Summed in the record
  round-newt (`docs/decisions/2026-12-29-round-newt.md`).
- `probe.rs`: the program that walked them, kept so that the numbers can be counted again once the day's streets are shut otherwise.

**Its limits:** the walker is a simple one: it holds a key, crosses where the thought tells it to and goes straight on. It cannot be hurt. What lies the arrow's way is read
from what stands at dawn, so nothing that comes later in the day is in it. A headless Chrome that draws by software took the clips. They say when the
bubble comes, not how it feels in play.

**How:** the new version is this pull request's (commit f7e11a2b531356348d9455e21e21883a10cc0c99), the one before is `main` at
99ceb681842435d0530536d68d77d7d4d4256291, of which `turn_here.rs` alone was put in the other's place. The clips:
`tools/game.sh burst --from 8.9 --rate 12 FOLDER 3 --seed 3 --day 1 --invincible --no-save --walk 3.9e1.75s9e` at 1280 by 720, each picture halved to the game's own 640 by 360, then `tools/clip.sh --crop 40,0,560,330`. The probe is put into
`game/crates/the-game/tests/zz_turn/main.rs` beside a copy of `tests/real_days/rig.rs` and run with `DAY_ONE_SEEDS=1,2,3` and `DAY_ONE_OUT=FILE` as the test `turn`
(with `DOOR=1` the doorstep and the straight way alone).
