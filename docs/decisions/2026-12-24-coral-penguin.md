# coral-penguin — On a device that falls behind, the world slows down and nobody jumps · 2026-12-24 · not from an entry

The player, on the phone (inbox #2808): "The intro camera movement is very laggy on the phone now but
then it gets better when the game starts but also later starts lagging again", and "In the middle I was
basically jumping half a block".

**What the phone's frame record showed** (seed 1362152294, day 1, 924 frames): in 84 frames, 176 to 396 ms
long, the engine ran eight physics ticks at once, its default limit. A tick there cost some 33 ms of the
33 it stands for, so catching up made each frame long enough to owe the next eight, and she moved by
eight ticks between two pictures. Why a tick costs so much there is looked for apart from this.

**Built.** `physics/common/max_physics_steps_per_frame=2`. Real time is held down to fifteen frames a
second; below that the world slows down. The frame recorder keeps day 1's opening shot too, each
row marked in the column `opening_shot`, so that the next record shows the intro; the title itself and
the fade to black before the shot are still not kept.

**What each limit would have made of the record**, which is of play and holds no frame of the intro, worked out by replaying its ticks and what each frame
cost besides them (an estimate: a tick is taken to cost the same whatever the limit):

| limit | median frame | 95th percentile | longest | most ticks at once | the 72 s of the world take |
|---|---|---|---|---|---|
| 8 (the engine's) | 38 ms | 298 ms | 389 ms | 8 | 75 s |
| 3 | 56 ms | 145 ms | 209 ms | 3 | 82 s |
| 2 | 63 ms | 115 ms | 173 ms | 2 | 89 s |

In the stretch where she jumped, a frame of about 310 ms becomes one of about 111 ms at two (nine
pictures a second and not three, the world at some 60% of its speed) and about 144 ms at three.

**What follows the world's time.** Measured on the engine, held up for 300 ms a frame at each limit: a
tick's delta, `_process()`'s delta, a tween and a scene timer all leave out the same seconds, so
the clocks of play agree. Everything under `src/` that counts by the machine's clock (`Time`) was read:
the timing of a press, the title's restart guard, the return window, the save's flush, a rig's limit, the
work budgets and the logs, none of it a promise to her. The run log's `frame` and `spike` lines took a
frame's length from the delta, which the limit cuts to 100 ms at most; the observer now measures it on
the machine's clock, starting over after a pause. The game has no sound yet. Day, crowd, events,
door, opening shot and escape count ticks; HUD lines, badges, halos, fades and animated scenery count the
frame's delta. A slower world gives her more real time for each warning, never less.

**Rejected.**
- *Three.* It keeps real time down to ten frames a second, but the frames are longer and she moves half as
  far again at once.
- *One.* It would slow the game on every phone drawing fewer than thirty frames a second, which the
  phone's median frame of 41 ms in jolly-trout is.
- *A limit in code, for the page alone.* A desktop's hitch gains from it too: it costs a moment of the
  world and no jump.

M159-12 left the catching up to the engine; this replaces that, and the tick stays at thirty.

**Known limit.** A rig's `--after N` counts seconds of the world, as before, so on a machine drawing fewer
than fifteen frames a second it takes longer, while its own limit (N and fifteen seconds) is the wall
clock's. Movies run at a fixed frame length and are not limited.

*The orchestrator's pick, open to the player's overturn:* two rather than three.
