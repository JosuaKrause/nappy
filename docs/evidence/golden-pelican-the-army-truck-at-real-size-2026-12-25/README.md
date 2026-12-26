# The army truck at its real size

For golden-pelican, the army truck's part (the record golden-pelican-silky-goose).

**Claim.** The army truck at its real size, recorded from the running game: day 13's three pass her on the main road among the crowd's cars and people, one that is sent ahead of her that day passes her on a street running across, by day and at dusk, and one passes her in the escape.
**Limits.** One city each, nothing staged but where the column is made and where she walks; the day is not ended by the noise (`--invincible`). The meters, the touch controls and the developer's text are hidden.

| File | What it is |
|---|---|
| `three-pass-her-up-the-street.clip.webp` | Day 13's column, up the screen, she on the sidewalk across |
| `three-pass-her-up-the-street.json` | Its scene, played with `--recipe FILE --recipe-mode scripted --no-save --no-telemetry --invincible` |
| `on-a-street-across.clip.webp` | Day 13, a street running across the screen: the truck the director sends ahead of her comes down the lane beside her, she on the crosswalk of the junction before it |
| `on-a-street-across.json` | Its scene, played as the one above |
| `on-a-street-across-at-dusk.webp` | The same scene at dusk, its picture 190, with `fraction = 0.12` as the first line of `City.set_daylight()` |
| `in-the-escape.clip.webp` | A truck the escape sends up the road toward her: `--start-escape city --seed 4242 --route bridge --no-save --no-title --no-telemetry --invincible` |

The clips were made under `--fixed-fps 60 --write-movie`, every third picture shown for 50 ms, which is the game's own pace, and cut with the fire truck's `cut.py` (`docs/evidence/golden-pelican-the-fire-truck-at-real-size-2026-12-24/`): `--from 80 --to 290 --box 560 60 1080 690 --quality 60`, and `--from 340 --to 515 --box 260 0 900 720 --quality 60`. Of that folder's `for-the-recording.patch` only the parts that hide the meters, the controls and the developer's text were on. Made at commit c15df82785c84c911628bc87ac01998ec283acf3 of the branch of the army truck at its real size.

The two pictures of the street across were made at commit 63e25da35b2b2ce7bb46e33dbb25864c9e750dc4 of the same branch, the clip cut with `--from 132 --to 288 --box 0 170 1040 570 --quality 50`. No vehicle, tree or thing in them still has its old picture.
