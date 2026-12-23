# What is picked from the clip moves in the game

**What the player gets:** all six movements of the clip behind the windows of the houses: the
television's light, the pot on the stove, the shadow on the shower curtain, the cat, a light that goes
on and off, and the curtains at a window that stands open.

**How they run** (the assistant's reading of the player's words, which the entry's README quotes):
- The television, the pot, the shadow, the cat and the curtains loop without a break, wherever a
  window has one.
- A window's light goes on or off at random moments, and not constantly.

**The player's words it rests on:** "A B C D E F all look good. the light one is a bit borderline since
who would turn on/off their light constantly", "no, I'm not saying the loop should only play once. we
can let it loop. the light flip we can randomly let it happen" and "all the other ones can just keep
looping" (inbox #2687 in azure-sparrow).

**What it waits on:** houses whose windows show these rooms, which is the entry silky-badger's (the
houses deal their windows from the rooms) and step N of the entry sandy-penguin's (the new fronts on
the houses). The deal is `WindowDeal`, in pull request #2638: it says which room each window shows,
and the two windows of a room two bays wide change their light together.

**Where the pictures are.** In `docs/evidence/busy-goose-something-moves-in-the-rooms-2026-12-22/`,
and none is installed:
- `frames/` has them, each a whole window on the canvas of the houses' windows: `film_shelves_*` and
  `film_doorway_*` (the television, the two windows of one living room), `pot_*`, `shadow_*`, `cat_*`
  and `draft_*` (the curtains). The light needs none: it is the window's lit and its dark picture.
- `moving.py` renders them from the rooms' models; `moves()` in it names the view of the room each is
  made from, and a window behind a ground floor's bars or in the home across the stairs needs frames
  of its own from the same function.
- `clip.py` says which window each lies on (`MOVERS`, `Pictures.base()`), cuts out the part that
  moves (`box()`) and has the order in which the frames run (`SHOTS`, `WASHING`, `LOOKS`).
- The window with the shadow and the window that stands open are other windows at rest than the
  installed ones (`shadow_0`, `draft_00`), so each also needs a dark picture from its own model:
  the installed dark picture has the striped, half-drawn curtain and the shut sash.

**What it costs** is in that folder's README: for one window on an upper floor, worked out from its
frames, and the time of a frame measured in an empty project. In the game it is measured again.

**Picks** (proposed, not asked for):
- A few windows on a screen have something that moves. Which of them is asked of the seed, so that a
  house is the same each day.
- Between two changes of the same window's light a wait is drawn, from 20 to 90 seconds, so that no
  beat is heard in it and no two rooms are in step.
- A node of its own over the front for each moving window in view, taken from one that leaves it, so
  that the front is not drawn again and nothing runs or is drawn out of view.
- With the power out, the pot, the cat and the curtains stop as well as what has a light.

**What binds it.** When she puts the power out on the last night, all lights go out at once, and they
stay out in the escape (PLAYTEST-119 16, PLAYTEST-119 17). So with the power out no window is lit, no
television runs, no shadow is thrown and no light goes on; what is moving at that moment by a light of
its own stops with it. The stove burns gas and could go on, but gray steam in a dark window would look
like the smoke of a fire.

**What it holds to** (proposed): no face at a window, since the neighbor who watches her is a danger
she has to find, and nothing that reads as a danger's mark or a fire (the skill **cues**).

**What is judged:** the player, by eye, in the game.
