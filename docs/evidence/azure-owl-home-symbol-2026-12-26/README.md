# The walk home's thought: a symbol for home and the arrow home

Claim: once the baby sleeps, the cloud over her holds a small house, a symbol for home, with a blue arrow of the way
home from where she stands: slim where home lies ahead, turned round while it lies behind the way she faces, and slim
again once she has turned to it. Limits: two walks along one street of day 9 (seed 7) and one still of another city
(seed 1), each reached with a seeded meter and with `--invincible`, not a played day; the three tries of the symbol are
composed from their own renders at the cloud's own measures and are no pictures of the game.

Source revisions, on the branch of the pull request that adds this folder (`refs/pull/N/head` of it):
`48fcab1a86ac99f1ccd335f7959897e2c64c0b97` for `home-lies-ahead.clip.webp` and the three tries, and
`3bc16d8199de2c2215585a477431c33460b118bb` for `home-lies-behind.clip.webp` and `on-a-phone.webp`.

- `home-symbol-three-tries.webp`: A, the flat house that is built (`art/ui/hint_home.svg`), B, an outlined one
  (`outlined.svg`), and C, a colored one (`colored.svg`), each with the arrow to the right, to the left, up and turned
  round, at the size of a 1280 by 720 screen and at that of a phone 390 high. The picture is doubled. Compare how fast
  each reads as *home* at the small size.
- `home-lies-ahead.clip.webp`: she walks left, the baby falls asleep, and the slim arrow points on along the street.

      tools/record.sh --out home-ahead.mp4 -- --spawn zone --seed 7 --day 9 --meters 96 0 --invincible --walk 8e16w --after 15
      cut.py home-ahead.mp4 home-lies-ahead.clip.webp --from 9.0 --for 4.7 --crop 380,120,680,320 --quality 72

- `home-lies-behind.clip.webp`: she walks right, the baby falls asleep, the turn-around arrow points back to the left,
  she turns, and the arrow is the slim one while she walks that way.

      tools/record.sh --out home-behind.mp4 -- --spawn zone --seed 7 --day 9 --meters 96 0 --invincible --walk 4w7e8w --after 16
      cut.py home-behind.mp4 home-lies-behind.clip.webp --from 9.0 --for 4.9 --crop 240,120,680,320 --quality 72

- `on-a-phone.webp`: a screen 693 by 390, cropped to 350 by 308 px (from 200,82) round her and her words, doubled:

      RESOLUTION=844x390 tools/shot.sh phone.webp 11 --spawn zone --seed 1 --day 9 --meters 96 0 --invincible --touch --player-view --walk 8e16w

- `cut.py`: cuts a clip out of a recording. `tools/record.sh` writes 60 pictures for every second of the game and every
  third one is shown for 50 ms, so a second of a clip is a second of the game. Measured in
  `home-lies-behind.clip.webp`, the ground passes her at 248 screen px a second while she walks, which is the game's
  124.2 px a second at the camera's zoom of 2.
