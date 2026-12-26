priority: now
after: 2026-12-25-sandy-bunny

# spotted-stork — Bins that fill and overflow as the city falls apart · filed 2026-12-19

**The player's words** (the playtest file is `docs/playtests/2026-12-19-bouncy-finch.md`). Said unprompted after the new streets' pictures on the page #2231, where bins stand on the sidewalks and in the parks, direct quote: "The garbage bin can be basically empty in the beginning and once the city starts to fall apart we can have them overflow with trash" (inbox #2454 in bouncy-finch).

**Read as** (the assistant's reading, not the player's words): the bins on the sidewalks and in the parks get several states, modelled like the bin is: empty or nearly so in the first days, fuller as the story goes on, and overflowing in the later ones, with trash on the rim and on the ground round the foot. The state follows the day, as the streets' other signs of decline do. It is a look: the trash on the ground does not block her way or make a noise, since the player did not ask for that. The bin itself has a body, as wide as the stroller, which the plan of spotted-moose gives it; the state alters neither the body nor anything but the picture.

**Context.** The bin is modelled in its four states, with three lay-outs of the trash on the ground (`docs/evidence/spotted-stork-the-bin-filling-2026-12-20/`). The game has the curve already: `Tuning.degradation_for(day)` is zero before day 5 and rises to 1.0 on the run's last day, and the cracked ground, the loose litter, the garbage sacks and the shuttered fronts all read it (`docs/CITY.md`, "The city degrades"). Where each bin stands is the entry spotted-moose's plan, whose step 13 (the bin stands, nearly empty) puts the bins into the game; their pictures are game art already (`art/illustrated/street-fixtures/`); the item here is that plan's step 14 and follows step 13, so that a bin is drawn once and with the day's state.

**Item.** [the-bins-in-the-game-follow-the-days-decline.md](the-bins-in-the-game-follow-the-days-decline.md): waits on step 13 of spotted-moose's plan (item the-bin-stands-nearly-empty), which puts the bins into the game.

**The band `now`** is the filer's proposal and the default for a note from playing; the player named none. The entry has no `after:` line; its item says that it waits on step 13 of the plan of spotted-moose.

**Proposed, not asked for:** the mechanism in the item, that a state is chosen by the one curve of the city's decline with a roll of its own for each bin so that two bins on a street are not in step, and that the trash round the foot is a flat picture laid with the bin. The plainer alternative is one state for the early days and one for the late ones.
