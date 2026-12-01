# sandy-kestrel — Music theory is a reference and a helper module; no music in the game · 2026-11-30

The player's wish was to look into having Claude research music theory (curly-moose #823). It is built as `docs/MUSIC.md` (scales and modes, chords and progressions, tension and release, rhythm, looping, adaptive music, sources) and `tools/music_theory.py` (standard library only, rebuilt from published definitions, no studied code imported) with `tools/test_music_theory.py`. The game gets no music, and `project.godot` and `src/` are untouched.

**Picks, open to overturn (inbox #1831 in dotted-raven, inbox #1869 in misty-chipmunk):**

- **Adaptive layering is layered `AudioStreamPlayer`s synced by hand, with the volume as the control**, because the interactive-music module (`AudioStreamSynchronized`, `AudioStreamInteractive`, `AudioStreamPlaylist`) is stripped from the release Web engine (`module_interactive_music_enabled=no` in `tools/web-template/profile.args`). Every layer starts in one frame and none stops. The floor is one loop per act, and the fallback if a flam between players is audible is horizontal re-sequencing with a crossfade. The start offset between two players in a browser is **not measured**; a spike on the real Web export comes before a layered score is authored.
- **Loops ship as WAV**, since the release engine has no Ogg/Vorbis or MP3 decoder; a loop is rendered with no fade in or out, and its tail wraps onto its start.
- **The trailer's `tools/trailer/scores.json` is not rewritten through the helpers.** Its frequencies are hand-listed one-shot cues, and rewriting them would change a rendered trailer for no gain; a test instead proves every frequency in it is a twelve-tone equal-temperament note, and another renders helper-authored events through `tools/trailer/synthesize_score.py` end to end, so the two agree on what a number means.
- **The helper is its own module**, `tools/music_theory.py`, not part of `tools/synthesize-sfx.py`, which another change owns; its events are shaped like the ones `synthesize_score.py` reads (`at`, `duration`, `frequency`, `gain`, `texture`).
- **The mode suggestions for the game** (pentatonic, dorian or mixolydian under a decision; phrygian or harmonic minor for pressure) are authoring suggestions, not decisions; music may set mood and is never a second warning (**cues**).

**Rejected:** studying and importing a music library (the study's rule: no studied code is run), and a score keyed only to nerves (it would be a second, unreliable danger cue).
