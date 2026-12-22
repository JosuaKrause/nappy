priority: now

# snowy-ferret — Everything moves slower up and down the screen, so feet stay planted · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-spry-lynx.md`), said in the session chat in answer to the question whether the walk where the feet do not slide (clip C) is a yes. Direct quote: "We could do different speeds for different directions. Ie take the expected speeds and shrink their vertical axis. Can be a general transformation so nothing behaves differently" (inbox #2502 in spry-lynx). Then: "With the regular tiles vertical distances are now shorter anyway", "We could update distances, too. So blocks would look rectangular? Does that look right?" and "are you sure your C clip doesn't slide? is the model sliding?" (the same note).

**Read as** (the assistant's reading, not the player's words):
- Everything that moves keeps its speed going sideways and goes slower on the screen going up and down, by the share the camera shortens the ground there. It is one general rule, applied in one place, and not a speed table for each thing.
- "nothing behaves differently" is the goal: a walk, a chase, a warning or a noise plays the same whichever way it runs, and a walk has one step rate in every direction. A standing foot stays put going sideways; up and down the screen the player allows a little sliding (below).
- With "We could update distances, too" the player raises changing the game's distances with the speeds, blocks that are less deep among them, and asks whether that looks right. Their later words settle the two: the distances are a setting to try, and blocks do not get less deep (below).
- In "With the regular tiles vertical distances are now shorter anyway", "regular" is read as the rectangular tiles of the new streets, not square ones.

**Proposed, not asked for** (the assistant's picks, told to the player in the chat, open to their overturn; the numbers are the assistant's):
- **One rule for speeds and distances alike.** How far a noise, a warning or a chase reaches is measured on the ground, so on the screen it is shorter up and down than sideways. With the speeds alone, she would be in a noise about one and a half times as long going up or down, and a car's horn would come at another time than sideways. The plainer alternative is the speeds alone.
- **The share.** About 0.64 of the speed going up and down: the camera of the street, the cars and the ground looks 40 degrees down, where the ground shows at 0.643 of its depth.

**What it replaces**, named so that it is not an overturn nobody sees, each only if the pick stands:
- The signed plan of the new streets, curly-marmot's plan, section 4: "A px costs the same up the screen as across it."
- leafy-stork's step rate for each direction (clip C: the steps quicker going up and down), which this rule makes unneeded.
- The one step rate of today is the player's pick, "1.7 (b) looks good" (inbox #2214 in woolly-lemur). This rule keeps one rate in every direction; the rate at which her current model's foot stays put going east is not 1.7 (the assistant's figures: 1.96, pull request #2504).
- The player's "there should only ever be one speed (plus a second via running)" (PLAYTEST-27) is read as holding: on the ground there is still one walk and one run.

**Where it meets azure-elk** (the timings and the noise scale with the city): its signed noise is a circle on the screen, the orchestrating session's pick, a quarter larger than today's (`Tuning.NOISE_REACH_SCALE`). Distances measured on the ground make that circle shorter up and down the screen. The player's words on noise allow a shape that differs by direction ("We can make the noise not travel as far over the street or only in a certain direction and less so in another direction", inbox #2389 in jolly-otter). Which of the two holds the plan states: a noise is measured by the share of distances, and azure-elk's noise step (T3) measures the peaks on what ships. azure-elk also rules that what chases her and the last day's explosion keep their reach (the orchestrating session's pick, open to the player's overturn); the plan measures a reach by the share of distances, which makes those shorter up and down the screen too.

**The shares are settings, tried by playing.** The player's words (the playtest file is `docs/playtests/2026-12-21-olive-hawk.md`): "structure your code in a way that we can easily change those things to play around. tile size width/height. speed vertical/horizontal. distances vertical/horizontal", and "if the code is flexible enough then I can actually try it out by playing instead of guessing from mock ups" (inbox #2514 in olive-hawk). Read as: the share of the speeds and the share of the distances up and down the screen are two numbers given when the game starts, apart from each other, held in one place. The 0.643 above is where a trial starts, and the player says by playing which two they want. Which two ship is open until then.

**Blocks do not get less deep**: "the block sizes need to be bigger to fit some reasonable house size" (inbox #2506 in olive-hawk). How deep they are is the entry downy-bunny's, and the rule holds at any depth.

**Which walk** is answered: sideways 32 pictures, and up and down the screen "all three look good to me" with a little sliding allowed (inbox #2515 in olive-hawk); the entry leafy-stork has it.

**The camera angle of the walking people's pictures.** The mother's, the father's, the policeman's, the guard's and the robber's models are rendered from 25 degrees down, where a step up the screen shows at 0.423 of its length and not 0.643, so at 0.643 of the speed their standing foot does not stay put at the rate of going sideways: going north at 59 px a second hers needs 2.97 cycles a second (the assistant's figures, pull request #2504). The player allows a little sliding up and down the screen (inbox #2515 in olive-hawk), so their pictures stay as they are. **The crowd's pedestrians are rendered from 40 degrees** (`docs/evidence/speckled-magpie-blender-walker-2026-12-13/walker.py`), so this does not hold of them, although the assistant's note on the inbox says "people" without telling them apart (the filer's reading of the scripts).

**Context.** The clip C that leafy-stork describes slides: a walk is eight pictures to a cycle of two steps, and she moves smoothly while a picture is held, so the standing foot is dragged along until the next picture and then jumps back, about 6 px going sideways and 4 going up or down in that clip, and the same in the game, for her and for the pedestrians (the assistant's finding and figures). The model's own poses hold the foot within half a pixel.

**The plan.** [plan.md](plan.md), signed by two planners: one rule in one object, five builds and the pick. Where it says more than the picks above (a share from 0.4 to 1, the lengths that stay as seen), the plan holds, and each of its picks is open to the player's overturn. What it was made from is `docs/evidence/snowy-ferret-plans-2026-12-21/`.

**Items.**
1. [she-walks-by-the-share-of-speeds.md](she-walks-by-the-share-of-speeds.md)
2. [a-noise-reaches-by-the-share-of-distances.md](a-noise-reaches-by-the-share-of-distances.md)
3. [the-crowd-and-the-traffic-go-by-the-share-of-speeds.md](the-crowd-and-the-traffic-go-by-the-share-of-speeds.md)
4. [whoever-walks-or-chases-keeps-his-seconds.md](whoever-walks-or-chases-keeps-his-seconds.md)
5. [the-nearest-place-is-the-nearest-to-walk.md](the-nearest-place-is-the-nearest-to-walk.md)
6. [the-pair-the-player-keeps-ships.md](the-pair-the-player-keeps-ships.md)

**The band `now` and the place are the filer's proposal**; the player named no band. `now` because the words change how everything that moves moves. **It waits for golden-pelican's step G**, the switch to the new streets, which are "most important for now" (inbox #2475 in lilac-hedgehog), and not for the whole of that entry, so there is no `after:` line. **The steps that measure timings wait for the rule's build and the pick that ships** (the orchestrator's pick, written by the assistant, open to the player's overturn): T1, the day's clock, and T3, the noise peaks (curly-marmot's plan), since the rule changes what both measure. **What it costs:** no release is cut from step G until T3 is in, so the next release waits for the rule too, and the day keeps today's clock on the longer streets until T1. The vehicles at real size (H to K) and T4 (the lengths along the city) do not wait: T1 stands after them in sandy-penguin's plan, and none of them reads what it sets. The alternative is to measure T1 and T3 first and both again after the rule.
