priority: now

# snowy-ferret — Everything moves slower up and down the screen, so feet stay planted · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-spry-lynx.md`), said in the session chat in answer to the question whether the walk where the feet do not slide (clip C) is a yes. Direct quote: "We could do different speeds for different directions. Ie take the expected speeds and shrink their vertical axis. Can be a general transformation so nothing behaves differently" (inbox #2502 in spry-lynx). Then: "With the regular tiles vertical distances are now shorter anyway", "We could update distances, too. So blocks would look rectangular? Does that look right?" and "are you sure your C clip doesn't slide? is the model sliding?" (the same note).

**Read as** (the assistant's reading, not the player's words):
- Everything that moves keeps its speed going sideways and goes slower on the screen going up and down, by the share the camera shortens the ground there. It is one general rule, applied in one place, and not a speed table for each thing.
- "nothing behaves differently" is the goal: a walk, a chase, a warning or a noise plays the same whichever way it runs, and a standing foot stays put at one step rate in every direction.
- With "We could update distances, too" the player raises changing the game's distances with the speeds, blocks that are less deep among them, and asks whether that looks right. Nothing is decided.

**Proposed, not asked for** (the assistant's picks, told to the player in the chat, open to their overturn; the numbers are the assistant's):
- **One rule for speeds and distances alike.** How far a noise, a warning or a chase reaches is measured on the ground, so on the screen it is shorter up and down than sideways. With the speeds alone, she would be in a noise about one and a half times as long going up or down, and a car's horn would come at another time than sideways. The plainer alternative is the speeds alone.
- **The share.** About 0.64 of the speed going up and down: the camera of the street, the cars and the ground looks 40 degrees down, where the ground shows at 0.643 of its depth.
- **The blocks stay as the player chose them** ("okay, let's do 2 tiles both directions, 10 tiles long", inbox #2369 in spotted-lark); how much longer her walks get is measured, and the day gets more time if it needs it. At 0.64 a crossing takes 1.6 s going up and 1.4 s sideways, a block and its street 9.5 s against 6.6 s. The pictures of pull request #2503 recommend less deep blocks instead, 256 px (below); the player has answered neither.
- **More pictures to a walk's cycle**, 32 held, with the slower speed (below).

**What it replaces**, named so that it is not an overturn nobody sees, each only if the pick stands:
- The signed plan of the new streets, curly-marmot's plan, section 4: "A px costs the same up the screen as across it."
- leafy-stork's step rate for each direction (clip C: the steps quicker going up and down), which this rule makes unneeded.
- The one step rate of today is the player's pick, "1.7 (b) looks good" (inbox #2214 in woolly-lemur). This rule keeps one rate in every direction; the rate at which her current model's foot stays put going east is not 1.7 (the assistant's figures: 1.96, pull request #2504).
- The player's "there should only ever be one speed (plus a second via running)" (PLAYTEST-27) is read as holding: on the ground there is still one walk and one run.

**Where it meets azure-elk** (the timings and the noise scale with the city): its signed noise is a circle on the screen, the orchestrating session's pick, a quarter larger than today's (`Tuning.NOISE_REACH_SCALE`). Distances measured on the ground make that circle shorter up and down the screen. The player's words on noise allow a shape that differs by direction ("We can make the noise not travel as far over the street or only in a certain direction and less so in another direction", inbox #2389 in jolly-otter). Which of the two holds is not decided here: the design states it, and whichever lands second measures the peaks on what the first built.

**Open, for the player.** Neither question blocks the design, and the pictures and clips are shown and unanswered:
- **Should blocks be less deep, so that they look rectangular?** Pull request #2503 shows the four blocks round a crossing at 320 px deep (the plan), 256 and 208. Its pick is 256: her home loses its top floor and two rows of houses keep their alley under thin bare roofs; at 208 the second row of houses and its alley go too. A block and its street going up at 0.643 of her speed takes 9.5, 8.4 and 7.6 s, against 6.6 s sideways (worked out, not measured). A block less deep cuts every house lot and park again and changes the player's "10 tiles long" in one direction.
- **Is one of the walks of pull request #2504 a walk whose foot stays put for you, and which?** It shows 8, 16 and 32 pictures a cycle with the foot measured in every frame. Its pick is 32 pictures with her drawn exactly where each picture belongs, which keeps the foot within 0.5 px; the price is four times the walk's room on the picture sheets, doubled again by the sixteen ways of polite-raven, and a body that moves a little less evenly.

**The camera angle of the walking people's pictures.** The mother's, the father's and the policeman's models are rendered from 25 degrees down, where a step up the screen shows at 0.423 of its length and not 0.643, so at 0.643 of the speed their standing foot does not stay put at the rate of going sideways: going north at 59 px a second hers needs 2.97 cycles a second (the assistant's figures, pull request #2504). Two ways round it, neither settled: their walk up and down rendered from 40 degrees, or a longer stride at 25. **The crowd's pedestrians are rendered from 40 degrees** (`docs/evidence/speckled-magpie-blender-walker-2026-12-13/walker.py`), so this does not hold of them, although the assistant's note on the inbox says "people" without telling them apart (the filer's reading of the scripts).

**Context.** The clip C that leafy-stork describes slides: a walk is eight pictures to a cycle of two steps, and she moves smoothly while a picture is held, so the standing foot is dragged along until the next picture and then jumps back, about 6 px going sideways and 4 going up or down in that clip, and the same in the game, for her and for the pedestrians (the assistant's finding and figures). The model's own poses hold the foot within half a pixel.

**Items.**
1. [the-design-of-one-rule-for-speeds-and-distances.md](the-design-of-one-rule-for-speeds-and-distances.md)

**The band `now` and the place are the filer's proposal**; the player named no band. `now` because the words change how everything that moves moves and leafy-stork waits on it. **It waits for golden-pelican's step G**, the switch to the new streets, which are "most important for now" (inbox #2475 in lilac-hedgehog), and not for the whole of that entry, so there is no `after:` line. It goes before the steps that measure timings (curly-marmot's plan, T1, the day's clock, and T3, the noise peaks), since the rule changes what they measure and they would be measured twice.
