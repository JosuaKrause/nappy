# Sound pictures of the current auditions

**Claim:** each picture is the waveform over a log-frequency spectrogram (40 Hz to 16 kHz) that
`tools/synthesize-sfx.py` writes beside every WAV; it shows an agent whether a sound is crisp
ticks or a smeared wash before anyone listens. **Limit:** a picture establishes nothing about how a
sound reads to the player (**sound-effects**), and no one has listened to the layered takes.

- `wheels-pass-3-grounded.png`, `wheels-pass-4-quieter.png`: the recorded pass-4 selection's wheels.
- `footsteps-pass-4-subtle.png`: the recorded pass-4 steps.
- `footsteps-layered-take-1.png`, `wheels-layered-take-1.png`: the `layered-takes` selection, take 1 (named
  layers, noise band-passed by the RBJ biquad; the wheels are discrete ticks, not a wash).

**Source:** the tree of the commit that adds this folder. Commands: `tools/sound-lab.sh --no-serve`
(pass-4, seed 260926, its recorded hashes verified) and
`uv run python tools/synthesize-sfx.py --output <new scratch dir> --selection layered-takes` (default seed 260926).

**Retained:** these five pictures, 124 KB in all, because they carry the claim; the WAVs are not kept (the
recipe is the source), nor the other takes' pictures (same shape, other seeds).
