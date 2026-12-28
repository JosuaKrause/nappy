# sandy-bunny — The new game is served and photographed by a command · 2026-12-28

A part of step 6 of the plan of the move to Rust, the new game taking the old one's place. `tools/game.sh serve` plays the new game in a browser, as `tools/run.sh` and `tools/serve-web.sh` do the old one, and `tools/game.sh shot` keeps one still of it from a headless Chrome, as `tools/shot.sh` does. Each tool's `--help` says what it takes.

## The choices, each the builder's and open to the player's overturn

- **The old flags become words of the page's address**, since the root reads its address back as the old game's flags. The list of flags is read live from the rows' copy of the old table.
- **A flag the new page does not act on is refused by name**, where the root would take it and do nothing: a run without the event that was asked for reads as a run with it. Which flags those are is one list in `tools/game_run.py`. Rejected: working it out from what the root's code calls, which breaks whenever a name moves.
- **A still's seconds are counted in the game's steps.** Rejected: the clock's, since on a busy machine the game runs slower than the clock, and the same walk would then end at another place.
- **`--walk` presses the page's own keys**, so a bearing is one of eight, a capital letter holds Shift to run, and a turn cannot be smoothed.
- **The server asks for one port first and takes a free one where that is taken.** The browser keeps a run per address, so a port that changed at every start would lose it. Each start serves a copy of the built page of its own, so that a build never takes the files away under a server that is running.
- **The page is built where the names, sizes or times of what it is made of have changed**, by the list CI decides the page's job with. Rejected: building at every start, which packs every sheet anew each time.
- **One server for the page's scripts and for `serve`** (`game/crates/the-game/page/serve.mjs`), in Node. So the machine the player plays on needs Node. Rejected: a second server in Python beside it.

## What the new game has no command for yet

For whoever builds the root next: an event put before her or followed (`--force`, `--follow`), a place by name (`--spawn`), her walk to named targets (`--route`), a press or a tap at a moment (`--press`, `--tap`), running from a pursuit (`--flee`), the escape and an ending (`--start-escape`, `--ending`), the whole city or another zoom (`--overview`, `--zoom`), a scene recipe (`--recipe`), and a burst or a video of anything that moves. The rest of the list is `NOT_YET` in `tools/game_run.py`.
