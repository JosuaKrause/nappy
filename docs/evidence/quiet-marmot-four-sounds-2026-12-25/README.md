# The sounds to guess: their pictures

**The claim:** each of the five sounds of `tools/guess-the-sound.py` has the parts the facts in the record
`docs/decisions/2026-12-25-quiet-marmot.md` name, where they name them, and her steps, the stroller's wheels and the
baby's cry lie within what real ones measure where the versions before them did not, but for her steps after the heel:
the player chose them with less grit, which leaves the sole under the real ones. **The limit:** a picture shows
that a part is there, never what the sound is like.

**How:** commit `a9cb4b26c2ebbbdff9a334dcc600c6c9ef874de5` (`refs/pull/2843/head`),
`uv run python tools/guess-the-sound.py --output <folder> --key <another folder>`, the default seed 261225. The truck,
the horn and the baby are the same bytes as at commit `5a120629ba5c114ac61286775ff1acdf29bbc7ab`, where their pictures
were made, and the wheels before are that commit's `_wheels()`. The first version is that of commit
`4004fa3403e76d430ad61e3630cd7975843616ae` (the same ref) from the same command. Her steps, the take the player chose,
are of commit `2454c84511741edc57d2262fe537f75dca0f7074` (the same ref): `her-steps.webp` from the same command, and in
`steps-beside-real-ones.webp` that take and, for the eight seeds, the tool's draws at the seven seeds after the default.

- `steps-beside-real-ones.webp`: on the left 4 s each of real steps outdoors, the first version and the one now, the
  wave over its spectrum up to 12 kHz. The first version has the stroller in it, the one now is her steps alone. On the
  right, how loud a step still is after its heel, in three bands, as the middle one of all steps: 200 real ones of four recordings, 33 of the first version, 103 of the one now from eight seeds.
  The level is the mean power over 6 ms; what each recording has in its quietest moments is taken off.
- `wheels-beside-real-ones.webp`: on the left 4 s each of two real suitcases on wheels, the wheels that lay under her
  steps and the stroller's wheels now, the wave over its spectrum from 80 Hz to 6 kHz. On the right, 15 stretches of seven
  recordings against both: how the loudness lies over the octaves; the kurtosis in three bands, the middle one of all
  quarter seconds; and how much the loudness between 200 Hz and 6 kHz goes up and down, by how fast. The real wheels are
  no stroller's: suitcases, a wheelchair indoors, a doll's stroller.
- `cries-beside-real-ones.webp`: on the left 3.8 s each of a real newborn's cry, a harder one, the first version and the
  second, up to 9 kHz. On the right, the partials of the voice, and how unlike two swings of it in a row are: their
  difference over the size of the first, the middle of 20 swings for each dot. The dots over the gray are where the
  first version is disordered: from 5.73 to 6.06 s, and at the ends of its cries.
- `ice-cream-truck.webp`, `car-horn-near-and-far.webp`, `her-steps.webp`, `stroller-wheels.webp`,
  `baby-fussing-to-crying.webp`: each whole file of 8 s, its wave over its spectrum from 40 Hz to 16 kHz (faint
  lines at 100 Hz, 1 kHz and 10 kHz), as the generator draws them.
- `horn-beside-a-real-one.webp`: a real car horn over the synthesized one near and far, from 60 Hz to 16 kHz with ticks
  each half second. Compare the rows of partials and the bright ones at 3 to 3.5 kHz. The synthesized one is of an
  earlier round, which differs only in level and in the silence after it.

**The recordings**, all CC0 but where noted, were measured and are not in the repository. Steps:
[Fast Steps on Concrete 1318](https://bigsoundbank.com/fast-steps-on-concrete-s1318.html) and
[1319](https://bigsoundbank.com/fast-steps-on-concrete-s1319.html) by Joseph Sardin,
[concrete footsteps](https://freesound.org/people/seth-m/sounds/271039/) by seth-m,
[concrete footsteps 1](https://freesound.org/people/patchytherat/sounds/535052/) by patchytherat. Wheels:
[Rolling around a suitcase on the street](https://freesound.org/people/franciscopcoutinho/sounds/468517/) by
franciscopcoutinho, [Luggage_rolling3](https://freesound.org/people/schaft/sounds/275172/) by schaft,
[Rolling Luggage Across A Concrete Floor](https://freesound.org/people/distressbear/sounds/427121/) by distressbear,
[luggage casters on sidewalk plus street noise](https://freesound.org/people/overmedium/sounds/663837/) by overmedium,
[SILLA RUEDAS](https://freesound.org/people/el.kanty/sounds/626435/) by el.kanty, and
[Old squeaky stroller 1](https://bigsoundbank.com/old-squeaky-stroller-1-s0343.html) and
[2](https://bigsoundbank.com/old-squeaky-stroller-2-s0344.html) by DavidGreck. Cries:
[Crying newborn baby](https://commons.wikimedia.org/wiki/File:Crying_newborn_baby.ogg) and
[Crying newborn baby child 3](https://freesound.org/people/the_yura/sounds/211527/) by the_yura,
[Newborn baby cry](https://freesound.org/people/blaubeerbenno/sounds/690629/) by blaubeerbenno,
[Baby Cry](https://freesound.org/people/deleted_user_2104797/sounds/346663/) and
[baby crying](https://freesound.org/people/eguaus/sounds/321712/) by eguaus. Fusses:
[Babys disappointed crying](https://commons.wikimedia.org/wiki/File:Babys_disappointed_crying.oga) by natalie (public
domain). The truck's comb: [Music box notes 1](https://commons.wikimedia.org/wiki/File:Music_box_notes_1.ogg) and
[8](https://commons.wikimedia.org/wiki/File:Music_box_notes_8.ogg) by Luisalvaz (CC BY-SA 4.0). Horn: "Car Horn" by
15HPanska_Ruttner_Jan on Wikimedia Commons. Those of Freesound were measured on its 128 kbit/s previews, which say little
above 16 kHz.
