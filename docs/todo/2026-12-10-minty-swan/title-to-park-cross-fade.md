# The title cross-fades into the park; the morning veil goes

**Asked** (inbox #2098 in tiny-swan, quoted in the entry's README): the cross-fade is for going from the title screen to the park. **Replaces** misty-hawk's `OpeningVeil` (record misty-hawk: the warm veil's rise over the pan's last 0.8 s and its fall as the door shuts).

On day 1's opening shot, the title screen cross-fades into the park's first frame, wherever the title hands to that shot (the new game's press; a resumed day 1's shot behind its brief is the filer's open reading, see the README). The cross-fade is of the two pictures, the title and the shot's first frame, with no tint. Its length is the filer's proposal, about 0.6 s, open to overturn.

There is no pop-in: the park's first frame, its cars, its squirrels and its scenery are all in place before the fade begins, so nothing appears during it, and a skip (any key, as the shot takes it) ends the fade without a pop.

`OpeningVeil`, `src/day/opening_veil.gd`, its construction in `Main._play_the_opening_shot()`, its pause in `_on_opening_shot_finished()`, its tests, and the sentences in `docs/MECHANICS.md` and `docs/ARCHITECTURE.md` that describe it go in the same change as the new fade. The fade holds no clock of the day and no input: play begins on the frame it would without it, as the veil did.
