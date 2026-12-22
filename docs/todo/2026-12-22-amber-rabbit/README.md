priority: later

# amber-rabbit — The load check of a deadly thing counts the stroller · filed 2026-12-22

**Nobody asked for this**: it is the assistant's finding, not the player's words, and the band `later` is the filer's proposal. Found by builders and reviewers: the one text that says it stood in step 2 of snowy-ferret (how fast things go up and down the screen is a setting), which is parked, while the work that meets it first is not.

**What happens:** when the events are loaded, a check refuses a deadly thing whose own body keeps her out of its reach (`EventDef.validate()` in `src/events/data/event_def.gd`). It counts her own body and not the stroller she pushes ahead of her. A deadly thing whose body stops her has to be checked with the stroller in front of her, or it can pass the check and still never end her day when she walks head-on into it.

**Who meets it first:** the truck that backs into a yard, whose larger model the entry brisk-toad puts into the game. By the rows' numbers she can walk head-on into it and live: the stroller stops her 50 px from its middle, outside the 46 px at which it ends the day. Nobody has played it (`docs/evidence/snowy-ferret-plans-2026-12-21/discussion/r2-opus.md`, replacement 5).

**Items.**
1. [the-check-counts-the-stroller.md](the-check-counts-the-stroller.md)
