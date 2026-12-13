# frosty-ferret — Her door opens at the start of every day, and she steps out of it · 2026-12-12 · not from an entry

## The player's words

- The door opening should happen every day (inbox #2153 in misty-llama). The orchestrator had told the player that days 3 to 14 had no door opening, since the door work of cozy-toad (day 1's opening shot) and busy-owl (days 1 and 2 walk her down) ran on those days only. Read as, not put to the player: every day that starts at her door opens it, she appears below it facing down, and it shuts behind her, at the same lengths as day 1's. The note is filed as its playtest and built in the one pull request, so no queue entry was made.

## What was found first

- **All fourteen days start at her door.** Every day of the run has `DaySpec.Start.DOORSTEP`, day 14 included: its station (inbox #582) is its goal and not its start. The only starts elsewhere are the escape's two sections, which begin inside the building (`Start.FLAT`) and at its service exit (`Start.SERVICE_EXIT`); neither has a door of hers to open and both are left as they are.
- **A day starts at her door in five ways**: the title's press (a later day of a resumed run), a resumed day's brief continued, the next day after a day's end (`RunFlow.Step.NEXT_DAY`, no gate between), a checkpoint carried on at boot, and day 1's opening shot, which already ended in the door. A rig (`--no-title`, a screenshot rig, `--route`), an authored scene and the developer's `--spawn` away from her door start the day at once; they are not a player's start and keep doing so, since their timings and positions are what the dev tools measure.

## What was built

- **`DoorOpening` (`src/day/door_opening.gd`) holds the door's sequence once**: open (`OPEN_SECONDS`, 0.5 s, with her not yet shown), she steps out (`stepped_out`), shut (`CLOSE_SECONDS`, 0.6 s later; `closed`). `OpeningShot` no longer holds the door's lengths or timer: it holds its camera on the open beat and ends in the same class (its `DOOR_OPEN_SECONDS` and `DOOR_CLOSE_SECONDS` are gone). `Main._open_her_door_for_the_day()` runs the class for every other start at her door: the day's clock and the resistance are paused with the tree while the city runs on as it does behind day 1's shot (cars, walkers, pigeons), she stands aside (`Stroller.stand_aside()`: hidden, out of the world, the camera on the spot below the door), the HUD waits, the door opens, and when the beat ends she is shown there facing south and the day is engaged as at every start. The door's last stage runs on while she walks and pauses with the game.
- **A skip** of the shot shows the door already open, as before. A day that opens on no shot has no skip: its beat is half a second.
- **The walk down and the turn stay on days 1 and 2** (`DoorStepOut`, `DaySpec.walks_the_tutorial()`). From day 3 on she stands where she appeared, facing south, as she did.
- **A sealed door opens too.** From day 11 her door is the raid's sealed one; the brief says every day, so a new picture was drawn, `art/buildings/home_door_sealed_open.svg` (the open door with the notice and its red stamp foreshortened on the leaf's street face, and the cut seal strips torn, the leaf's halves on its free edge and the frame's halves on the right jamb), `City.SEALED_OPEN_DOOR_TEXTURE`, and `City.HomeDoor` swings each door to its own open picture and back.
- **Esc and the window losing focus during the half second**: Esc is taken and does nothing; a loss of focus opens the pause when she steps out, as it does for the shot.
- **The next day's save is written as she steps out**, when the day is engaged, not at the summary's continue.
- Tests: `tests/test_door_opening.gd` (a recording fake door: it opens, holds, steps out, shuts, and runs again; a skip still shuts once), `tests/test_opening_shot.gd` (the shot against `tests/fake_door_opening.gd`), `tests/test_home_block.gd` (the city's door swings in its own picture, a sealed one included), `tests/test_main.gd` (a booted day 3 from the title and day 4 from the summary's continue, each read frame by frame: the door open with her not shown and the view on the spot below it, her shown there facing south with it open, the door shut afterwards, and she not walked). Each fails on main, where the door stays shut. `tests/booted_main.gd` waits the beat out after a continue, `Boot.wait_out_her_door()`; the waits run on real frames, since raising the engine's time scale for them left the ticks counted after them wrong.
- Evidence: `docs/evidence/frosty-ferret-door-every-day-2026-12-13/`, a windowed burst of day 3 started from the title (`tests/probes/misty_llama_door_burst.tscn`; a shot rig cannot reach this start, as its clock is the day's own, which stands still behind the title).

## Picks open to the player's overturn

Each where the words read say nothing:

- **Days 3 on keep what they did after she appeared**: she stays facing down. The walk and the turn stay on days 1 and 2 (the orchestrator's pick). The alternative is the walk on every day.
- **A half second with no skip** on a day that opens on no shot: the day's clock and the resistance wait behind the door as they wait behind day 1's shot, and the city runs on, so the street does not freeze. The alternative is a door opening while the day already runs, or one the player can skip.
- **A sealed door opens in its own picture** (day 11 on). The seal is on the street door she walks out of every morning from day 11 on (PLAYTEST-131), so "every day" includes it; the alternative is no opening on those four days, which the words do not suggest. Cozy-toad's "a sealed door is never opened" was a filer's pick, made while the door ran on day 1 only, and not the player's words.
- **Rigs, an authored scene and `--spawn` start at once**: the beat is a player's start. The alternative is every rig walking the beat, which moves every measuring walk's timing by half a second.
- **The HUD is hidden during the beat** and shown as she steps out, as it is behind the shot.

## Rejected

- **A second copy of the door's timer for the other days** next to the shot's: two places to change a length, and the door could drift between day 1 and the rest.
- **The beat running with the day (the tree unpaused)**: the day's clock would run while she is not in the world.
- **The whole world paused for the beat**: built first, and the street froze for the half second (the burst's first frames were byte-identical), which reads as a hitch; the city now runs on as behind day 1's shot.
- **Opening the door on the walk-down days only**: the note answers exactly that.

## What a person has to judge

By eye, in play: that the open half second on day 3 reads as her door opening and her stepping out of it and not as a hitch before the day starts; that the sealed day-11 door reads as the sealed door standing open; and that the shut behind her is not too early or late. The review item busy-owl (`docs/review/2026-12-10-busy-owl.md`) asks it, now for day 3 and for day 11.
