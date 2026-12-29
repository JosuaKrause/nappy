# leafy-chipmunk: the street signs in the running game in Rust · 2026-12-29

**What it shows:** the approved street signs in the thought bubbles and at the screen's edge of the game in Rust, at the size a phone
390 CSS px high shows them, one pixel to a CSS px (the clip: two).

- `over-her.webp`: six bubbles over her head. From the left and the top: a shouting man, cross the street; a blocked sidewalk, cross
  the street; the wrong way, go back to the park; a loud market stall, keep away; the baby sleeps, go home; a shut street, turn back.
- `beside-her.webp`: after a long walk down the screen the camera leads so far that a cloud has no room over her. It has slid down beside her.
- `beside-and-back.clip.webp`: she walks down the screen and turns off to the right. The cloud goes down beside her and back over her head, on one side, while the
  thought in it changes: the wrong way, then the shut street. At the game's own pace, 12 pictures a second.
- `more-things.webp`: a dog on a lead, children, a street musician, a leaf blower, pigeons, a car crash, the gatehouse she may walk through, the chalk mark.
- `loud-vans.webp`: the ice cream van and the police van of the night raid, whose sign is not chosen yet: the small cloud they had before.
- `edge-badges.webp`: the badge at the screen's edge for a robber and for a fire truck from above and from the right, and three at once: a fire truck, a cyclist, a
  convoy. The last two have no pictogram yet and keep the game's picture.
- `fire-truck-comes.clip.webp`: the yellow sign flashing over a steady badge, two whole flashes at the game's own pace.

**Its limits:** a headless Chrome that draws by software, one city (seed 4242); she is put near each place by the address and cannot be hurt. In `more-things.webp` (but for the
chalk mark) and in the badges' pictures the thing was sent to her by a word of the address that a build of its own had, so they show how it
looks and not that a day sends it there. The bubble of the turn, the shut street's sign beside the arrow of a turn, was not reached: in this city the street of day 1 is shut
in another way. They say how a sign looks and where it stands, not how it feels in play.

**How:** the page of commit 2c5c38d9e84d3a90ac84c8190648fabbfdc541c0 (`refs/pull/3094/head`), built by `tools/game.sh page` and
walked by `game/crates/the-game/page/look.mjs --size 844x390 --touch --bare --game-time` with a picture as each thought goes up. Four pictures of
`over-her.webp` are of the commit before, whose clouds over her head stand in the same place and look the same. For the clip the page's clock ran slower, so that no step of the
game was missed; each picture is shown as long as the game's steps it stands for, 30 to a second. The black at a picture's two ends is cut off.
`beside-and-back.clip.webp` is of the page of commit bceb32b8f2dfb949ed8d4869cd1d81e29dae19c4, on which the way back over her head is as slow as the way down: the same program with
`--walk ArrowDown:2000,ArrowRight:1600 --burst FOLDER --rate 12 --from 800`, and `tools/clip.sh --crop 230,0,440,250`. The clouds of the other pictures stand where they stood.
Each address is `seed=4242&no-title=1&controls=joystick&invincible=1` and:

| Picture | Address | Keys |
|---|---|---|
| shouting man | `day=1` | stands |
| blocked sidewalk | `day=1&at=3304,3765` | left |
| the wrong way | `day=1` | left 3 s, right |
| market stall | `day=2&at=1530,1266` | right |
| the baby sleeps | `day=2&at=1515,1870&meters=99,0` | right |
| shut street | `day=5&at=3079,3966` | left |
| beside her, both | `day=4&at=6345,4500` | down |
| beside her and back | `day=1&at=2768,2514` | down 2 s, right 1.6 s |
| the things sent to her | `day=5&at=3504,3765`, the thing 420 to 560 px to her left | left |
| chalk mark | `day=6&at=3440,3722` | down |
| ice cream van | `day=2&at=1830,2550` | right |
| police van | `day=10&at=4538,5178` | left |
| badges, clip | `day=5` and `day=8`, `at=3304,3765`, the thing 900 px away | stands |
