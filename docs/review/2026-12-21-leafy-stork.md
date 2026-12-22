# leafy-stork — Do the parents' feet stay put, and is the slide up and down fine? · 2026-12-21

The mother and the father walk in 32 pictures now. Going sideways the foot on the ground stays where it was put down. Going up and down the screen it slides 14 px a step, where it slid 22 to 24, and on a slant it slides too, about 10 px (worked out, not measured). You allowed some sliding up and down. The game keeps her as fast up and down as sideways, as you chose (inbox #2565 in fluffy-koala); a slower walk up and down slides less, and `tools/run.sh --up-the-screen 0.643 1` shows one. She steps a little quicker than before, 1.96 times a second and not 1.7, since only that rate fits how far her legs reach.

Play `tools/run.sh --day 1 --invincible` and walk east and west, up and down, and at a slant; the father comes with `--parent father`. `tools/run.sh --step-rate 1 1.5` tries quicker steps up and down only, with less sliding there. The clips are in `docs/evidence/leafy-stork-parents-walk-in-32-2026-12-21/`.

**Do the feet stay put going sideways, is this much sliding up and down and on a slant fine, and does the body look calm while they walk?**
