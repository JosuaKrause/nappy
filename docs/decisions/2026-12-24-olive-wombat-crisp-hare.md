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
  course and his never come within his field's silent distance over the caret's horizon. He is not told
  where she is that frame and keeps the point he was last told, which only a caret reads and only a car
  draws one; the question itself writes nothing.
- **The first test is by distance and top speed alone** (her course's end, the faster of the two speeds
  times the horizon), and only somebody it lets through is asked which way he walks. His top speed is
  his own pace times the hurry she can put him in, not the fastest of his kind, since a scene recipe
  places a walker at any pace.

## Measured

A replay of the player's walk in the real main scene, headless (`tests/probes/halo_replay.gd`, seed
1362152294, 2100 ticks, 4200 drawn frames a day), `main` at 5b795743f and this change in turns, three
rounds, on a desktop at a 1-minute load of 4 to 6. The walk, the commits and the way to run it again are
in [the evidence folder](../evidence/olive-wombat-halo-walk-2026-12-25/README.md).

**Day 1's replay loses its day** (LOST_CRYING) at tick 814: 1626 of its 4200 frames are play, and the
other 2574 are a stopped world with her still carried along the walk. **The day 1 figures here are of the
played frames.** Day 9 is played to its last tick.

The halo's time a frame in ms, median of each run:

| | Before | After |
|---|---|---|
| Day 1 (200 walkers), the 1626 played frames | 2.17, 2.58, 2.38 | 1.58, 1.52, 1.53 |
| Day 9 (42 walkers), 4200 frames | 1.15, 1.20, 1.25 | 1.10, 1.14, 1.07 |

**What is drawn is the same**: every rim held, with its strength and color, every caret and her
excitement, written for every frame, came out byte for byte the same in all six runs of each day. Of the
played frames that is 1626 on day 1 (858 rims and 132 carets written) and 4200 on day 9 (1906 rims and
152 carets); day 1's frames after the loss are alike too, and show only that the stopped world is.

Whom a played frame asks, on average: of day 1's 200 walkers the distance test lets 44 through to be
asked their velocity, and 5.4 are asked in full; of day 9's 42, 9 and 1.5. All cars and events are asked
(5.6 and 34 a frame on day 1, 8 and 26 on day 9).

What each part of the pass costs on `main`, day 1's played frames, in ms a frame (the parts run one after
another by a throwaway probe in the halo's place): listing the sources 0.13, picking by contribution
0.39, what has landed 0.14, telling her motion 0.08, telling where she is 0.07, the projection and
summing its series 1.67 (of it the events 0.80), telling the horizon and looking for a rim 0.30.

## Not built, and why

- **A list made once a tick and kept for the frames between.** A frame of the player's record takes
  longer than a tick (olive-wombat's measurement), so on the phone there is no frame between to save.
- **Leaving out cars.** A car's doubled caret is a claim about its own course, and the car asks its
  caret on the tick from what the halo last told it, so a car told nothing could put its caret up a
  tick late. There are few of them.
- **Leaving out events**, for the same reason about their carets' motion and totals. An event's
  projection asks its row's field reach afresh every frame, though the row never changes; keeping it is
  the next saving in this pass, not measured apart.
- **A distance from where she stands, by the two top speeds added.** On day 1's played frames it leaves
  out 42 of the 200 walkers a frame, where the distance from the end of her course leaves out 154: the
  crowd is kept round her, and in the horizon she and a walker can close more than the half-width of the
  box it is kept in.
