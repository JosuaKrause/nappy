priority: now

# coral-rabbit — She walks faster on the bigger city · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-dappled-heron.md`), said after a first run of the trial branch `trial-sizes-and-speed`. Direct quote: "the movement speed can be faster since everything is bigger now" (inbox #2531 in dappled-heron).

**Played since** (the playtest file is `docs/playtests/2026-12-21-fluffy-koala.md`), direct quotes: "the horizontal and vertical block walking time should be the same even if they're visually not the same size", and, after a run, "with 1.35 I feel going up takes 1s longer than sideways" (inbox #2565 in fluffy-koala). **That run did not have 1.35**: the command had come apart over two lines, so she walked at today's speed, the same up and across, on blocks of 10 by 12. There the side of a block takes 3.5 s across and 4.2 s up, 0.7 s longer, which is the difference the player felt. Then they played the trial branch with 1.35 in force, once as fast up and down as sideways and once 1.1 times as fast up and down, and were asked which two numbers feel right, direct quote: "the up down in the second one is noticably faster I think it made vertical blocks shorter time wise. I do like the overall horizontal speed though." (inbox #2566 in fluffy-koala).

**Read as** (the assistant's reading, not the player's words): **she walks 1.35 times as fast as today, about 124 px a second, as fast up and down the screen as sideways.** The second run was too quick up and down; the speed sideways, which was the same in both, is right.

**The first words could be read in more than one way**, and the run has settled them on the first. The assistant's readings, not the player's words:
- She walks faster than today's 92 px a second, in every direction. The one that holds.
- She walks faster than in the run they had just played, which had `--up-the-screen 0.643 1`: up and down the screen she went about 59 px a second there, and 92 sideways. That share is gone: she goes as fast up and down as sideways (the entry snowy-ferret), so at 1.35 times it is about 124 both ways.
- "Movement speed" means everybody's, the people's and the cars' with hers.

**It waits on nothing**: the pace is settled, and how it plays is judged in the game.

**What the pace is measured against.** A block and the street beside it, crossed going sideways, take her 6.6 s on the new streets at today's speed (a block of 320 px and a street running up the screen of 288), where the old city took 4.9 (256 and 192).

**What it means:**
- **1.35 times today's speed**, the assistant's pick in the trial and now the player's ("I do like the overall horizontal speed"), gives the 4.9 s again going sideways; up and down the screen a block of 12 tiles and its street take 5.0 s (384 and 240 px). In the trial the flag `--her-speed` multiplied her walk and her run and nobody else's speed.
- **How close it is to the pursuers:** from about 1.41 times she outwalks what chases her at 130 px a second (the dog that charges, the robber and the other pursuers). A pursuer is also held to at least 20 px a second more than her walk, so already at 1.35 those at 130 px a second are only 6 faster than she is, and they have to be quicker or that margin smaller.

**What it replaces**, named so that it is not an overturn nobody sees: the signed plan of the new streets keeps her speed at 92 px a second (curly-marmot's plan, section 4). The player's "there should only ever be one speed (plus a second via running)" (PLAYTEST-27) holds: there is still one walk and one run.

**What else it meets.** snowy-ferret (how fast things go up and down the screen is a setting, and it stays at 1) takes its share of whatever her speed is. The entry azure-elk, the timings and the noise scaled with the city, has steps still to measure the day's clock and the noise peaks, and both measure with her speed.

**The band `now`** is the filer's proposal for a note from playing; the player named none.

**Items.**
1. [she-walks-at-the-pace-the-player-picks.md](she-walks-at-the-pace-the-player-picks.md)
