# spotted-moose — A lamp is lit at dusk and dark in the blackout · 2026-12-22

Step 4 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.1 and 2.4). The player wants the planned things in the game ("I want to see everything we planned in game", inbox #2451 in bouncy-finch), and of the last night, that every light goes out ("yes all lights should go out", PLAYTEST-119).

## What was built

`StreetLamps` (`src/city/street_lamps.gd`, world layer) decides for every lamp at once whether it is lit, less than `LIT_BELOW_DAYLIGHT` of the day's light left with the city's power on, and how strong its light on the ground is. The city tells it the light and connects each lamp's sprite to it; the blackout is handed it through the world and cuts and restores its power, and a scene set in the blackout cuts it with the signals'. It speaks only on a change, so a lamp is drawn again only when it comes on or goes out, and a stronger light is a `modulate`.

A lit lamp is its `_lit` picture with two more on it, each a `LampShine` child the day's light does not dim: its glass alone in its own color (four pictures cut from the lit and dark ones), and one soft warm light (`art/props/street_lamp_light.svg`) added to the ground under its head, on a draw layer of its own under every mark, halo, shadow, figure and vehicle (`DrawLayer.Layer.GROUND_LIGHT`). A kind whose row has no light has neither (`FixtureKinds.Row.has_a_light()`), so the hydrants and mailboxes to come are drawn by the same sprite. Out with the power: the blackout and the whole escape, from its first frame. No lamp moved and no placement changed: `tests/probes/placement_fingerprint.gd` prints the same lines as main.

## What the player chose

Shown a lit lamp at full dusk dimmed with the city (A), with its glass alone kept (B), and with that and a pool on the ground (C) (`docs/evidence/spotted-moose-lamps-lit-at-dusk-2026-12-22/`), the player chose C, said the lamps are off during the escape with the power outage, and that coming on halfway is fine (inbox #2655 in silky-bison). The cues skill takes the light as an exception, since a glow has otherwise meant what upsets the baby; what it asks of the light beyond the player's words (the same at every lamp, never moved by her or the meter, on the ground, giving way to the rim) is the builder's reading and marked so there.

## The picks, open to the player's overturn

- **Half the day's light** is where they come on, which the player said is fine: with 1:45 of the 3:30 of days 1 to 5 left, and 1:30 of the 3:00 from day 6 on. A day won before then ends with them dark.
- **The light**: an ellipse 96 by 64 px, `#ff9e66`, of which full dusk adds 0.19 over its middle quarter; three fifths of that as a lamp comes on (`GLOW_AT_FIRST`), growing evenly with the dusk in 32 steps. Its color and strength are what the rim leaves it, next section.
- **Its place**: 17 px from the foot toward the arm's side across the screen, 11 px up or down it, read off the pictures.
- One share for all fourteen days, not one for each act.

## The light gives way to the rim

The first light built, `#ffc46e` at 0.42, hid the cue that matters: in its middle on the road the rims of a thing that had cost her 1 and 5 points had the color of the lit ground. The palest rim is a yellowish tan dimmed by the dusk, and a yellow light lifts the ground through exactly that color. The contrast (distance in CIELAB, median over the rim in the light's middle, `tests/probes/spotted_moose_rims_in_the_lamp_light.tscn`) at full dusk, with no light, in the first light, in this one:

| | 1 point | 5 | 15 | 25 | 40 |
|---|---|---|---|---|---|
| Road, day 1 | 19, 3, 10 | 31, 2, 16 | 45, 21, 29 | 48, 30, 34 | 39, 33, 28 |
| Road, day 9 | 16, 6, 8 | 25, 6, 11 | 38, 18, 24 | 42, 27, 29 | 31, 31, 22 |
| Sidewalk, day 1 | 10, 7, 5 | 18, 12, 9 | 35, 25, 25 | 41, 35, 33 | 35, 41, 31 |
| Sidewalk, day 9 | 8, 9, 4 | 16, 14, 8 | 33, 25, 23 | 38, 34, 31 | 30, 40, 28 |
| Crosswalk, day 1 | 13, 4, 9 | 23, 2, 17 | 40, 21, 30 | 47, 31, 35 | 39, 34, 29 |
| Crosswalk, day 9 | 12, 7, 8 | 21, 7, 12 | 39, 18, 24 | 42, 27, 30 | 32, 31, 23 |

**Some loss stays**: about half the contrast of the palest rims. The weakest is 1 point on the sidewalk at full dusk, which is the weakest with no light too; there the first light did better in its middle, being brighter than the rim, and by calculation crosses the rim's own color in the ring where it fades. As a lamp comes on every step keeps two thirds or more.

Tried and not taken: the same yellow at half strength, whose middle on the sidewalk is nearly the rim's own color; a yellow or a pale peach weak enough to leave the rims whole, which is no longer seen as a light in the street; a rose light (`#ff8c80` at 0.33), which leaves every rim the most contrast at the most brightness and reads as pink; a light laid over the ground and not added, golden, which keeps the palest rims and takes the amber ones; and changing the rim, which is the cue.

## Rejected

A `PointLight2D` for the pool, which lights figures standing in it unless every ground item is marked for it, and costs a light pass; the light drawn by the city on a node of its own, where a child of the lamp's sprite is culled and switched with the lamp; the glass as a rectangle cut out of the lit picture, which would leave the post in front of a north lamp's glass undimmed; the pool under the lamp's foot.

## Measured

At dusk, main road and a lamp in view, three runs each beside main: 2.1 and 1.1 more draw calls a frame, and no difference in frame time above the noise of a loaded machine (`docs/evidence/spotted-moose-lamps-light-the-ground-2026-12-22/`), measured with the first light, which costs the same.

**The first lamp costs no frame.** The two materials of a lit lamp are shared by all of them and drawn once in the boot's warm pass (`LampShine.warm_materials()`), and a lamp far from the view is not redrawn as it comes on. With the shader caches off, the frame the lamps come on spent 36 to 63 ms in the renderer before, and 9 to 10 ms after, where a frame beside it spends 7 to 10.

## Seen

A lamp whose arm points north shows two slivers of glass beside its post; its light on the ground shows as the others' do.

## Not checked

The web build and a day played through by a person. Day 14's own blackout was seen on screen by the review of the pull request.
