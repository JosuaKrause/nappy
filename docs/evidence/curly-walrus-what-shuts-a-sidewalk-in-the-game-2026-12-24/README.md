# What shuts a sidewalk, in the running game

For step 1 of the queue entry curly-walrus: the five things that fill a sidewalk from the houses to the curb, as the game
itself puts them down and draws them.

**Claim.** On day 1 of seeds 1 to 10 both sidewalks of the street straight on, where the tutorial's route turns, are shut by
something as wide as its sidewalk; the two at a dug-up sidewalk go round in 10.8 seconds.
**Limits.** The crowd is taken off and she is put down by the probe, so how near she stands says nothing about where a body
stops her. Daylight alone.

| Picture | What it shows |
|---|---|
| `where-she-is-to-turn-day-1.webp` | Seeds 1 to 10, left to right and down: the two sidewalks straight on at the route's last turn |
| `two-chutes-each-from-a-window.webp` | Seeds 3 and 5: a dumpster on the upper sidewalk, its chute hung from a window that is there and beside the house's door |
| `crew-digging-street-across.webp`, `crew-digging-street-up.webp` | The site with its crew, seed 4242, one round of 10.8 seconds, a picture every 100 ms |

Everything at the size the game shows it at 1280 by 720. Made with `tests/probes/curly_walrus_day_one_mouths.gd` (`SEED=1` to
`10`) and `tests/probes/curly_walrus_what_shuts_a_sidewalk.gd` (`CLIP=216 ROW=construction ONLY=upper` and `left`), on the
code of 49ef3aea0801b2d27c4da9a2e177e2dba1e5a344. The two clips are of 56f26be530c453736a81d7ba1b7e948c87a7ef5b, before the last
change to where a stall stands in an alley, which draws no site and no crew.
The probe at those commits writes a picture each 100 ms of the site's clock, so each clip is the first half of its 216
captures, one round.
