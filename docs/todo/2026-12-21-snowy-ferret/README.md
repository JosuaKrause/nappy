priority: parked
after: 2026-12-25-sandy-bunny

# snowy-ferret — How fast things go up and down the screen is a setting, and it stays at 1 · filed 2026-12-21

**The player's last word** (the playtest file is `docs/playtests/2026-12-21-fluffy-koala.md`). Told that everyone would walk slower up and down the screen, so that the feet slide less, and looking at the houses on blocks of 10 by 12 tiles, direct quote: "so if the blocks are taller now then vertical speed should be faster not slower, no?" Shown how long a block with its street takes at a share of 0.64, 0.8 and 1, direct quote: "the horizontal and vertical block walking time should be the same even if they're visually not the same size". And told that the finished change would not go in, direct quote: "Its change was already finished.... it's just one constant now, no? if so then it should go in if we ever want to change it again" (inbox #2565 in fluffy-koala). After a run in which she went 1.1 times as fast up and down as sideways, direct quote: "the up down in the second one is noticably faster I think it made vertical blocks shorter time wise" (inbox #2566 in fluffy-koala), read as: equal is right.

**Read as** (the assistant's reading, not the player's words):
- Going up a block takes her as long as going along one. On blocks of 10 by 12 tiles a block with its street is 608 px across and 624 px up, so the same speed on the screen in every direction gives it: 4.9 and 5.0 seconds at 1.35 times today's speed. **The share of the speed up and down the screen is 1.**
- Step 1 of the plan is in the game with the share at 1, as the setting to change it by (the record snowy-ferret-plush-plover).

**What it replaces**, by the player's own later words: "We could do different speeds for different directions. Ie take the expected speeds and shrink their vertical axis. Can be a general transformation so nothing behaves differently" (inbox #2502 in spry-lynx, `docs/playtests/2026-12-21-spry-lynx.md`), which was planned with a share of 0.643. What that was for, a foot that stays where it was put down, holds going sideways through the walk in 32 pictures (leafy-stork); up and down the screen the foot slides, which the player allows a little of (inbox #2515 in olive-hawk). The man who shouts slides 4 to 6 px a step there, as the crowd's walkers do (found by review of pull request #2771). The signed plan of the new streets, curly-marmot's plan, section 4, stands as it is: "A px costs the same up the screen as across it."

**Items**, numbered as the plan's steps; its step 1, the two shares as settings of a run and her walk by the share of speeds, is built.

**Parked while the share is 1** (the assistant's pick, open to the player's overturn), since at 1 and 1 none of them changes what the player sees but the fifth, and the setting moves her walk alone until they are built:

2. [a-noise-reaches-by-the-share-of-distances.md](a-noise-reaches-by-the-share-of-distances.md)
3. [the-crowd-and-the-traffic-go-by-the-share-of-speeds.md](the-crowd-and-the-traffic-go-by-the-share-of-speeds.md)
4. [whoever-walks-or-chases-keeps-his-seconds.md](whoever-walks-or-chases-keeps-his-seconds.md)
5. [the-nearest-place-is-the-nearest-to-walk.md](the-nearest-place-is-the-nearest-to-walk.md)
6. [the-pair-the-player-keeps-ships.md](the-pair-the-player-keeps-ships.md)

One thing in the second does not depend on the share: whether she can walk head-on into the truck that backs into a yard and live. The install of the larger truck settles it, since what kills there has to reach round all of the truck that is on the sidewalk (the record brisk-toad-breezy-hare).

In the game in Rust no check finds a length that is not asked of the ground rule, so whoever takes a step there finds them by `distance_to`, `direction_to` and `length` in `game/crates/`.

What would make them worth discussing again: the player wanting another share than 1 after all. Then all of them are owed before it ships, since with her alone slower up the screen the horns, the chases and the warnings no longer fit her.

**The two shares are settings of a run**, the speeds' and the distances', apart from each other: "structure your code in a way that we can easily change those things to play around. tile size width/height. speed vertical/horizontal. distances vertical/horizontal" (inbox #2514 in olive-hawk, `docs/playtests/2026-12-21-olive-hawk.md`). The distances' share stays at 1 with the speeds' (the assistant's reading, open to the player's overturn); the player's "We could update distances, too. So blocks would look rectangular? Does that look right?" (inbox #2502 in spry-lynx) was asked with the slower speeds.

**The plan.** [plan.md](plan.md), signed by two planners, holds the rule, the five builds and what each costs, for whoever picks the parked steps up. Its picks are open to the player's overturn; where it takes a share under 1 as the one that ships, the words above hold. What it was made from is `docs/evidence/snowy-ferret-plans-2026-12-21/`.

**What no longer waits for it:** T1, the day's clock, and T3, the noise's scale and peaks (sandy-penguin's and azure-elk's plans), which were to be measured on whatever share ships. How fast she walks is the entry coral-rabbit, and how a noise reaches is azure-elk's plan, a circle on the screen.

**The camera angle of the walking people's pictures** (the assistant's figures, pull request #2504), for the same later reader: the mother, the father, the policeman, the guard and the robber are rendered from 25 degrees down, where a step up the screen shows at 0.423 of its length, and the crowd's pedestrians from 40, where it shows at 0.643. So no one share makes every foot stay put.

**The band `parked`** is the filer's proposal: step 1 is in, and only parked steps are left.
