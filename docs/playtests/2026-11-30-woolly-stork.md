# Playtest woolly-stork — The thought bubble shakes against her as she moves

2026-11-30.

## #1861

1. **The note.**

   > also the thought bubble doesn't fully move in sync with the player leading to some fast vibrations

2. **Context** (the assistant's):

   Said in the orchestrator session on 2026-11-30, right after inbox #1860 (the bubble arrows point the wrong way), while playing /rc/ (main at c9541c1c2). The thought bubble is drawn above her (src/player/hints/thought_bubble.gd, placed by HintWatch).

3. **Read as:** (the assistant's interpretation, not the player's words)

   The bubble's position lags or leads her by a frame or a pixel as she moves, so it shakes against her: a sync fault between where she is drawn and where the bubble is placed (physics tick against the drawn frame, interpolation, camera smoothing or pixel rounding), not a design question.

4. **The player's words.**

   > bubble shake seems to be fixed now

5. **Context** (the assistant's):

   Said in the orchestrator session on 2026-11-30, after the lag fixes merged to main (#1858, #1864, #1865, #1866). No change aimed at the bubble's placement merged: #1862 measured the bubble as fixed to her with a constant offset and the shake was not reproduced in 17 windowed runs; the one shake seen was the whole scene swinging 2-4 px at about 24 fps on a loaded machine, so uneven frame pacing is the likely cause and the lag fixes the likely cure.

6. **Read as:** (the assistant's interpretation, not the player's words)

   The shake no longer shows in play; nothing more is built for it. #1862's guard test (the bubble stays at her origin with no transform of its own) is kept so the bubble cannot drift from her later.
