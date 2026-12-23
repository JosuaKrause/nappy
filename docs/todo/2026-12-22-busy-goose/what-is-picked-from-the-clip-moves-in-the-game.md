# What is picked from the clip moves in the game

**What the player gets:** all six movements of the clip behind the windows of the houses: the
television's light, the pot on the stove, the shadow on the shower curtain, the cat, a light that goes
on and off, and the curtains at a window that stands open.

**How they run** (the assistant's reading of the player's words, which the entry's README quotes):
- The television, the pot, the shadow, the cat and the curtains loop without a break, wherever a
  window has one.
- A room's light alone waits: it goes on or off at random moments, and not constantly.

**The player's words it rests on:** "A B C D E F all look good. the light one is a bit borderline since
who would turn on/off their light constantly", "no, I'm not saying the loop should only play once. we
can let it loop. the light flip we can randomly let it happen" and "all the other ones can just keep
looping" (inbox #2687 in azure-sparrow).

**One turn of each loop** (proposed, not asked for: the orders are the clip's, the television's
without the rest the clip ends on; the cat's and the curtains' rests are those of the clip of each
alone). The number after a frame is how long it stands, in eighths of a second. After the last frame
of a turn comes the first again, with nothing between.

- **The television**, 8.5 seconds, no picture standing longer than 1.1: `still` 7, `day` 3, `still`
  4, `night` 6, `street` 2, `indoors` 5, `night` 2, `day` 1, `street` 4, `still` 9, `indoors` 3,
  `still` 6, `night` 9, `day` 4, `street` 3. One window shows `film_shelves_` and the name, the other
  `film_doorway_` and the same name, at the same time.
- **The pot**, 3 seconds: `pot_00` to `pot_23`, 1 each. `pot_still`, with nothing boiling, is not in
  it.
- **The shadow**, 4.5 seconds, with no rest: `shadow_` 0, 1, 2, 1, 3, 4, 5, 4, 3, 1, 2, 2, 1, 3, 5,
  4, 5, 3, 2 each. `shadow_nobody`, the empty tub, is not in it.
- **The cat**, 12 seconds: `cat_turning` 1, `cat_aside` 5, `cat_tail_1` 1, `cat_tail_2` 2,
  `cat_tail_3` 1, `cat_tail_2` 1, `cat_tail_1` 1, `cat_aside` 3, `cat_turning` 1, then `cat_still`
  80: for those 10 seconds it looks out again.
- **The curtains**, 12 seconds: two breaths, each `draft_00` to `draft_10` at 1 each, then `draft_00`
  74: for those 9.25 seconds they hang at rest.
- **The light** has no loop: see the picks.

Each of these frames exists, and each turn runs from its last frame into its first as from any frame
into the next.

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
- `clip.py` says which window each lies on (`MOVERS`, `Pictures.base()`) and cuts out the part
  that moves (`box()`).
- The window with the shadow and the window that stands open are other windows at rest than the
  installed ones (`shadow_0`, `draft_00`), so each also needs a dark picture from its own model:
  the installed dark picture has the striped, half-drawn curtain and the shut sash. Neither of the
  two is rendered.
- No frame is of a dark window or of a window behind a ground floor's bars. Of the two homes across
  the stairs from each other, the television's frames are of the mirrored one and all the others of
  the unmirrored one, and there are none of the other home.

**What it costs** is in that folder's README: for one window on an upper floor, worked out from its
frames, and the time of a frame measured in an empty project. In the game it is measured again.

**Picks** (proposed, not asked for):
- A few rooms on a screen have something that moves. Which of them is asked of the seed, so that a
  house is the same each day.
- Between two changes of the same room's light a wait is drawn, from 2 to 6 minutes, each room's
  own, and its first wait from nothing up to 6 minutes, so that rooms do not change together and one
  room seldom changes while she looks.
- Each looping room starts at a point of its turn that is its own, so that two rooms are not in
  step; the two windows of one room run together, as the television's do.
- While a room is dark its mover stops and its windows show their dark pictures, so a cat and
  curtains move in a lit room alone.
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
