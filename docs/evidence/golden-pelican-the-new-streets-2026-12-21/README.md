# The new street sizes, in pictures (golden-pelican step G, pull request #2511)

**Claim.** What the city looks like with the new street and block sizes, beside today's. These are
dated captures of one build each, not approved art references, and they show the listed places and
moments only.

**Source.** "new" is `6acfac11855a8e3f56bb848ccb3d7715eb3bfa9c` (`refs/pull/2511/head`); "today" is
`main` at `3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f`. Today is left, new is right.

For `new-streets-court-lip.png` alone, left is `e7846c1c230c4b8506af48d9045b7fcf988eed60` and right is
`f242f5f8a36f81c4d4548d329b6cda61e27baa51`, both of the pull request.

**Settings.** Window 1280x720, day 9 but where a row says another, mother.

- Street pictures, complex, station, walk: throwaway scene recipes with `extent: full`,
  `city.context_seed: 4242`, `seed: 11`, `setup.day: 9`, her at a junction's sidewalk corner
  (`{"junction":[x,y],"side":"southwest"}`), run as
  `tools/shot.sh out.png T --recipe R.json --recipe-mode scripted --player-view --invincible --no-save --no-telemetry`.
  The recipes are not kept; their values are listed per picture below. "Offset" is
  `playback.camera.fixed_offset`, with `fixed: true`, in world pixels.
- Map: `RESOLUTION=2560x1440 tools/shot.sh out.png 6 --seed 4242 --day 9 --overview --invincible
  --no-save --no-telemetry --no-title --player-view`. The recipe city (context seed 4242) and the
  ordinary run's city (`--seed 4242`) are not the same layout.

| File | What it shows | Recipe and time |
|---|---|---|
| `new-streets-crossing.png` | A crossing of an ordinary street running across and one running up | junction [3,4], offset [105,-85], walk `0.2n`, background crowd, T=2.0 |
| `new-streets-up.png` | Her on the sidewalk of a street running up | junction [3,4], walk `2n`, T=2.2 |
| `new-streets-across.png` | Her on the sidewalk of a street running across | junction [3,4], walk `2w`, T=3.4 |
| `new-streets-main-road.png` | The main road's checkpoint: two huts, the boom (raised, as it always is on the main road), a car | `setup.gates` segment [8,5,1], junction [8,6] northwest, walk `0.8n`, T=2.5 |
| `new-streets-map.webp` | The whole day's map, both at one scale (pixels per world pixel) | the overview command; the new panel is the capture's rectangle from (556,40), 1448x1360, and its part below row 700 of the capture comes from a second run with `--touch`, which moves the meters off the map |
| `new-streets-complex.png` | New only: the apartment complex that covers 2x2 blocks and the streets between them | junction [1,6], no crowd, walk `0.8n`, T=2.0; 12 frames at offsets x 345, 835, 1325 by y 96, 433, 770, 1107, each cut to (300,46)-(1280,720) and joined |
| `new-streets-station.png` | New only: the power station and its yard, two blocks and the street between | junction [6,9], the same way; 6 frames at offsets x 354, 844, 1334 by y 47, 384 |
| `new-streets-court-lip.png` | The south-east corner of an apartment complex's court, where the roof cell reaches 28 px over the court: before the lip was drawn along that part (left) and after (right) | context seed 4249, day 1, junction [1,4], offset [700,-446], no crowd and no events, T=1.5; each half is (240,170)-(800,500) of its capture |
| `new-streets-walk.webp` | New only: 5.5 s down a street running up and over a crosswalk, game speed, 480x270 at 15 fps | junction [3,4], walk `9.6s`, `tools/record.sh ... --recipe R.json --invincible --no-telemetry`, from second 1.5 |

**Seen in these pictures.**

- The apartment complex: the roof's parapet strips around the inner courtyard do not meet at its
  corners, leaving a small square notch at each bottom corner (`new-streets-complex.png`, about
  x=1150, y=1135, and x=312, y=1135).
- The courtyard's roof edge runs straight, the slabs at the crossing's corners are whole, and the
  raised boom's shadow is about the size of today's.

**Limits.**

- The "today" halves are stored from 256-color pictures, so their colors are duller than the game
  draws: her coat reads brown, the guards gray. The "new" halves are full color, and a color
  difference between the two halves says nothing about the change.
- No zoom other than the normal one for the complex and station; the boom is never seen lowered
  (the main road's is always raised); no street door's gate is pictured.
