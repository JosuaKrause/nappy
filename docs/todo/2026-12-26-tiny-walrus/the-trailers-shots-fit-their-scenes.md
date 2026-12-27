# The trailer's shots fit their scenes

**What there is:** `tools/trailer.sh --shot dog` cannot render and ends with "wrote too few frames". Its scene recipe runs 3.71 s, and `tools/trailer/shots.json` asks for 0.3 s of lead-in and 4.7 s of shot, 5.0 s in all. It has been so since pull request #2615 made her walk faster. By the same sum the shots `choice`, `gatehouse` and `chase` ask for more than their scenes last; that is worked out from the two files and no render of the three is tried. Found by the review of pull request #2954.

**Built when:** every shot of `tools/trailer/shots.json` renders, each looked at, and a check without a render fails a shot that asks for more than its scene lasts.
