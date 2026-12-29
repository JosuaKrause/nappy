# quiet-marmot — Four sounds to guess, each computed from what vibrates · 2026-12-25

The player asked for a new start with sound and took test 1 as proposed: "yeah a principled approach to generation
works best. let's try the simple tests 1-4 first" (inbox #2835 in bouncy-bunny). `tools/guess-the-sound.py` makes the
sounds. The player guessed all four and named two faults, and her steps and the baby were made anew on their word
("The second version", below). Then the steps and the wheels became two sounds ("The steps and the wheels apart"), so
there are five. **Approved:** the truck ("the ice cream truck is fine"), the horn ("the car horn is fine for now") and
the baby ("baby cry is fine", all inbox #3089 in plush-sparrow). Of her steps they chose the take with less grit
under the sole, and of the two mixes of steps and wheels the second ("step B, also the combination should make the
steps a bit quieter and the wheel a bit louder" · "mix 2", the same note). Nothing is installed in the game.

**What the experiment is.** Of the first page of the test the player said "you kind of completely missed the mark on what
the experiment is about", and that it had not held "what the PR originally asked (which was comparing real sounds from
generated ones)"; of the baby, "maybe have a look at the profile of the real one" and "like what you were trying to do
before" (inbox #3089 in plush-sparrow). **Read as** (the assistant's reading, not the player's words): the comparing is
the maker's work, so the real sound's profile is measured and ours rebuilt until the two agree, and the player only
listens to the result.

**How the test stays blind.** The five WAVs (48 kHz mono, 16 bit) lie alone in one folder under the letters K, M, P, R
and T, shuffled by the seed. The key, the pictures and the numbers go to another folder. All five are 8 s long, with
peaks under -3 dBFS and silent ends. Four are at -28.0 LUFS (ITU-R BS.1770), her steps at -35.3, the level the
player chose them at: a heel's knock is so much louder than the quiet around it that steps at -28 would pass the
ceiling, as every recording of steps does.
The first four have been guessed, so a level gives
nothing away any more. The WAVs are not committed; the same seed makes the same bytes on this setup. The SHA-256 of each
of the five approved files stands in the tool's table of sounds, and its suite makes the files again and compares.

## The facts, and what was made of them

"Measured" is measured here on a recording whose license allows it; no recording is in the repository or in a sound.
"Abstract" is a number read in a search result's abstract and not in the paper.

| Sound | Fact | Where from | In the synthesis |
|---|---|---|---|
| Truck | a comb's tooth is a bar clamped at one end: its second tone is 6.27 times the first | bar theory (abstract, Wolfram's music box page) | a tooth is that bar, plucked |
| | a tooth at 1.5 kHz falls 20 dB in about 0.5 s; octave and twelfth 28 to 36 dB under it; a short click as the pin lets go | measured, "Music box notes" 1 and 8 (Luisalvaz, CC BY-SA 4.0) | the same decay, octave and click |
| | small horn speakers begin at 250 to 500 Hz and end at 3 to 12 kHz | makers' data sheets (abstract) | cutoff 480 Hz, falling from 7 kHz, an amplifier driven into saturation |
| | a diesel's noise is strongest from 0.5 to 5 kHz, about 2 kHz; its cylinders differ | Institute of Acoustics and Purdue papers (abstract) | four unequal cylinders at 780 turns a minute, a combustion every 38 ms |
| Horn | one steel membrane, its current broken by its own swing; pairs of 405 to 420 and 500 Hz | Wikipedia, "Vehicle horn" | that oscillator, stepped in time, at 415 and 500 Hz |
| | harmonic, 300 to 600 Hz; one kind carries a metal plate on the membrane | Lemaitre and others, Acta Acustica 93 (2007) | a plate that rings at 3.35 kHz |
| | partials 2 to 11 at -14 -34 -21 -28 -39 -27 -37 -15 -12 -38 dB | measured, "Car Horn" (CC0) | membrane, breaker and stop fitted to them |
| | air takes 4.7 dB a kilometer at 1 kHz and 29 dB at 4 kHz | ISO 9613-1, computed | far is 95 m, by way of the house fronts and a scattered tail |
| Steps | people walk 1.25 to 2.08 steps a second | Visell and others, 2009 | 1.75 a second, 0.62 m each |
| | 1.73 a second, and one pair of steps to the next differs by 3 to 9 percent | measured, "Fast Steps on Concrete" 1318 (Joseph Sardin, CC0), 103 steps outdoors; "concrete footsteps" (seth-m, CC0), a sidewalk | 1.75, 3 percent |
| | the heel is a dull knock: half a swing of 360 to 560 Hz, 15 to 20 dB down within 20 ms, no tone left | measured, those two, 1319 of the same maker, "concrete footsteps 1" (patchytherat, CC0) | one push of about 2 ms on a heel of 450 to 550 Hz that swings once or twice |
| | then the sole rolls down for 150 to 200 ms, 20 to 35 dB under the knock, strongest near 40 and again near 100 ms, from 700 Hz to 5 kHz | the same four | grit breaking under the sole: about 2,000 grains a second, few strong and most faint, each at its own pitch |
| | the ball lands about 0.1 s after the heel | the same four; a study of footsteps in buildings (abstract) | 0.10 s, a little otherwise each time |
| Wheels | a slab is 32 px long; the axles are 18 px apart; a wheel is 9 px across | `art/illustrated/ground/sidewalk.png`, `art/illustrated/stroller/east.png` | at her pace each axle meets a joint every 1.2 s, the back one 0.66 s after the front one, and a wheel turns once a second |
| | small wheels on concrete are loudest from 200 to 500 Hz; the ground's roughness drives them, a joint strikes as the wheel climbs its far edge | indoor rolling noise model, arXiv 2105.04365 | the sidewalk's grain, its stones and its joints push four tires, each a body with the same few low tones for all it meets |
| | at 1.09 m/s a grain of 5 mm is met at 200 Hz, one of 1 mm at 1 kHz | computed | the grain's push falls from 400 Hz up, where a soft tire closes over it |
| | a low, unbroken rolling, 16 to 23 dB down at 1 kHz in most, and over it separate knocks: 4 to 10 a second stand 9 dB out of it, down by half within 5 ms and gone in 15 | measured, "Rolling around a suitcase on the street" (franciscopcoutinho), "Luggage_rolling3" (schaft), "Rolling Luggage Across A Concrete Floor" (distressbear), "luggage casters on sidewalk plus street noise" (overmedium), all CC0 | so, 6.5 a second |
| | rubber wheels are smoother: hardly a knock on an indoor floor | measured, "SILLA RUEDAS", a wheelchair (el.kanty, CC0) | between that and the suitcases |
| | a small wheel knocks once a turn, its worn spot: 6.3 times a second | measured, "Luggage_rolling3" | once a turn for each wheel, each at its own moment |
| Baby | a calm newborn's cry: periodic, harmonics past 10 kHz; upset: a second tone, then noise | Facchini and others, arXiv nlin/0502014 | periodic, then every other period weaker and the air torn |
| | the pitch slides up into the note in 50 ms, tops in the first third at 500 to 690 Hz, sinks to 370 to 510; 0.6 to 1.1 s; 0.05 s later a gasp that falls | measured, "Crying newborn baby" and "Crying newborn baby child 3" (the_yura, CC0) | the same arc, spacing and gasp |
| | one period is almost the last one again (0.3 to 0.9 percent off in length, as the middle cry of each); what moves is slow: 10 to 23 cents, about 1 dB, a few times a second | the same two; "Newborn baby cry" (blaubeerbenno), "Baby Cry" (Freesound 346663), both CC0 | so, and a tremble at the end of a long breath |
| | even in the hardest crying the beat holds and the noise lies over it | "Crying newborn baby child 3", 11 to 13 s | so |
| | a cry fades over about 0.2 s, and the pauses at their quietest are 39 to 64 dB under it | the same four | so, with a breath and the street's tail in the pauses |
| | fusses of 0.05 to 0.35 s at 400 to 460 Hz | measured, "Babys disappointed crying" (natalie, public domain) | three of 0.20 to 0.36 s with a breath in after each |
| | a throat 7.5 cm long, closed at one end, rings near 1.1, 3.4 and 5.7 kHz | tube formula, computed | those, the lower two moved by the mouth all through a cry |

## The rounds

1. The horn ran at 600 and 722 Hz with no strong lowest partial; the baby had almost nothing over 2 kHz and its gasp
   was an octave low; steps and engine had most of their energy under 200 Hz.
2. A body gives off only the change of a push, not the push: the thump under the steps went, which is the fault the
   player named in the earlier ones ("the foot steps are too heavy", copper-lark). The horn's mechanism was fitted.
3. Shorter contacts for the shoe; folds that shut at once; the break into the octave.
4. Fronts mirror half of what meets them and scatter the rest, where a perfect mirror canceled one of the horn's two
   notes. A baby's head sends high tones forward. The frame's steel rings longer than a shoe.
5. The car stands where both notes arrive alike; each cry has its own arc; one length for all.
6. The wheels were 0.6 dB louder than the steps, against "a step needs to be way more subtle and wheel sound is even
   quieter" (copper-lark); 6 dB quieter from here on, and the rolling itself 19 dB. How subtle a step is in the
   game is not settled by this test.

The baby and the steps of these rounds are the first version. The truck and the horn are still those of round 6, byte
for byte.

## The second version

**What was wrong.** "K is like what an 80s game would use for walking. you intended it to be walking but it doesn't
sound at all like footsteps" and "R is a baby crying but with some places where the wave maxes out and some skipping"
(inbox #3089 in plush-sparrow; K was the steps, R the baby). Measured in the first version:

- **Steps:** 5.28 a second; two clean clicks 40 ms apart and then nothing, where a real sole goes on for a fifth of a
  second; the same tones at 1.1, 2.1 and 3.4 kHz in every joint, from the stroller's frame, 13 dB out of the spectrum
  around them (7.5 to 8.7 in the recordings); a heel at 890 Hz, twice as high as a real one.
- **Baby, what maxes out:** nothing is clipped (the peak is 0.17), but from 5.73 to 6.06 s the periods were thrown
  about at random, 4 percent in length, over a loudness that stood within 3 dB of its top for 65 percent of that cry.
- **Baby, what skips:** a break into the octave took the lowest partial away for 90 ms, 14 dB down at 6.17 s and back at
  6.26 s; at the ends of four cries (3.6, 5.0, 6.5 and 7.7 s) every other period nearly failed; and every sound began
  and ended in digital silence, which was 22 percent of the file.

**What was changed**, eleven rounds on the steps and seven on the baby, each measured like the recordings:

| | Recordings | First | Second |
|---|---|---|---|
| Steps: a second | 1.3 to 2.5 | 5.28 | 1.75 |
| 700 to 2,000 Hz, 60 ms after the heel | -23 to -34 dB | -34, a second click before it | -27 |
| the same, 150 ms after | -29 to -36 dB | -40 | -32 |
| the strongest lines over the spectrum around them | 7.5 to 8.7 dB | 13.0 to 13.3 | 7.6 |
| Baby: two swings in a row unlike each other, nine tenths of the time under | 0.62 to 1.32 | 1.21 | 0.27 |
| the lowest partial's largest fall in 20 ms inside a cry | 15 to 23 dB | 14 | 3 |
| of the file below -60 dB | 0 (one of 10) percent | 22 | 2 |
| 1.4 to 2.8 kHz in the whole cry | -5 to -13 dB | -15 | -8 |

A real cry has breaks as large as the first version's; it has them in the disorder of a hard cry, not in a clear note.

**No recording, sample or copied course of one is in a sound:** the numbers here set the ranges a seed draws from.

## The steps and the wheels apart

The player asked of the second version "the new steps have some noise. is that intentional or an artefact?", and then:
"keep concerns separate. have one step sound and one wheel sound. in escape for example we only need the step sound
anyway" (inbox #3089 in plush-sparrow). `steps-with-the-stroller` became `her-steps` and `stroller-wheels`.

- **Her steps** are the second version's without the wheels, with 0.4 of its grit under the sole (B; A had all of
  it): the player chose B. The tool makes the take they heard, sample for sample, at its default seed: drawn from
  source 7, its highest sample at 0.45 of full scale, and 0.3 s of silence after it. What the tables of this record
  measure of the steps is A.
- **The wheels** are made anew. Before, they were 700 separate grains a second, each at a pitch of its own, so nothing
  in them belonged to one thing, and between the grains there was next to nothing: a crackle.
- **How loud the one lies under the other** is in neither sound: **the game plays the wheels' file 7.4 dB under the
  steps' file**, the second mix, which the player chose, and the tool's table of sounds holds the number. That mix took
  the steps' file down 5 dB and the wheels' 12.4 dB; how loud the two are together is the game's to set. In it the two
  are about equally loud by LUFS, where copper-lark had asked for wheels quieter than a step: this later choice by ear
  is what holds.

Seven rounds on the wheels: (1) one push for each tire, of grain, stones, joints and a worn spot, through one body:
the knocks were right and everything over 1 kHz 10 to 20 dB too weak; (2) finer grain: the top was a steady hiss; (3)
smaller and shorter stones: the joints sank into the rolling; (4) coarser grain, harder stones: nothing between 700 Hz
and 3 kHz; (5) the rim's tones up, the lowest one down; (6) a grain that falls off more gently; (7) 8 kHz up, 250 Hz
down. Held against 15 stretches of seven recordings (those above, and a doll's stroller, "Old squeaky stroller" 1 and
2, DavidGreck, CC0):

| Wheels | Recordings | Before | Now, eight seeds |
|---|---|---|---|
| knocks that stand 9 dB out, a second | 0 to 11 | 14.5 | 5 to 8 |
| how far the quiet moments lie under the middle, 500 to 1,500 Hz | 3.6 to 8.5 dB | 10.3 | 5.4 |
| the same, 1,500 to 5,000 Hz | 3.5 to 11.4 dB | 12.1 | 3.9 |
| crackle, 1,500 to 5,000 Hz (kurtosis; an even hiss has 3) | 3.7 to 52 | 54 | 5.9 |
| the body's own tones over the spectrum around them | 2.8 to 8.4 dB | 2.1 | 5.8 |
| 1 kHz under the whole | -23 to -6 dB | -13 | -16 |
| 8 kHz under the whole | -32 to -10 dB | -38 | -30 |
| slow swell, 0.5 to 1 a second | 4 to 34 percent | 5 | 5 |

The joints stand 13 to 22 dB out of the rolling.

## What still differs from the real thing

- **Truck:** no open recording of one was found, so the horn speaker is held against data sheets and the engine
  against papers' summaries only.
- **Horn:** the octave at 8 kHz is about 8 dB weaker than in the measured one.
- **Steps:** with the grit the player chose, what is left after the heel lies under what the four recordings measure:
  from 10 to 40 ms up to 16 dB under the quietest one (250 to 700 Hz; 11 dB from 700 Hz to 5 kHz), and from 40 to
  300 ms in places up to 9 dB under it. With all the grit they are a little more alike than real ones (their spectra
  spread by 2.7 dB, real ones by 3.2 to 4.4). Between two steps the file is silent, where a street never is.
- **Wheels:** no recording of a stroller on a sidewalk under an open license was found; the suitcases have smaller and
  harder wheels, the wheelchair rolls indoors, and the squeaky stroller is a doll's. The octave at 250 Hz is 1 dB
  stronger than in the strongest recording. Real ones have rarer and sharper knocks over 1.5 kHz (15 in the middle
  one, where ours have 5.9), and their loudness drifts more. Nothing squeaks or rattles. The joints are held against
  no recording.
- **Baby:** a hard cry is smoother than a real one, on purpose after the player's word; the pitch wavers by 10 cents
  where the newborn's does by 16; the lowest partial is 12 dB under the second, the newborn's 1 dB and the others' 0 to
  14; the cries stay near their top a little longer (54 percent of a cry within 3 dB, real ones 24 to 45).

**Picks open to the player's overturn:** the steps take a walking pace and not her legs' in the picture
(5.28 a second), which would have to be settled if they came into the game; the tune was composed for this and
resembles none its maker knows of, which no search has checked; the far horn is 13 dB under the
near one, as the distance and the tail give it.

**Rejected:** partials set one by one for the horn (a fit without a mechanism has nothing to say about another pitch);
the earlier recipes as a start (the player's word); a steady noise for the wheels, which reads as surf (copper-lark);
wheels that swell once a turn, for the same reason (a worn spot is a knock); a pitch of its own for each grain under
the wheels, which leaves no wheel to hear; periods thrown about at random for the hard cry, which no recording has.

**Evidence:** `docs/evidence/quiet-marmot-four-sounds-2026-12-25/` (the pictures, and where each recording is).
