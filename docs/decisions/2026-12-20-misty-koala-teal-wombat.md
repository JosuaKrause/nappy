# misty-koala — The biker keeps the street and the sidewalk his badge chose · 2026-12-23

The last half of misty-koala. "the general location / direction should be locked in and after the warning disappears the biker should spawn immediately" and "yes the placement shouldn't jump around because she chose a different direction (in a way the warning pushes her to go into a different direction)" (inbox #2481 in cozy-puffin). It replaces, for his street and sidewalk, "the spawn point follows her but must keep making sense" (PLAYTEST-145, built in M207): only how far along that sidewalk he starts still follows her.

## What was built

- **One kept line for whoever comes straight at her** (`PendingWarning._kept()`): the charging dog's way of keeping its line (golden-bunny) is now the cyclist's as well. The two differ only in the search that chooses the place as the badge goes up (`kept_down_her_line()`, `kept_down_her_heading()`). When the badge ends the thing is created on that line, out of her sight from where she then stands.
- **Its line has a place wherever she goes, asked before the badge goes up** (`_has_a_start_wherever_she_goes()`): there is one past the furthest her view can come down it in that time, and the way back from there is open. For the cyclist a place is a sidewalk or a square; the dog may start on any ground. This one question replaces the sweep that asked every other tile she could reach, on her street and off it (tawny-goose, `EventDirector._has_a_route_while_its_badge_is_up()`), and the memory of the spot that refused last (merry-walrus).
- **The region doors** are asked along that line alone (`EventDirector._passes_the_doors_while_its_badge_is_up()`).
- **His badge stays on his street** (`PendingWarning.keep_to_the_line()`), and so does the dog's: it moves along the line with her and not sideways off it. Fixed against her in both directions, it said "straight ahead of you" after she had turned off, and jumped a quarter of the screen as he was created.
- **From the road, her side is the nearer sidewalk** (`_is_on_her_side()`). It was no side at all. With his line kept, a badge that went up while she stepped round a thing on her sidewalk put him over the road for good: 5 of 58 cyclists on the whole days below, 0 before and 0 with this. It holds for every row that comes down her line.

**Where she has turned away for good** he rides down the street he was announced on, past the corner she left, and is gone.

**Where something shuts his sidewalk between them while his badge is up** there is no place on it. He is not put on another, nor created behind it: the place is asked again each tile she walks for at most a second more, then the badge comes down. It did not happen in the runs below; a test puts a body there. The charging dog waits the same way now, and is owed again as before.

## Measured

Before is `main` at 7cac8c393. `MISTY_KOALA_MODE=bikes tests/probes/misty_koala_chases_held.gd`, 20 generated cities, days 3 to 14, 800 asks a row, half of them with her walking and half running. Turning is into a side street that opens within two tiles of where the badge goes up.

| she | badges | down with nobody | created on the line his badge chose | off it by up to 80 px / by more | way to her shut |
|---|---|---|---|---|---|
| walks on | 220 -> 332 | 0 -> 0 | 220 -> 332 | 0 / 0 -> 0 / 0 | 0 -> 0 |
| stands | 220 -> 345 | 0 -> 0 | 220 -> 345 | 0 / 0 -> 0 / 0 | 0 -> 0 |
| turns left | 187 -> 362 | 0 -> 0 | 66 -> 362 | 83 / 38 -> 0 / 0 | 0 -> 0 |
| turns right | 217 -> 372 | 1 -> 0 | 78 -> 372 | 90 / 48 -> 0 / 0 | 0 -> 0 |
| turns about | 220 -> 354 | 0 -> 0 | 216 -> 354 | 4 / 0 -> 0 / 0 | 0 -> 0 |

| she | shortest badge to reach | came within his field of her | reached her | never in her view |
|---|---|---|---|---|
| walks on | 1.65 s -> 1.65 s | 220 of 220 -> 332 of 332 | 212 -> 319 | 0 -> 0 |
| stands | 2.0 s -> 2.0 s | 220 of 220 -> 345 of 345 | 217 -> 335 | 0 -> 0 |
| turns left | never -> never | 27 of 187 -> 1 of 362 | 0 -> 0 | 0 -> 13 |
| turns right | never -> never | 38 of 216 -> 0 of 372 | 0 -> 0 | 1 -> 13 |
| turns about | 2.35 s -> 1.85 s | 186 of 220 -> 316 of 354 | 185 -> 302 | 11 -> 14 |

- **The contract holds**: no badge to reach is under `Tuning.OFFSCREEN_WARNING_MIN`, a second. The 1.85 s is over more places than the 2.35 s; it is a walker with a wall at her back, who stands with her camera turned away from him.
- **Turning off the street is now a whole answer.** Before, one in six who turned still had him pass within his field, since he was put on her new street.
- **An ask is sited far more often**, since a side street she could turn into no longer refuses him, **and she meets no more of them for it**, since the director's clock sends him:

| Whole days, nothing forced, 78 city-days of days 2 to 14 (`tests/probes/merry_owl_cyclists_met.gd`) | before | now |
|---|---|---|
| badges | 59 | 57 |
| withdrawn | 0 | 0 |
| came level with her | 58 | 57 |
| of them on her side of the road | 58 | 57 |

(The one badge that did not come was up as its day ended.)

- **What an ask costs**, headless on a busy machine, median and p95 of the 4000: 2.7 and 12.7 ms before, 0.6 and 1.1 ms now.

The clip is `docs/evidence/misty-koala-the-bike-keeps-its-street-2026-12-23/`.

## Picks, open to the player's overturn

- **He rides his street through although she cannot see it.** Of 734 who turned off, 26 never saw him (1 of 403 before), and his badge then points back at that street until he has ridden it, up to 6.8 s from when it went up. The other choice is to take the badge down once he has passed her level, against "a badge shouldn't disappear before the entity is visible" (minty-dolphin #852).
- **He comes down the sidewalk she was warned on, not the one she crossed to.** merry-owl picked the other; "the placement shouldn't jump around" reads against it, and crossing the road is one of the answers his badge asks for.
- **The badge slides with his street as she walks away from it**, where M207 held it still against her.
- **His lane is kept, not only his sidewalk**: a body put in that lane under the badge holds him back though the lane beside it is open.

## Tried and not kept

- **When the badge ends, the way asked only as far as the place the badge chose**, as the charging dog's was: a body put between that place and her in the meantime went unseen, and he was created behind it.
- **The line's doors asked half tile by half tile alone**: the 95th of a hundred asks took 8 ms. The one line all those routes lie on is asked first and settles nearly every ask.
