# sandy-bunny — The new game is captured picture by picture, and both games are laid side by side at one step · 2026-12-28

A part of step 6 of the plan of the move to Rust. `tools/game.sh burst` keeps a folder of pictures of the new game at exact steps, with the `burst.json` that `tools/clip.sh` reads; `tools/game.sh shot` is of an exact step too, and `tools/shot.sh --exact` is the old game's picture of the same moment. The pairs and what they measured are in `docs/evidence/sandy-bunny-both-games-at-one-step-2026-12-28/`.

## The choices, each the builder's and open to the player's overturn

- **The browser steps the page; the page holds nothing for it.** The script that takes the pictures puts a few lines into the page before its own scripts run (`game/crates/the-game/page/stepped.mjs`): they keep the function the game asks its next picture with, call it when a picture is wanted, and let the page's clock go on by a sixtieth of a second each time. The game's one count of what is due (`game/crates/shell/src/pace.rs`) then gives two pictures a step. Rejected: a word of the address that has the page step itself, which is code in every download, a second clock in the shell, and something a published page has to refuse. Rejected: watching the page's own count of steps and taking the picture once it has passed the one wanted, as `shot` did, since a busy machine is then up to two steps late and the share of a step is the clock's.
- **A sheet that is on its way is waited for with the clock standing.** The page draws the same moment again until what it draws from is there.
- **Always sixty pictures a second of the game, whatever is kept.** So a walk is the same whether one picture of it is kept or all, and a burst's rate is a whole number that divides sixty.
- **A burst has the old one's length and rate where none are said** (3 s, 12 a second), and may be longer than the 36 pictures `tools/clip.py` takes, which it then says.
- **`--press` presses `pause` and bare keys alone**, which is what a screen needs. A held direction is `--walk`'s.
- **The old game's exact still is Godot's `--fixed-fps 60` in a window, not its movie.** Under `--write-movie` the old game draws nothing between two ticks, and its camera eases once a tick where it eases twice in a window: it trails her by 12 px of the screen more than a player sees. The new game's camera is the window's. **Its times are handed on half a frame later**, since the old rig adds its frames up, and the last digit of the sum otherwise decides whether a time that is a whole number of frames is heard a step early.

## What the first pairs showed

At 2 s of day 1 and of day 9 about 1 px in 100 differs, on a desktop's window and on a phone's, upright and across: the letters, the meters' thin frames, the thought bubble's outline and one or two people's steps. The README of the evidence has each with its cause. The man she runs into, a pause and the first second of a day differ in the picture and not in play; the record sandy-bunny-frosty-goose has why.

## What is not there

For the comparison of every scene: a staged scene (`--recipe`), which the page cannot play yet. For the rest `NOT_YET` in `tools/game_run.py`: a place by name (`--spawn`; `tile=X,Y` with the tile from the old run's log stands in for it), an event followed (`--follow`), her walk to named targets (`--route`), a tap (`--tap`), running from a pursuit (`--flee`), an ending over a day (`--ending`, `--reloaded`), the whole city or another zoom, a smoothed walk, and the captions and cards of the trailer.
