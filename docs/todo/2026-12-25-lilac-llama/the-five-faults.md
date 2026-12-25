# The five faults

In `tools/evidence_picture.py` and `tools/check_evidence_folders.py` (**python-tooling**,
**cli-tools**, **session-captures**):

1. A 16-bit gray PNG is whitened, and an RGB PNG's transparent color is dropped, with nothing said.
2. A linear color profile with `sRGB` in its name is dropped.
3. A color profile that is needed is copied whole, and can name the screen it came from, though a
   picture carries only what shows it.
4. The check misses a file name with a non-ASCII letter.
5. Three refusals name no way out: of a `.blend` or `.zip`, of a GIF whose frames have no time, and
   of an MP4 given to `tools/evidence_picture.py`.

**Done when** each has a unit test that fails before the fix and passes after it.
