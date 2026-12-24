# The playground in the running game

**Claim.** The parks have the playground of the picture the player said yes to (`docs/evidence/minty-ibis-the-playground-floor-2026-12-23/playground-large.webp`), and she walks past it and between its pieces.
**Limits.** Stills and one clip of three cities on day 4, cut to the park, so that no vehicle and no road block, which have old pictures, is in them.

**Taken from** this pull request at ef0f86d86071862908413fe43530510e2c8ce2c5 (`refs/pull/2755/head`), each still by `tools/shot.sh out.png 16 --spawn playground --invincible --day 4 --player-view --no-save` with what the table adds.

| Picture | Added |
|---|---|
| `large-approved-beside-the-game.webp` | right: `--seed 30 --walk 0.5w1s0.4e`; left: the picture the player saw |
| `large-whole.webp` | the same with `--zoom 0.42` |
| `small.webp` | `--seed 15 --walk 0.5w1.4s0.3e` |
| `dusk.webp` | `--seed 23 --walk 1.3s0.6e --daylight 0.15` |
| `walk-past.webp` | `tools/record.sh -- --seed 30 --spawn playground --invincible --day 4 --walk 0.5w1s1.75e1.6s --after 17`, its first 5.2 seconds, 50 ms a picture |
