# Four sounds to guess: their pictures

**The claim:** each of the four sounds of `tools/guess-the-sound.py` has the parts the facts in the record
`docs/decisions/2026-12-25-quiet-marmot.md` name, where they name them. **The limit:** a picture shows that a
part is there, never what the sound is like or whether anybody knows it. No one has listened. Which letter a
sound was given is not said here.

**How:** commit `4004fa3403e76d430ad61e3630cd7975843616ae` (`refs/pull/2843/head`),
`uv run python tools/guess-the-sound.py --output <folder> --key <another folder>`, the default seed 261225.

- `ice-cream-truck.png`, `car-horn-near-and-far.png`, `steps-with-the-stroller.png`,
  `baby-fussing-to-crying.png`: each whole file of 8 s, its wave over its spectrum from 40 Hz to 16 kHz (faint
  lines at 100 Hz, 1 kHz and 10 kHz), as the generator writes them.
- `cry-and-horn-beside-real-ones.png`: from the top, 5.5 s of a real newborn's cry, the synthesized baby, a real
  car horn and the synthesized one near and far, on one scale from 60 Hz to 16 kHz with ticks each half second.
  The two synthesized ones are of an earlier round, whose cry and horn differ only in level and in the silence after them. In
  the cries, compare the fast rise and slow fall, the short falling gasp after each, the burst of
  noise and the line at half the pitch; in the horns, the rows of partials and the bright ones at 3 to 3.5 kHz.

The two recordings were measured and are not in the repository: "Crying newborn baby" by the_yura and "Car Horn"
by 15HPanska_Ruttner_Jan, both CC0, on Wikimedia Commons.
