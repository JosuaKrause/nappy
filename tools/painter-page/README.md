# The page the painter is tried on

Draws the lists of `game/recordings/painter/scenes.json` with the crate `painter` on a WebGL 2 canvas, keeps the pictures and
times a list of 2,000. `game/recordings/painter/compare.sh` builds and runs it; `draw.mjs --help` says what it is handed.

It stands outside `game/`, since no part may name the browser's crates and the page of the game is the `shell`'s.
`src/card.rs` carries out what the painter writes (`paint::card`), which the shell needs as well.

`draw.mjs --card` draws by the graphics card instead of by software, which is how a fault that only a card shows is seen.
