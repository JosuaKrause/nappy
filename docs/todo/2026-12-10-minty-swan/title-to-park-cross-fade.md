# The title fades to black, then the park comes up through morning colours; the morning veil goes

**Asked** (inbox #2098 in tiny-swan, and how it runs from #2102 in tiny-swan, both quoted in the entry's README): the fade is for going from the title screen to the park, and a morning fade runs first to black, then over morning colours to normal. **Replaces** misty-hawk's `OpeningVeil` (record misty-hawk: the warm veil's rise over the pan's last 0.8 s and its fall as the door shuts).

On day 1's opening shot, wherever the title hands to that shot (the new game's press; a resumed day 1's shot behind its brief is the filer's open reading, see the README), the title screen fades to black and the park's first frame comes up from black through warm morning colours to its normal colours. No tint is laid over a picture already showing normally. The lengths are the orchestrator's pick, open to overturn: about 0.4 s to black, about 1.2 s from black to normal, the pan beginning as the second runs. The named alternative is the plain cross-fade of the two pictures with no tint, about 0.6 s.

There is no pop-in: the park's first frame, its cars, its squirrels and its scenery are all in place before the park comes up, so nothing appears during it, and a skip (any key, as the shot takes it) lands on the normal picture without a pop.

`OpeningVeil`, `src/day/opening_veil.gd`, its construction in `Main._play_the_opening_shot()`, its pause in `_on_opening_shot_finished()`, its tests, and the sentences in `docs/MECHANICS.md` and `docs/ARCHITECTURE.md` that describe it go in the same change as the new fade. The fade holds no clock of the day and no input: play begins on the frame it would without it, as the veil did.
