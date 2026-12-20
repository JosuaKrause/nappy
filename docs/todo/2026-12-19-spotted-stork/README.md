priority: now

# spotted-stork — Bins that fill and overflow as the city falls apart · filed 2026-12-19

**The player's words** (the playtest file is `docs/playtests/2026-12-19-bouncy-finch.md`). Said unprompted after the new streets' pictures on the page #2231, where bins stand on the sidewalks and in the parks, direct quote: "The garbage bin can be basically empty in the beginning and once the city starts to fall apart we can have them overflow with trash" (inbox #2454 in bouncy-finch).

**Read as** (the assistant's reading, not the player's words): the bins on the sidewalks and in the parks get several states, modelled like the bin is: empty or nearly so in the first days, fuller as the story goes on, and overflowing in the later ones, with trash on the rim and on the ground round the foot. The state follows the day, as the streets' other signs of decline do. It is a look: the trash on the ground does not block her way or make a noise, since the player did not ask for that.

**Context.** The bin is modelled as one picture, a round of iron slats with a steel can in it and a ring on top, half full, the same on every day (`bin_` in `square.py` of `docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/`, pull request #2433). The game has the curve already: `Tuning.degradation_for(day)` is zero before day 5 and rises to 1.0 on the run's last day, and the cracked ground, the loose litter, the garbage sacks and the shuttered fronts all read it (`docs/CITY.md`, "The city degrades"). Where each bin stands is the entry spotted-moose's, and putting the bins into the game is step R1 of the plan of the entry sandy-penguin; the second item follows that step, so that a bin is drawn once and with the day's state.

**Items.**
1. [the-bin-modelled-in-its-states.md](the-bin-modelled-in-its-states.md).
2. [the-bins-in-the-game-follow-the-days-decline.md](the-bins-in-the-game-follow-the-days-decline.md): waits on step R1 of sandy-penguin's plan, which puts the bins into the game, and on the first item. The first item waits on nothing.

**The band `now`** is the filer's proposal and the default for a note from playing; the player named none. The entry has no `after:` line: the first item waits on nothing, and the second says that it waits on R1.

**Proposed, not asked for:** the mechanism in the items, that a state is chosen by the one curve of the city's decline with a roll of its own for each bin so that two bins on a street are not in step, and that the trash round the foot is a flat picture laid with the bin. The plainer alternative is one state for the early days and one for the late ones.
