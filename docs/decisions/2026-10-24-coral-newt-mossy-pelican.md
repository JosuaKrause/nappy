# coral-newt — The sound tools learn from the study: pictures, a resonant filter, coloured noise, named layers and takes · 2026-11-30

The player asked to adopt the chirp study's ideas (curly-moose #823); this builds its three sound items in `tools/synthesize-sfx.py`, rebuilt in standard-library Python (nothing of the studied repositories is imported or run). The game's runtime audio is not touched. The entry's other items (loops and limiter, the art tools) are not part of this record.

**What was built**

- **Sound pictures.** Beside every WAV the generator writes a PNG of the waveform over a log-frequency spectrogram (40 Hz to 16 kHz, a radix-2 FFT of 1024 samples with a Hann window, hop 512), and the manifest gains per file `analysis`: peak and RMS in dBFS, clipped samples, spectral centroid and a pitch track at 50 ms steps with its median and voiced fraction. The listening page shows each picture. `sound-effects`' rule that no automated check says how a sound reads to the player stands: the pictures show ticks against a wash, never whether it is good.
- **A resonant filter and coloured noise**, beside the one-pole low-pass and white noise: an RBJ-cookbook biquad (low-, high- and band-pass, Q, a cutoff given per sample for a sweep), pink noise (Paul Kellet's filter bank, -3 dB per octave) and brown noise (leaky-integrated white, -6 dB per octave). Tests check the filter responses and the noise slopes against their own measured spectra.
- **Named layers with levels, `--trim` and takes.** A `LayeredSound` builds one take as named `Layer`s, each with a level; the layers are summed, then matched to the sound's own RMS target under the 0.70 peak ceiling. `--trim SOUND/LAYER=DB` (repeatable) moves one layer before the match, so "the scuff is too loud" is one number; it is rejected, before any work, for a name that is no layer, a missing or non-numeric value, or any other selection. The manifest lists each take's layers loudest first by their RMS in the finished sound. A take's seed is the recipe label plus `#take-N`, so seeds stay per label and never follow position in a file. The new `layered-takes` selection holds the footsteps and the wheels (three takes each); its listening page pairs take 1 with take 2.
- **Existing recipes are byte-identical.** None moved onto layers or the new filters: `tools/sound-lab.sh --no-serve` verifies pass-4's five recorded hashes, and `passes.json` is unchanged.

**Whether the game can pick among takes at runtime.** Godot 4.7.2 has `AudioStreamRandomizer` (checked by `ClassDB.class_exists` in a headless run). The web template's `tools/web-template/profile.args` turns off only `module_interactive_music_enabled` for audio (`AudioStreamPlaylist` and its relatives), and the randomizer is a core audio-server class, so it stays in the release engine. Not verified in a built web template, and not built into the game: installing sound is a later change.

**Picks made where the words left a choice open, each open to the player's overturn** (inbox #1831 in dotted-raven):

- The two new layered recipes use the new filters (a band-passed noise transient over the tonal body of a step; band-passed tire contacts, with the brown-noise hum gated to the wheel's own turn at 4.35 Hz rather than a slow swell, since a slow swell reads as surf) in answer to the player's verdicts that the wheels sounded like ocean waves and the steps were too heavy. They sit in their own selection; the recorded pass-4 stays what the player last listened to. No one has listened to them.
- Layer levels put the transient and the body about equal in the footsteps and the contacts and bumps about equal in the wheels; they are starting values to move with `--trim`, not approved mix values.
- Three takes per repeated sound, a pair shown on the page.

**Left open.** `loops-and-limiter` waits for the first ambience bed. Installing takes in the game, through `AudioStreamRandomizer`, is for the sound-installation work.

**Evidence:** `docs/evidence/coral-newt-sound-pictures-2026-11-30/` (five pictures, 124 KB).
