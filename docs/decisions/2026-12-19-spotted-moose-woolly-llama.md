# spotted-moose — A lamp is lit at dusk and dark in the blackout · 2026-12-22

Step 4 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.1 and 2.4). The player wants the planned things in the game ("I want to see everything we planned in game", inbox #2451 in bouncy-finch), and of the last night, that every light goes out ("yes all lights should go out", PLAYTEST-119).

## What was built

`StreetLamps` (`src/city/street_lamps.gd`, world layer) decides for every lamp at once whether it is lit, less than `LIT_BELOW_DAYLIGHT` of the day's light left with the city's power on, and how strong its light on the ground is. The city tells it the light and connects each lamp's sprite to it; the blackout is handed it through the world and cuts and restores its power, and a scene set in the blackout cuts it with the signals'. It speaks only on a change, so a lamp is drawn again only when it comes on or goes out, and a stronger light is a `modulate`.

A lit lamp is its `_lit` picture with two more on it, each a `LampShine` child the day's light does not dim: its glass alone in its own color (four pictures cut from the lit and dark ones), and one soft warm light (`art/props/street_lamp_light.svg`) added to the ground under its head, on a draw layer of its own under every mark, halo, shadow, figure and vehicle (`DrawLayer.Layer.GROUND_LIGHT`). Out with the power: the blackout and the whole escape, from its first frame. No lamp moved and no placement changed: `tests/probes/placement_fingerprint.gd` prints the same lines as main.

## What the player chose

Shown a lit lamp at full dusk dimmed with the city (A), with its glass alone kept (B), and with that and a pool on the ground (C) (`docs/evidence/spotted-moose-lamps-lit-at-dusk-2026-12-22/`), the player chose C, said the lamps are off during the escape with the power outage, and that coming on halfway is fine (inbox #2655). The cues skill takes the light as an exception, since a glow has otherwise meant what upsets the baby: the same at every lamp, never moved by her or the meter.

## The picks, open to the player's overturn

- **Half the day's light** is where they come on, which the player said is fine: with 1:45 of the 3:30 of days 1 to 5 left, and 1:30 of the 3:00 from day 6 on. A day won before then ends with them dark.
- **The light**: an ellipse 96 by 64 px, `#ffc46e`, of which full dusk adds 0.42; a third of that as a lamp comes on (`GLOW_AT_FIRST`), growing evenly with the dusk in 32 steps.
- **Its place**: 17 px from the foot toward the arm's side across the screen, 11 px up or down it, read off the pictures.
- One share for all fourteen days, not one for each act.

## Rejected

A `PointLight2D` for the pool, which lights figures standing in it unless every ground item is marked for it, and costs a light pass; the light drawn by the city on a node of its own, where a child of the lamp's sprite is culled and switched with the lamp; the glass as a rectangle cut out of the lit picture, which would leave the post in front of a north lamp's glass undimmed; the pool under the lamp's foot.

## Measured

At dusk, main road and a lamp in view, three runs each beside main: 2.1 and 1.1 more draw calls a frame, and no difference in frame time above the noise of a loaded machine (`docs/evidence/spotted-moose-lamps-light-the-ground-2026-12-23/`).

## Seen

A lamp whose arm points north shows two slivers of glass beside its post; its light on the ground shows as the others' do.

## Not checked

The web build, a day played through by a person, and day 14's own blackout on screen.
