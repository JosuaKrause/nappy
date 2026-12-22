# snowy-ferret — The two shares are settings, and she walks by the share of speeds · 2026-12-21

Step 1 of the signed plan (`docs/todo/2026-12-21-snowy-ferret/plan.md`), pull request #2533, on the new streets of #2511. The player's words are the plan's: speeds with their vertical axis shrunk as one general transformation (inbox #2502 in spry-lynx), and settings to try by playing (inbox #2514 in olive-hawk). **It ships at 1 and 1**: the player played it, wants a block to take as long up the screen as across it, and wants the setting in to change it by (inbox #2565 and #2566 in fluffy-koala).

## What was built

- **`GroundRule`** holds the two settings and the pictures' own share (0.643, no setting), each an `UnshortenedGround`. The run's configuration makes it from `--up-the-screen <speeds> <distances>` (0.4 to 1 each), the street lattice holds it and the map hands it out. The game ships 1 and 1.
- **She walks by the share of speeds**: her velocity is eased over the ground she covers and shown as seen, 59 px a second up or down at 0.643 where it is 92 across. What the baby asks of her and what her figure steps by is the ground covered; the figure is drawn off her place, to where the picture of the step belongs, by px as seen (`PushingFigure.cover()`). Two arrow keys held are a heading on the ground; a tap and the joystick go where they point.
- **A walk is exactly no run, at every share in every direction.** The ground a walk covers is worked back out of a velocity of two rounded numbers, and came out a hair over the walk at 63 of the 601 shares from 0.4 to 1 by thousandths, for a walk straight down. The fix is the one `docs/decisions/2026-12-21-tawny-owl.md` records for slants (#2536), asked of the ground she covers.
- **What is sent ahead of her asks whether she is going somewhere over the ground** (`EventDirector.is_under_way()`): under a share of 0.435 her walk up or down is seen slower than the 40 px a second that question asks for, and those clocks stood still.
- **A pair outside the range is refused before anything is built, and so is a scene recipe with any but the shipped pair**: all 26 walk her by seconds.
- **`tools/check_ground_lengths.py`** lists every file under `src/` that still measures by the screen's px, with the step of the plan that converts it (2 to 5), and every length that stays so, with its reason. A file taken off the first list with a line left in it fails, and so does the check itself where the class the shares live in is renamed or gone.

## Measured

`tests/probes/snowy_ferret_same_days.gd` plays days 4 and 9 of two cities for 900 ticks each, and day 4 again without `--invincible` until the baby cries at tick 761, and digests her place and speed, both meters and every mover on every tick. With `main` at b16e71b8c merged in, this branch and that `main` print the same 29 lines, the digest of her step's picture among them; both have the parents' walk in 32 pictures. Before those pictures came in, two runs on this branch and two on #2511's head (5b5e6f784) agreed the same way; the digests of her step from then are not those of today, since the pictures are others. With the cost of a run halved the third play differs from its first run on, and the two with `--invincible`, which freezes the excitement meter, do not.

## Tried and rejected

- **Her speed handed beside her velocity** to the clocks of what is sent ahead: every caller hands the velocity for its heading, and the map the director holds answers the ground.
- **A folder entry for `src/dev/` in the check's table**: two files that a step converts stand in it, and could be taken off the list untouched. Each rig's function is listed.
- **The dawn's files as work to do**: the plan leaves the dawn as seen, but for the grid of the park she used yesterday, so the list could never have been emptied.
- **Two charged days in the probe**: a day booted after a lost one in the same process does not repeat to the last bit, on either head. The charged day is the last thing it plays. Why is not known.

## Picks, open to the player's overturn

- A walker's bump pushes her as far up as across, and the opening shot's camera keeps its pace on the screen (a fixed speed of the camera, inbox #2493 in mossy-lark).
- **The check gives `src/routes/route_tree.gd` to step 4**, though the plan's list does not name it: how far down her route a place lies orders the places laid ahead of her, nearest to walk first.
