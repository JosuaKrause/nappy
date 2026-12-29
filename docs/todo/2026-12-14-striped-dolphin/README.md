priority: later
after: 2026-12-29-leafy-quail

# striped-dolphin — The zoom flag does not widen her camera · filed 2026-12-14

**It is about the old game** (a flag of the old game), which gets no more work: it closes when that code goes (leafy-quail), unless the game in Rust has the same.

**What it is:** a defect of a developer's flag, found while pictures were taken for the pull request #2351 (the resistance's tags on the walls). No player's words ask for it, and nothing in play is touched.

**Context.** The README's table of flags says `--zoom <factor>` scales the camera's zoom, "`0.5` shows twice as much each way". This capture came back framed as it is without the flag:

`tools/shot.sh out.webp 3 --seed 4242 --day 8 --tasks 8 --zoom 0.25 --invincible --no-save`

The flag is applied once, in `DevRig.setup_follow_camera()`, which multiplies the zoom of whichever camera is current at that moment. Whether another camera is current then, or something sets her camera's zoom afterwards, is not known: the cause was not looked for. Until it works, a picture of more than one street needs a walk or a map drawn from the run's data.

**Items.**
1. [the-zoom-flag-widens-what-a-capture-shows.md](the-zoom-flag-widens-what-a-capture-shows.md).

**The band `later`** is the filer's proposal.
