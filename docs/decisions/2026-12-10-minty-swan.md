# minty-swan — The morning fade from the title to the park; the veil goes · 2026-12-10

Built from inbox #2098 and #2102 in tiny-swan, which correct how the record misty-hawk read inbox #2088 in freckled-owl: the fade is for the cut from the title screen to the park, and a morning fade runs first to black, then over morning colours to normal. The warm veil misty-hawk built over the pan's end (`OpeningVeil`) and all its code are gone.

## What was built

- **`MorningFadeClock` (`src/day/morning_fade_clock.gd`), the one place the fade's timing is derived.** Phases `OUT`, `IN`, `DONE`: the title goes to black over 0.4 s, then the park comes up from black over 1.2 s, then nothing. The cover is one colour with an opacity: 1 at black, falling evenly to 0 over `IN`; its colour is black at black and has turned to the morning colour (1.0, 0.9, 0.7) by half way through `IN`. So the picture ends as it normally looks, with no cover and no tint, which is the player's "no tint is laid over a picture already showing normally". `skip()` in `IN` is `DONE` at once; in `OUT` it does nothing, since there is no park under the title to land on. A step past a phase's end does not carry into the next one.
- **`MorningFade` (`src/day/morning_fade.gd`), the layer that draws it.** A canvas layer at 99, above the title (95), holding a full-screen rectangle, running on `_process` so it runs while the tree is paused under `Main`. It holds no input and no clock of the day. `went_black` fires once, on the step that reaches black.
- **`Main`'s wiring.** A new game's title press (a resume has a brief, not a shot) makes the fade instead of closing the title at once; the title stays up going to black, a second press in that time is ignored, and on `went_black` `Main` closes the title and runs `_begin_the_day()`, so `OpeningShot.begin()`, the scenery preparation, the seated cars and the pinned squirrels all happen under whole black, in one call before any frame draws. The park's first frame, its cars, its squirrels and its scenery are in place before the park comes up, so nothing appears late. The fade watches the shot: `OpeningShot.finished`, whether the pan ran out or a press skipped it, ends the fade on the normal picture in the same call. The pan begins (after its 1 s rest) while the park is still coming up.
- **Removed:** `OpeningVeil` and its test, `OpeningShot.has_handed_back()` and `was_skipped()` (only the veil read them), the veil's construction and pause in `Main`, and the sentences in `docs/MECHANICS.md` and `docs/ARCHITECTURE.md` that described it. `tests/test_morning_fade.gd` holds the clock's phases and their order, the skip landing, and the layer on real frames beside a real shot; `tests/test_main.gd`'s shot case reads the fade's black at the shot's first frame and its absence at the hand-over.
- **Test seams.** `tests/booted_main.gd` waits real frames (to a five second deadline, not a frame count, since a headless frame is far shorter than a game frame) for the fade to put the shot up, in `press_title()` and `skip_the_opening_shot()`; `skip_the_opening_shot()` is now awaited by its callers.

## Measured

Bursts of the real windowed game, 36 frames at about 12 per second, from the title's press through the fade into the pan, on seeds 4242 and 777, once unskipped and once with a key skipping the shot 1 s after the press (`docs/evidence/minty-swan-morning-fade-2026-12-10/`): the title darkens frame by frame to black, the park comes up from black through a warm tone to its normal colours with its cars driving and its squirrels in place from its first frame, and the pan starts as it clears. On a skip the last frame of the warm park is followed by the normal picture at her door in one frame, with no cover on it. The rig cannot press a key on the title (a rig's windows have their input bindings erased, `RigLock`), so the press is `--press ui_accept`, an action event the title matches by name.

## Picks left open to overturn

- **The morning fade, not the plain cross-fade**: #2088 offered either and #2102 says how the morning one runs. The named alternative, the plain cross-fade of the two pictures with no tint, about 0.6 s, replaces it if the player prefers.
- **0.4 s to black, 1.2 s up** and the warm colour (1.0, 0.9, 0.7), reached half way through the rise; the rise is linear.
- **A resumed day 1's cut from its brief to the shot has no fade**: the entry's README read "wherever else the title hands to that shot" as including it, and left the smaller pick open. The brief is a screen with its own continue, not the title, and fading it would defer the brief's dismissal behind a second phase; it stays a cut.
- **A press while the title goes to black is ignored**; it skips nothing, since no shot is running yet, and starts nothing twice.
- **The rise ends on the skip at once**: a skip cuts the camera to her view, so the cover's end in the same call is one picture change, not two.

## Rejected

A veil over a picture already showing (the player's correction), a fade that began the shot while the title still showed (the park's cars and squirrels would be seen being placed), and a clock carried in the shot (the fade starts before the shot exists).
