# quiet-marmot — Four sounds to guess, each computed from what vibrates · 2026-12-25

The player asked for a new start with sound and took test 1 as proposed: "yeah a principled approach to generation
works best. let's try the simple tests 1-4 first" (inbox #2835 in bouncy-bunny). `tools/guess-the-sound.py` makes the four sounds.
Nobody has listened to them: what follows is what their numbers and pictures show. Nothing is installed in the game.

**How the test stays blind.** The four WAVs (48 kHz mono, 16 bit) lie alone in one folder under the letters K, M, R
and T, shuffled by the seed. The key, the pictures and the numbers go to another folder. All four are 8 s long and
-28.0 LUFS (ITU-R BS.1770, read again with a second meter), with peaks under -3 dBFS and silent ends: a length or a
level says nothing about a letter. The WAVs are not committed; the same seed makes the same bytes on this setup.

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
| Steps | her pace is 124.2 px a second and two steps are 47.022 px: 5.28 steps a second | `src/autoload/tuning.gd`, `src/player/parent_figure.gd` | so |
| | a slab is 32 px long, a joint every 0.26 s; the axles are 18 px apart | `art/illustrated/ground/sidewalk.png`, `art/illustrated/stroller/east.png` | each axle clicks at each joint, the rear one 0.145 s after the front |
| | people walk 1.25 to 2.08 steps a second; heel, then sole | Visell and others, 2009 | two contacts, 0.04 s apart at her pace |
| | heel to sole takes about 0.1 s at a usual walk | a study of footsteps in buildings (abstract) | shortened with her step |
| | small wheels on concrete are loudest from 200 to 500 Hz | indoor rolling noise model, arXiv 2105.04365 | rubber that rings there, met by single grains |
| Baby | a calm newborn's cry: periodic, about 360 Hz, harmonics past 10 kHz; upset: a second tone, then noise; two cries of about 1 s | Facchini and others, arXiv nlin/0502014 | periodic, then every other period weaker, then disordered |
| | the pitch goes from about 450 to 500-600 Hz in the first third of the cry and down to 320-400; 0.6 to 1.1 s; 0.05 s later a gasp of 0.1 s from about 700 to 475 Hz | measured, "Crying newborn baby" (CC0) | the same arc, spacing and gasp |
| | fusses of 0.05 to 0.35 s at 400 to 460 Hz | measured, "Babys disappointed crying" (public domain) | four fusses of 0.13 to 0.27 s |
| | a throat 7.5 cm long, closed at one end, rings near 1.1, 3.4 and 5.7 kHz | tube formula, computed | those, the lower two moved by the mouth |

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
   quieter" (copper-lark); they are 6 dB quieter now, and the rolling itself 19 dB. How subtle a step is in the
   game is not settled here, since the test plays all four sounds equally loud.

## What still differs from the real thing

- **Truck:** no open recording of one was found, so the horn speaker is held against data sheets and the engine
  against papers' summaries only.
- **Horn:** the octave at 8 kHz is about 8 dB weaker than in the measured one.
- **Steps:** 5.28 steps a second is two and a half times the fastest usual walk. The only steps measured
  ("ZapSibAudio-Steps", MaksimPinigin, CC BY-SA 4.0) are on an unnamed floor and strongest at 125 Hz, these at 0.5 to
  2 kHz; no recording of a stroller was found.
- **Baby:** the octaves at 2 and 8 kHz are 2 to 3 dB under the weakest of three real cries, which differ among
  themselves by 8 and 15 dB; 4 kHz lies within them.

**Picks open to the player's overturn:** the steps keep the game's pace, as the entry's proposal has it, though that is
faster than anybody walks; the tune was composed for this and resembles none its maker knows of, which no search
has checked; the far horn is 13 dB under the near one, as the distance and the tail give it.

**Rejected:** partials set one by one for the horn (a fit without a mechanism has nothing to say about another pitch);
the earlier recipes as a start (the player's word); a steady noise for the wheels, which reads as surf (copper-lark).

**Evidence:** `docs/evidence/quiet-marmot-four-sounds-2026-12-25/` (the pictures).
