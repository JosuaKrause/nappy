# minty-swan — the morning fade, bursts of the windowed game

**Claim:** a new game's title press fades the title to black and brings the park up from black through a warm tone to normal; the park's cars and squirrels are in place from its first visible frame; a key that skips the shot lands on the normal picture at her door in one frame. **Limits:** four 36-frame bursts at about 12 frames a second (the real frame times are in each `-burst.json`), two seeds, one machine; no single frame is kept as a still, the sheets tile every frame at 320 px.

Command, for the unskipped runs: `tools/shot.sh out.png 8 --seed <seed> --title --no-save --press ui_accept 2.0 --press snapshot_burst 1.8`; the skipped runs add `--press key:space 3.0`. Seeds 4242 and 777. Source: the branch's head when this folder was committed. A rig cannot press a key the title reads through the input map (`RigLock` erases the bindings), so the press is the `ui_accept` action, which the title matches by name.

Kept: `seed<N>-fade-sheet.png`, `seed<N>-skip-sheet.png` (frames left to right, top to bottom) and each burst's `burst.json` as `<run>-burst.json`.
