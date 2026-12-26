# The buttons of the new game beside the old ones

The new game's touch controls (`game/crates/controls`), drawn by the painter and the page's card, beside the old game's
`TouchControls`, at 1280 by 720 px, both drawn by software.

- **`buttons.webp`** — four states (`game/recordings/controls/buttons.json`): the joystick on the left while she walks, while
  she runs, on the right while she stands, and the tap with the pause held. Each row is the old game, the new one and what
  differs, eight times as strong.
- **`ring.webp`** — the joystick's ring of the first state, cut out and eight times as large: the old game's on the left, the
  new one's on the right.

**What it shows:** the places, sizes, pictures, shades and the knob agree. **What differs:** the old game smooths the edge
of the ring (`draw_arc()` with antialiasing) and the painter's lines have hard edges, so nearly all that differs stands on the
ring. Beside it, about 40 px at the four corners of the run button's picture are a few steps of 255 off, and with her running
two px on the edge of the lit disc fall the other way. The state without a ring differs by 1 at most.

**What it does not show:** a phone held upright, a phone's own screen, and the way the buttons come in at the start of a
day.

**Source:** commit `e92e8346a626c9e7f5ef597258b517ec264dd7d5` (pull request #2953, `refs/pull/2953/head`).

**How:** `game/recordings/painter/compare.sh FOLDER` draws both (Godot 4.7.2 by llvmpipe, a headless Chrome by SwiftShader)
and writes `FOLDER/buttons.webp`; `ring.webp` is `old/buttons/0.png` and `new/buttons/0.png` cut at 80 by 80 px from
(160, 448), enlarged without smoothing and laid side by side. Both pictures went through `tools/evidence_picture.py`.
