# grassy-beaver — Day one's route prefers a tutorial park that stays calm all run · 2026-11-29

The board question tutorial-park-stays-calm, built on the orchestrator's pick and open to the
player's overturn in play (the build-first rule, inbox #1831 in dotted-raven).

## The player's ask

Signs at junctions only where they can stay true across all days, used sparingly, and a park
relatively close (curly-moose #819). The merged signs (`ParkSigns`, record grassy-beaver-round-elk)
stand in 76 of 144 runs, since a sign beside a park the run may requisition would turn false the day
it does.

## The pick, and the options

- **Built: prefer a park that stays calm all run.** `TutorialRoute.for_city()` tries the routes
  whose park stays calm at every step of its arc (`TutorialRoute.stays_calm_all_run()`, the question
  `ParkSigns` asks too) first, then, where none holds, the routes it took before: six streets before
  seven, a park or a calm zone before a square or a courtyard. A city is never left without a route
  for it, so the redraw (record fluffy-plover) judges the same cities.
- **Not built: keep the nearest park**, which leaves 68 of 144 runs without a sign, 24 of them on the
  swing park.
- **Not built: a sign in those runs too**, ruled out by the player's condition.

## Measured

`tests/probes/calm_park_signs.gd`, headless, with the nearest park kept (the search with no
preference) against the preference:

| | 144 seeds | 401 seeds (1 to 400 and 166299) |
|---|---|---|
| runs with a sign, nearest park | 76 | 208 |
| runs with a sign, preference | 125 | 342 |
| runs whose route changes | 49 | 134 |
| of them on seven streets, one lesson street empty | 18 | 37 |
| of them on a square or courtyard instead of a park | 15 | 36 |
| the swing park as tutorial park, before / after | 24 / 7 | 70 / 15 |

The 401 seeds hold the 11 whose first city has no route; the redraw gives those another city, so the
count is of first cities. The swing park stays the tutorial park only where no route holds another.
The brief's 19 runs on the longer route counts one the nearest park already put on seven streets;
the probe counts the routes that became longer.

## Where it lives

`TutorialRoute.for_city()` runs the search in two passes (`_Chooser.choose(length, calm_only)`);
the street facts are kept across them. `ParkSigns` reads the same `stays_calm_all_run()`, so the
route's preference and the signs' condition cannot disagree. `docs/CITY.md`, "Guarantees", says it.
`tests/test_tutorial_route.gd` holds the preference on three seeds whose nearest park may be taken
and the fallback on two whose city holds no calm park route.

## Open to the player's overturn

The pick itself. A tutorial park a little farther away, a square or a courtyard rather than a park
in 15 of 144 runs, and one empty lesson street in 18, are what it costs; the player's words ask for
a park relatively close and signs that stay true, and do not rank the two (curly-moose #819).
