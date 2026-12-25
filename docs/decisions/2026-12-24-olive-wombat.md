# olive-wombat — The halo leaves out who cannot reach her · 2026-12-25

For the lag on the phone ([grassy-pelican](../playtests/2026-12-24-grassy-pelican.md), inbox #2808: "but also
later starts lagging again"). The halo's frame (`ExcitementHalo`: which things charge her and what every
caret reads) asked every live event, walker and car on every drawn frame, and on a day with a full crowd
most of those are walkers who could answer nothing. What is drawn is the same; the halo's own time is
less. The entry stays open: whether the phone runs smoothly is the player's to judge.

## What is built

- **A set of sources leaves out, before the halo asks anything of them, the ones that could answer
  nothing** (`ExcitementSources.every_source_with_anything_for()`; a set with no cheap way to tell
  answers all). The crowd's set does it for walkers (`CrowdExcitement.has_anything_for()`); the events'
  set answers all.
- **A walker is left out** when nothing he landed is still in his window, he holds no rim, and her
  course and his never come within his field's silent distance over the caret's horizon. He is told
  nobody is there, so no caret is measured from where she once was.
- **The first test is by distance and top speed alone** (her course's end, the faster of the two speeds
  times the horizon), and only somebody it lets through is asked which way he walks. His top speed is
  his own pace times the hurry she can put him in, not the fastest of his kind, since a scene recipe
  places a walker at any pace.

## Measured

A replay of the player's walk in the real main scene, headless (`tests/probes/halo_replay.gd`, seed
1362152294, 4200 frames), the unchanged build and this one in turns, three rounds, on a desktop under
load (1-minute load 5 to 10). The halo's time a frame in ms, median of each run:

| | Before | After |
|---|---|---|
| Day 1 (200 walkers) | 3.19, 2.68, 2.45 | 2.02, 1.87, 1.89 |
| Day 9 (42 walkers) | 1.28, 1.18, 1.27 | 1.07, 1.13, 1.12 |

**What is drawn is the same**: every rim held, with its strength and color, every caret and her
excitement, written for every frame, came out byte for byte the same in all six runs of each day.

Whom a frame asks, on average: of day 1's 200 walkers the distance test lets 39 through to be asked
their velocity, and 4.5 are asked in full; of day 9's 42, 9 and 1.5. The 23 cars and 38 events of day 1
are all asked.

What each part of the pass cost on the unchanged build, day 1, in ms a frame (the parts run one after
another by a throwaway probe, at load 10, so the sum is above the whole pass): listing the sources 0.12,
picking by contribution 0.38, what has landed 0.16, telling her motion 0.08, telling where she is 0.08,
the projection and summing its series 1.59 (of it the 40 events about 0.44), telling the horizon and
looking for a rim 0.25.

## Not built, and why

- **A list made once a tick and kept for the frames between.** A frame of the player's record takes
  longer than a tick (olive-wombat's measurement), so on the phone there is no frame between to save.
- **Leaving out cars.** A car's doubled caret is a claim about its own course, and the car asks its
  caret on the tick from what the halo last told it, so a car told nothing could put its caret up a
  tick late. There are few of them.
- **Leaving out events**, for the same reason about their carets' motion and totals. An event's
  projection asks its row's field reach afresh every frame, though the row never changes; keeping it is
  the next saving in this pass, not measured apart.
- **A distance from where she stands, by the two top speeds added.** It leaves out 49 of day 1's 200
  walkers, where the distance from the end of her course leaves out 161: the crowd is kept round her,
  and in the horizon she and a walker can close more than the half-width of the box it is kept in.
