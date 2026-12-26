# The walk home's thought: a symbol for home and the arrow home

Claim: once the baby sleeps, the cloud over her holds a small house, a symbol for home, with a blue arrow of the way
home from where she stands, slim where home lies ahead and turned round where it lies behind the way she walks. Limits:
two walks along one street of day 9, reached with a seeded meter and with `--invincible`, not a played day; the three
tries of the symbol are composed from their own renders at the cloud's own measures and are no pictures of the game.

Source revision: 48fcab1a86ac99f1ccd335f7959897e2c64c0b97, on the branch of the pull request that adds this folder
(`refs/pull/N/head` of it).

- `home-symbol-three-tries.webp`: A, the flat house that is built (`art/ui/hint_home.svg`), B, an outlined one
  (`outlined.svg`), and C, a colored one (`colored.svg`), each with the arrow to the right, to the left, up and turned
  round, at the size of a 1280 by 720 screen and at that of a phone 390 high. The picture is doubled. Compare how fast
  each reads as *home* at the small size.
- `home-lies-ahead.clip.webp`: she walks left, the baby falls asleep, and the slim arrow points on along the street.

      tools/record.sh --out home-ahead.mp4 -- --spawn zone --seed 7 --day 9 --meters 96 0 --invincible --walk 8e16w --after 15
      cut.py home-ahead.mp4 home-lies-ahead.clip.webp --from 9.0 --for 4.7 --crop 380,120,680,320 --quality 72

- `home-lies-behind.clip.webp`: she walks right, the baby falls asleep, the arrow turns back to the left, and she turns
  and walks that way.

      tools/record.sh --out home-behind.mp4 -- --spawn zone --seed 7 --day 9 --meters 96 0 --invincible --walk 4w7e8w --after 16
      cut.py home-behind.mp4 home-lies-behind.clip.webp --from 9.0 --for 4.9 --crop 240,120,680,320 --quality 72

- `on-a-phone.webp`: the first walk on a screen 693 by 390, cropped to 295 by 270 px round her and her words, doubled:

      RESOLUTION=844x390 tools/shot.sh phone.webp 11 --spawn zone --seed 7 --day 9 --meters 96 0 --invincible --touch --walk 8e16w

- `cut.py`: cuts a clip out of a recording. `tools/record.sh` writes 60 pictures for every second of the game and every
  third one is shown for 50 ms, so a second of a clip is a second of the game and she walks at the game's own pace.
