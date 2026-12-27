# The page the painter is tried on

Draws the lists of `game/recordings/painter/scenes.json` with the crate `painter` on a WebGL 2 canvas, keeps the pictures and
times a list of 2,000, and draws the buttons of the crate `controls` in the states of
`game/recordings/controls/buttons.json`. `game/recordings/painter/compare.sh` builds and runs it; `draw.mjs --help` says what it is handed.

It stands outside `game/`, since it names two parts, the painter and the `shell`, which no part may. What the painter
writes (`paint::card`) is carried out here by the card of the game's own page, `shell::Card`, so that what is compared is
what the page draws.

`draw.mjs --screens` draws the game's screens with their letters instead, in the sizes of a phone held both ways and of a
computer's window, to be looked at: title, meters, pause, a loss, a won day, a long text, and a line at every size. The old game's
own pictures of the same states come from `game/recordings/screens/pictures.sh`.

`draw.mjs --card` draws by the graphics card instead of by software, which is how a fault that only a card shows is seen.
