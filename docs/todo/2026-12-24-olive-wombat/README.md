priority: now
after: 2026-12-25-sandy-bunny

# olive-wombat — On the phone the game lags and she jumps · filed 2026-12-24

**The player's words** (the playtest file is `docs/playtests/2026-12-24-grassy-pelican.md`), direct quotes, in the order said:

- "The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again. Should I create a performance profile dump" (inbox #2808 in grassy-pelican).
- "In the middle I was basically jumping half a block." (inbox #2808 in grassy-pelican).

**Read as** (the assistant's reading, not the player's words): on the phone the title's opening shot, where the camera travels the way from the park to her door, stutters; play starts smoothly and lags again later in the day; and in the worst of it she moved a long way between one picture of the screen and the next. It is a bug report from playing.

**What was measured** from the player's frame record of day 1, which is kept outside the repository (the orchestrating session's figures, not the player's words): a frame takes 46 ms in the median and up to 396 ms, the crowd's step is the largest part of it, and up to eight steps of the simulation run in one frame, which is the jump they saw.

**Beside it.** merry-walrus (the game is laggy again) is the lag on a laptop, downy-hare (the frame goes straight to the screen) is the web build's frame, and merry-lynx (a phone frame record of day 12) waits for a record of another day.

**The band `now`** is the note's.

**Items.**
1. [she-is-not-thrown-ahead.md](she-is-not-thrown-ahead.md)
2. [the-later-day-runs-smoothly.md](the-later-day-runs-smoothly.md)
