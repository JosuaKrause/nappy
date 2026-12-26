# sandy-walrus — Cars come in from the second crossing on, and she sees one come · 2026-12-25

**The player's words.**

- "crossing the road should first be when the cars are still not there. then one crossing the road with cars." (inbox #1253 in gentle-owl): the first is the moving van's crossing, which has none; the one with cars is the delivery van's.
- "cars only spawn on the second crossing tutorial or if she leaves the tutorial route" (inbox #1253 in gentle-owl): built so, read as the second of day 1's two vans, the orchestrating session's reading, open to the player's overturn. Leaving the route lets every car in as before.
- "I think this is fine since there are no cars at that point and the crosswalk is then just a later lesson. so how it is now is great" (of the dog walker, inbox #2743 in amber-marten): no car is in her picture while he is before her, on any seed.

**Built.** While all other cars stay held, one waits at the line before the crosswalk at the delivery van, on the van's own street and out of her sight, from when she comes to the dog walker's street. It drives when she is on the last third of that street. While she is before that crossing, another is put down out of her sight once none is on its way: one at a time, so whoever stands and looks sees cars come again. Stepping off the curb or turning back ends it, and coming again begins it anew; a car already sent drives on, so who turns back may see it on the first van's street. A place that is refused is asked for again 0.25 s later (`Crowd.ASK_AGAIN_FOR_A_PLACE`), never on the next tick. All others come in when she is past the van's street (`CarFreeStart`, `Crowd.wait_with_a_car_at()`, `Crowd.send_cars_by()`, `CarsComingBy`). Before, all cars came in once she was over that crosswalk, and she crossed it with none about.

**What counts as seeing a car come** (the orchestrating session's): before she steps off the curb a car is in her picture and drives toward the crosswalk, or stands before it for her.

**Measured** with `tests/probes/sandy_walrus_cars_at_the_second_van.gd`, day 1 on 144 seeds, each walk with the day's events and the whole crowd. Nobody in it looks at a car or waits for one:

| her walk | sees a car before the curb | how long before | struck |
|---|---|---|---|
| the yellow line | 144 | 0.5 to 2.1 s | 0 |
| does what each thought says, at once and where she stands | 144 | 0.6 to 1.7 s | 0 |
| does it at the street's nearer crosswalk | 144 | 0.6 to 1.7 s | 0 |
| the line at 0.6 of her pace | 144 | 1.2 to 2.4 s | 0 |
| the line at 1.6 of her pace | 144 | 0.1 to 1.2 s | 0 |
| the line, standing 15 s at the curb | 144 | 0.5 to 2.1 s | 0 |

On no seed of any of these walks, all of them going on to the park, is a car in her picture at the first van or while the dog walker is before her, and none appears in it from nowhere. Whoever stands at the curb waits at most 8.2 s with no car coming. On `main` (at 34021799b) none had one come: 0 of the 144 along the line, 0 of 36 doing what the thoughts say.

The table was walked before the wait after a refused place. On 24 other seeds (1000 to 1555 in steps of 37, 90001 to 90792 in steps of 113), along the line, doing what the thoughts say, at 0.6 of her pace and standing 15 s, the cars she sees come, sees at the curb and sees pass are the same in number with the wait as without it; at 0.6 one seed more has a car come to a stand where she walks (15 of 24 against 14), the car of three seeds arriving a moment earlier or later.

**The baby's meter.** Its highest on the line is as on `main` over the 144 seeds: 22.3 in the middle, 43.8 at the most. For who does what the thoughts say it is 10.1 against 5.0 on the 36 seeds measured on both, and the highest of them all is 16.6 on both. The walks take as long.

**Why no other car is on the van's street.** With all cars let in on the last third of the street before, the walker who does as the thoughts say was struck on 2 of the 14 seeds walked. Traced on seed 4431: half way up the van's street the thought about the man who shouts tells her to cross. Its arrow points straight over the road, not to a crosswalk, and she steps off where she stands, into the side of a car of the ordinary traffic that is driving past her at that moment. It sounded its horn only as she stepped off, since she was on the sidewalk until then. Seed 4462's strike was at the same place and second and is not traced by itself. Whoever does as a thought says is not to be struck, so the street has no ordinary traffic while she is on it.

**What the crossing at the far end teaches now.** The ordinary traffic comes in only as she reaches it, so on the line a car is in her picture there on 29 of the 144 seeds, where `main` had one on all 144. It was the first crossing with cars; now the van's is, and this is on most seeds one more crossing and no lesson of its own.

**A car can come to a stand on the crosswalk itself.** At 0.6 of her pace one does on 81 of the 144 seeds, since she steps off just as it comes level with her. At her own pace it is an ordinary thing for whoever hesitates: after a stop of 1 to 2 s on the way up to the curb one often does, and so after some seconds' stand at it. Walking on without a stop, running, or after the 15 s stand it does on none. The car stands on the paint and she walks through where it stands, unhurt: none struck her on any of these walks. It is what every car does for somebody who steps out before it (`docs/MECHANICS.md`, "The traffic fairness contract"), on every crosswalk of the game, and nothing of it is changed here.

**Tried and left.**

- All cars let in earlier, with none put down for the crossing: 2 of 12 seeds had one come in time, since a car that comes back at the edge of the crowd's box takes any street and is five seconds away.
- The waiting car held to the crowd's own courtesy: 2 of 9, since it stands for whoever of the crowd steps out next, below the edge of her picture. The people at that curb let it go at once.
- All cars let in on the last half of the dog walker's street: a car came on all 144 seeds, but often came to a stand on the crosswalk where she walks.

**Proposed, not asked for,** each open to the player's overturn: that one car comes at a time; that the van's street has no other until she is past it.
