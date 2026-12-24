# What stands in the middle of a park, with its beds, trash cans and lamps

**Claim.** A park has a fountain, a statue, a round bed or nothing in its middle, benches round it, and flower beds, trash cans and lamps beside its paths; the lamps are lit at dusk and the fountain runs.
**Limits.** Stills of four cities on day 4, main on the left and the change on the right, from the same command and the same city, so each pair is one park twice.

**Taken from.** Left: main at 6f12e9db4377d46fa378e4315d93255f8a1fe5b1. Right and the clip: this pull request at 4cf44aa39, with her way between two solid things her width and 4 px. The whole park: at 1363bf408be2cf4295fac0f04767aff1d00196a6, before that margin, kept as the picture the player judged; its benches stand a few px nearer the middle and elsewhere along the paths than the game now stands them.

Each still is `tools/shot.sh out.png 18 --spawn playground --invincible --day 4 --player-view` with what the table adds. All but the whole park are cut to what is new, so that the swing, which is the old picture, and the street are not in them.

| Picture | Added |
|---|---|
| `minty-ibis-middle-fountain-day-wider-way-beside-main.webp` | `--seed 117 --walk 0.45e0.68n` |
| `minty-ibis-middle-fountain-dusk-wider-way-beside-main.webp` | the same with `--daylight 0.15` |
| `minty-ibis-middle-statue-day-wider-way-beside-main.webp` | `--seed 31 --walk 0.3e1.4s` |
| `minty-ibis-middle-bed-day-wider-way-beside-main.webp` | `--seed 7 --walk 0.45e1.4s` |
| `minty-ibis-middle-large-day-wider-way-beside-main.webp` | `--seed 23 --walk 0.7e1.5s` |
| `minty-ibis-middle-large-whole-beside-main.webp` | the same with `--zoom 0.34`, in a window of 2560 by 1440, cut to the park: the picture the player judged |
| `minty-ibis-middle-fountain-running-wider-way.webp` | `tools/record.sh` with `--seed 23 --spawn playground --invincible --day 4 --walk 0.7e1.5s --after 18`, from second 11 on, 50 ms a frame |
