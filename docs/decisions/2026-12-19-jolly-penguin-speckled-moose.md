# jolly-penguin — Whoever stands at a barrier, and the robber who waits, has a small motion · 2026-12-25

The first step of the entry's item is built: its rows 17 (the guard at a checkpoint's booth), 19 (the men posted at a roadblock) and 20 (the
robber who waits), and of 27 the policeman who stands with free hands. The entry stays open for the animals and the other people.

## What the player asked

- "that you wanted them to move a little stays open. -- it's a general rule that living entities should have some form of movement or
  animation. And also for some non living things" (inbox #2880; the first sentence is the page of pictures' own, of the men at the police's
  and the army's barriers): every man who stands at a barrier moves a little.
- "all of them should have some motion or animation. even if it's just a blink or something. it looks weird if there is no motion at all"
  (inbox #2418 in speckled-marmot): nobody of them is in one picture for longer than a breath.

## Who stands at a barrier

| Who | Where | Days |
|---|---|---|
| the policeman | one at each end of a roadblock, the police's concrete, on the street and at an alley's mouth | 7 and 8 |
| the guard | the same posts, at the police's concrete, and on the region's wall one on each side of each sidewalk | 9 to 12 |
| the guard | the same posts at the army's fence on its wall | 13, 14 and the escape |
| the guard | beside each booth of a region's door | from 9 |
| the policeman | day 12's cordon round a park: the two who put the barrier up carry its poles, the ones who lead people out have free hands | 12 |

Nobody stands at the closed street's barricade, the works' fence, the crash or the fallen front.

## What was built

A breath (chest, arms and head a pixel down and up), the weight on one leg and the other over both, now and then the head turned 28
degrees to a side with the body and feet as they were, and the policeman's eyes shut for 0.17 s. 228 pictures from the men's own models, at
the pose of their standing pictures; that pose rendered again is the game's picture to the last pixel, and no foot moves in any other. The
long shadow stays.

- **One motion, not a third.** `StandingMotion`, the crowd's, serves them: somebody who stops, does something else and stands again, told
  the time and nothing else, begins each stand in the plain pose. `ParkPersonClock` is of somebody at rest all day who begins part of the
  way into it, with ways of sitting and playing; only its lengths are taken, as the crowd takes them. New in `StandingMotion` are a blink,
  a head that can be kept ahead, and `follow()`, for whoever is asked by a clock and not on every tick. It is in `src/world/`, below all who use it.
- **What may be read as a warning.** The orchestrating session decided, open to the player's overturn: the guards and the policemen have breath,
  weight and look; the robber, who faces her while he waits, breath and weight; the charging dog and the cat the breath alone. The rule had said a
  breath alone for all of them. The look comes by a clock that never hears where she is, and never while he warns, has noticed her, stands with
  her through a stop, or after his partner set off. Beside the raised hand it is told apart at a phone's size in every way he faces.
- **What he does next cuts in at once**, his raised hand, his run, his walk, from any picture.
- Where they stand, see and hit is untouched.

**Rejected:** one breath and no more (a pixel, the least the player would see); a look for the robber; a shadow for each pose (the feet are
the same); the head as a picture of its own over the body (fewer pictures, but the head sways with the weight, and the page grows by little).

## What it costs

The download grows by 207 KB (the men's page, 3,111 to 3,319 KB). The redraws, the time and the clips are in
[the record's evidence](../evidence/jolly-penguin-the-guards-who-stand-2026-12-25/README.md). No phone has run it.

## Left open

The officer who carries the barrier's poles stands as he is: his pictures come from another script, with an arm of its own laid over him (the
item's row 27). He comes with the game's rewrite in Rust (inbox #2897 in calm-ibis).
