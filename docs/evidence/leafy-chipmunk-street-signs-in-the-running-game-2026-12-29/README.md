# leafy-chipmunk: the street signs in the running game in Rust · 2026-12-29

**What it shows:** the approved street signs in the thought bubbles of the game in Rust, at the size a phone 390 CSS px
high shows them, one pixel to a CSS px.

- `over-her.webp`: six bubbles over her head. From the left and the top: a shouting man, cross the street; a blocked sidewalk, cross
  the street; the wrong way, go back to the park; a loud market stall, keep away; the baby sleeps, go home; a shut street, turn back.
- `beside-her.webp`: after a long walk down the screen the camera leads so far that a cloud has no room over her. It has slid down beside her.

**Its limits:** stills from a headless Chrome that draws by software, of one city (seed 4242), day 1, 2, 4 and 5; she is put near each
place by the address and cannot be hurt. They say how a bubble looks and where it stands, not how it feels in play.

**How:** the page of commit 2c5c38d9e84d3a90ac84c8190648fabbfdc541c0 (`refs/pull/3094/head`), built by `tools/game.sh page` and
walked by `game/crates/the-game/page/look.mjs --size 844x390 --touch --bare --game-time` with a picture as each thought goes up; four of the first
sheet are of the commit before, whose clouds over her head stand in the same place and look the same. The black at the picture's two ends is cut off.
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
