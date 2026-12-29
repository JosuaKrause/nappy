# jolly-penguin: the men who stand at the barriers, and the robber who waits, have a small motion

Evidence for the queue entry jolly-penguin, the guards, the policemen and the robber (the record jolly-penguin-speckled-moose).

**Why.** "it's a general rule that living entities should have some form of movement or animation" (inbox #2880), the player's words of the
men at the barriers, who stood still.

**Claim.** In the running game each man who stands at a barrier breathes, shifts his weight and now and then looks aside, the robber in his
alley breathes and shifts his weight, no two in step, and looking aside is told apart from the raised hand at a phone's size. **Limits.** One
seed a place, one busy desktop computer, **no phone**.

**Where the numbers and pictures come from:** the clips are of `4fae07a4e6c67a8568384e33a3542239db2a9484` and the frame times of
`dd4434f23d023f4d8d7e8f15d652d19290bd4e44`, which works a man's picture out only when his motion has changed, both in
`refs/pull/2894/head`. The clips' "before" is the first of the two with `ModelledFigure.breathing()` setting its field to false,
so that every man keeps his plain standing picture.

## What is in the folder

- `army-before-and-now.clip.webp`: four men at the army's barrier on day 13, before on the left and now on the right.
- `police.clip.webp`: the two policemen at the police's concrete, day 8. `checkpoint.clip.webp`: the guard at his booth, day 9.
  `robber.clip.webp`: the robber in his alley, seen from the side, where the breath alone shows.
- `aside-and-warning.webp`: looking aside beside the raised hand, four times as large and, under it, at the size of a phone.
- `stands_guard.json`, `stands_robber.json` and `stands_policeman.json` are written beside the pictures by a render and not kept.
- `stands.py`: renders the pictures. `guards_rig.gd`: finds the men in a running game, puts the camera on them and counts their redraws.
  `pictures.py`: cuts the clips and lays the sheet.

**The clips run at the game's own pace**: `--write-movie` at 60 pictures a second, every third shown for 50 ms, 12 s each.

## The commands

```sh
tools/render-models.sh --check guard robber policeman     # runs stands.py among his other scripts
# guards_rig.gd copied to build/ and named in the worktree's own override.cfg: [autoload] GuardsRig="*res://build/guards_rig.gd"
WHO=posted UNTIL=500 QUITS=1 godot --path . --resolution 1280x720 --write-movie DIR/f.png --fixed-fps 60 -- \
  --player-view --no-focus-pause --no-save --no-telemetry --invincible --parent mother --no-title --seed 4242 --day 13 --spawn event:roadblock
uv run --with pillow python pictures.py clip --frames DIR --beside DIR-BEFORE --from 250 --box 500 330 790 650 --out army-before-and-now.clip.webp
```

The others: `--day 8 --spawn event:roadblock`, box 950 60 1200 350; `WHO=hut --day 9 --spawn door`, box 540 150 760 400; `WHO=robber --day 6
--spawn event:alley_robbery`, box 540 180 760 440.

## The pictures

228 of them, 73 of the guard, 134 of the policeman and 21 of the robber, on his own canvas each. `stands.py` renders the plain standing picture too and stops
unless it is the game's to the last pixel, and his own script's checks run on every pose: a western picture is the eastern one mirrored but for one
pixel (the guard) or 10.6 of 255 (the robber), and no leg shows through a coat. A breath changes 107 to 294 of a picture's pixels, a turned head 38 to
110, the weight on one leg 227 to 502, and the policeman's blink 3 to 8.

**Download:** the men's page as the game carries it, 3,111,384 bytes before and 3,318,768 now, 207 KB more. **Memory:** 0.87 MB more, the 228
pictures' own boxes at four bytes a pixel; the page is 1673 by 2014.

## Redraws and time

Eight men in view at one crossing on day 13 (`WHO=posted UNTIL=720 QUITS=1`, `--headless --fixed-fps 60`, 20 s): **8.4 redraws a second, 0.75 to 1.35 a
man, and none before.**

The time is measured inside one running game, the motion stopped and going in turn for 60 frames each (`TURNS=1 UNTIL=1920`, 1710 frames a
side, a load of 13 to 18 on 24 cores), since two runs of the game differ by more than the motion could cost. The middle frame, in ms:

| Game | Stopped | Moving |
|---|---|---|
| 1 | 4.335 | 4.311 |
| 2 | 3.929 | 3.896 |
| 3 | 4.375 | 4.292 |
| 4 | 3.846 | 4.196 |

No cost can be told. A first version, which worked out each man's picture on every frame, was the slower in four games of four, by 0.02 to 0.42 ms, so it
is worked out only when his motion has changed.
