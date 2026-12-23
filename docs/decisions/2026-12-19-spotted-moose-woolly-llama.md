# spotted-moose — A lamp is lit at dusk and dark in the blackout · 2026-12-22

Step 4 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.1 and 2.4). The player wants the planned things in the game ("I want to see everything we planned in game", inbox #2451 in bouncy-finch), and of the last night, that every light goes out ("yes all lights should go out", PLAYTEST-119).

## What was built

`StreetLamps` (`src/city/street_lamps.gd`, world layer) decides for every lamp at once whether it is lit: less than `LIT_BELOW_DAYLIGHT` of the day's light left, and the city's power on. The city tells it the light and connects each lamp's sprite to it; the blackout is handed it through the world and cuts and restores its power, and a scene set in the blackout cuts it with the signals'. It speaks only on a change, so a lamp is drawn again only when it comes on or goes out. A lit lamp is its `_lit` picture, which differs from the dark one in the glass alone, on the same canvas, foot and shadow. No lamp moved and no placement changed: `tests/probes/placement_fingerprint.gd` prints the same lines as main.

## The share of the light

**Half**, chosen where the design names none, open to the player's overturn. The lamps come on as the day's clock passes its middle: with 1:45 of the 3:30 of days 1 to 5 left, and 1:30 of the 3:00 from day 6 on. A day won before then ends with them dark. A day is aimed at about a minute of play (`Tuning.DAY_LENGTH_SECONDS`), so a later share would leave them unseen on most days; an earlier one would light them in what still looks like daylight.

## Chosen where the plan is silent, open to overturn

- The lit glass is dimmed by the day's light like everything else, as a lit window and a taxi's sign are.
- No pool of light on the ground: none is planned.
- One share for all fourteen days, not one for each act.
- The lamps are a switch of their own, handed to the blackout as the signals are, rather than asked for by each lamp.

## Seen, and left to the player

At dusk, when the lamps come on, the lit glass is the palest thing round the post and reads as on. At full dusk and on a later act's day the day's light turns its warm yellow to a pale grey, and a lamp whose arm points north shows only two slivers of glass beside its post. Two proposals are painted over a capture and not built: the glass at its own color, and that with a pool on the ground (`docs/evidence/spotted-moose-lamps-lit-at-dusk-2026-12-22/`).

## Not checked

The web build, a day played through by a person, and day 14's own blackout on screen.
