# Both games at one step of the game

**The claim:** `tools/shot.sh --exact` (the old game) and `tools/game.sh shot --png` (the new one) with the same words give the same moment, near enough to the pixel that what is left differs for a reason that can be named. So the two games can be compared picture by picture. **Its limits:** two moments of one city, at three shapes of the screen, and a third moment looked at once. Not every scene or event, which is the comparison this tool is for.

**Where:** commit fbc9111793faca7865e8506e3aa60375a9a37aee, `refs/pull/3078/head`. Linux; the old game drawn by Godot 4.7 through OpenGL on a graphics card, the new one by headless Chrome on the processor. Made 2026-12-28.

**How:** seed 4242, 60 steps after she can walk (2 s), each command with the other's words. An upright phone is `RESOLUTION=720x1280` and `--touch`, one held across `RESOLUTION=1560x720` and `--touch`, and the desktop's window 1280x720.

```sh
tools/shot.sh --png --exact old.png 2 --player-view --seed 4242 --walk 2s3e
tools/game.sh shot --png    new.png 2 --player-view --seed 4242 --walk 2s3e
tools/shot.sh --png --exact old.png 2 --player-view --seed 4242 --day 9 --spawn arterial --walk south
tools/game.sh shot --png    new.png 2 --player-view --seed 4242 --day 9 tile=137,102 --walk south
```

The tile is the one of the old run's log, `start    doorstep (137,102)`.

## What was measured

A pixel differs where one of its three colors is more than 24 of 255 off.

| Moment | Screen | Pixels that differ | Pixels exactly alike |
|---|---|---|---|
| day 1, 2 s | desktop | 1.04 % | 73.3 % |
| day 1, 2 s | phone upright | 0.81 % | 73.4 % |
| day 1, 2 s | phone across | 1.03 % | 73.2 % |
| day 9, 2 s | desktop | 0.78 % | 70.8 % |
| day 9, 2 s | phone upright | 0.55 % | 70.0 % |
| day 9, 2 s | phone across | 0.79 % | 69.8 % |
| day 1, 4 s | desktop | 1.65 % | 76.5 % |

The rest of the pixels are off by a shade or two. **Two runs of either command gave the same bytes**: the old game's day 1 and day 9, the new game's 20 pictures of a burst, and eight stills on a machine busy with other work. One with the browser's processor held four times slower gave the bytes of one without.

On the wide screen the old game's picture is the middle 1280x720, without the black bars; the new game's has them, and they were cut off before measuring.

## What differs, and why

Of day 9's desktop pair, in shares of the pixels that differ:

- **The letters and the clock** (about half, with the bubble): the old game's are drawn by Godot's font, the new game's come from a baked sheet. The same words at the same place, their edges a part of a pixel off.
- **The meters** (a third): the thin frame round each bar lies about half a pixel lower in the new game (`meters-and-bubble-times-four.webp`).
- **The thought bubble:** the old game draws it smoothed, the new one in hard pixels. Seen in the same picture. This is the one difference of looks among these.
- **One or two walkers' steps** (a sixth): the same people at the same places, somebody's legs about two steps of the game further on. All of them had just come in at the edge she walks toward. Off the screen a walker's legs stand still in both games, and the old one asks the camera as it was last drawn whether somebody is off the screen, where the new one asks where the camera is now. That is read from both sources and fits the amount; no test was made of it.
- **The shadow under her** (a hundredth): an edge of one pixel.

**At 4 s of day 1 somebody she runs into stands about 12 px of the screen from where the old game has him** (`somebody-she-runs-into.webp`: the old game, the new one, and the new one with the mend of the branch feature-rust-the-pushed-man-stands-where-he-did). Written down step by step in the browser and in the old game's window, her place, the keys and everybody within 300 px of her are the same to the last digit for 130 steps, so it is the picture and not the play: the new game draws a push at once and whole, where the old one glides over the step. Round the two of them 18.8 % of the pixels differ, and 5.4 % with the mend.

**A pause pressed at the same second** stands after the same step in both, 30 for a press at 1 s. The old game's picture lies about 6 px further along her way behind the pause screen once that mend is in (2 px without it, where two differences meet), since the engine's camera eases on in the one picture in which the pause opens; nobody has moved. The old game's rig adds its frames up, and for a time that is a whole number of them the last digit of the sum decides which frame is meant: 1 s is a step early, 2 s and 4 s are not. So `--exact` hands each time on half a frame later.

**In the first second and a half of days 1 and 2** the new game's camera stands up to 6.5 px of the ground ahead of the old one's, after a walk down from her door that has no scene before it: every still and burst begins so, and so does the game of a player who presses at her door on day 1. At 1 s 17.0 % of the pixels differ, and 0.6 % with the same mend.

## The old game's movie does not serve

`tools/record.sh` writes a movie, and so was tried first: every person stood where the new game has them, but the whole picture lay 12 px off along her way. Godot draws nothing between two ticks while it writes a movie, and her camera then eases once a tick, where in a window it eases twice. A still of the old game from a window at its own pace stands with the new game and not with the movie, within 2 px.

## The files

Left the old game, right the new one, unless it says otherwise: `day-1-desktop.webp`, `day-1-phone-upright.webp`, `day-9-desktop.webp`, `day-9-phone-across.webp`. `day-1-what-differs.webp` is white where a pixel of the first pair differs. `a-walk-of-the-new-game.clip.webp` is `tools/game.sh burst walk 2 --from 2 --rate 10 --seed 4242 --walk 2s3e` through `tools/clip.sh --crop 320,150,640,400`, at the game's own pace: ten pictures a second, each shown for its tenth. Not kept: the other pairs, which show the same, and the raw pictures.
