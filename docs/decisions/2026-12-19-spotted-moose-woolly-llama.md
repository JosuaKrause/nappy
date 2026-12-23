# spotted-moose — A lamp is lit at dusk and dark in the blackout · 2026-12-22

Step 4 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.1 and 2.4). The player wants the planned things in the game ("I want to see everything we planned in game", inbox #2451 in bouncy-finch), and of the last night, that every light goes out ("yes all lights should go out", PLAYTEST-119).

## What was built

`StreetLamps` (`src/city/street_lamps.gd`, world layer) decides for every lamp at once whether it is lit, less than `LIT_BELOW_DAYLIGHT` of the day's light left with the city's power on, and how strong its light on the ground is. The city tells it the light and connects each lamp's sprite to it; the blackout is handed it through the world and cuts and restores its power, and a scene set in the blackout cuts it with the signals'. It speaks only on a change, so a lamp is drawn again only when it comes on or goes out, and a stronger light is a `modulate`.

A lit lamp is its `_lit` picture with two more on it, each a `LampShine` child the day's light does not dim: its glass alone in its own color (four pictures cut from the lit and dark ones), and one soft warm light (`art/props/street_lamp_light.svg`) added to the ground under its head, on a draw layer of its own under every mark, halo, shadow, figure and vehicle (`DrawLayer.Layer.GROUND_LIGHT`). A kind whose row has no light has neither (`FixtureKinds.Row.has_a_light()`), so the hydrants and mailboxes to come are drawn by the same sprite. Out with the power: the blackout and the whole escape, from its first frame. No lamp moved and no placement changed: `tests/probes/placement_fingerprint.gd` prints the same lines as main.

## What the player chose

Shown a lit lamp at full dusk dimmed with the city (A), with its glass alone kept (B), and with that and a pool on the ground (C) (`docs/evidence/spotted-moose-lamps-lit-at-dusk-2026-12-22/`), the player chose C, said the lamps are off during the escape with the power outage, and that coming on halfway is fine (inbox #2655 in silky-bison). The cues skill takes the light as an exception, since a glow has otherwise meant what upsets the baby; what it asks of the light beyond the player's words (the same at every lamp, never moved by her or the meter, on the ground, under the rim) is the builder's reading and marked so there. Of the picture of that yellow light the player then said "Lamps, light on the ground -- okay" (said of it as built at commit `28f612f771e2549c7adc2543a8b00c579752eb47`), so the light is that one, as it was first built.

## The picks, open to the player's overturn

- **Half the day's light** is where they come on, which the player said is fine: with 1:45 of the 3:30 of days 1 to 5 left, and 1:30 of the 3:00 from day 6 on. A day won before then ends with them dark.
- **The light**: an ellipse 96 by 64 px, `#ffc46e`, of which full dusk adds 0.42 at its middle, falling from there to nothing at its rim; 0.35 of that as a lamp comes on (`GLOW_AT_FIRST`), growing evenly with the dusk in 32 steps.
- **Its place**: 17 px from the foot toward the arm's side across the screen, 11 px up or down it, read off the pictures.
- One share for all fourteen days, not one for each act.

## The rim in the light, and what is accepted

The palest rim is a yellowish tan dimmed by the dusk, and the lit road passes through that color near the light's full strength. Accepted with the light the player said okay to: **the feet of a 5-point rim are lost on the road and the crosswalk for up to half a minute late in the day**, a 1-point rim's likewise, and a 1-point rim's on the pale sidewalk earlier, around a fifth to a third of the day's light left; heads and arms read, and rims of 15 points and up read whole. The acceptance is the orchestrating session's, open to the player's overturn: they approved the picture of the light and were not asked about the rim.

Median distance (CIELAB, about 2 is the least an eye tells apart) over the rim's pixels on the road, the man's foot 6 px below the light's middle, with the light and then with none, by how much of the day's light is left (`tests/probes/spotted_moose_rims_in_the_lamp_light.tscn`; more grounds in the evidence folder's README):

| 5 points | 50% | 40% | 30% | 25% | 20% | 15% | 10% | 5% | 0 |
|---|---|---|---|---|---|---|---|---|---|
| Feet, day 1 | 32, 44 | 26, 41 | 19, 38 | 16, 37 | 12, 36 | 9, 34 | 5, 33 | 2, 32 | 2, 30 |
| Feet, day 9 | 25, 36 | 18, 34 | 12, 32 | 9, 31 | 5, 30 | 3, 29 | 2, 27 | 4, 26 | 7, 25 |
| Head and arms, day 1 | 40, 44 | 36, 42 | 32, 39 | 30, 38 | 29, 36 | 27, 35 | 26, 34 | 24, 32 | 23, 31 |
| Head and arms, day 9 | 32, 37 | 29, 34 | 26, 32 | 24, 31 | 23, 30 | 22, 29 | 21, 28 | 20, 27 | 18, 26 |

A man whose foot is at the light's lower edge has the light behind his head and shoulders, and the upper outline of a 1-point or 5-point rim then keeps as little as 0.2 and 0.1 of its distance, while his feet read well.

Tried and not taken:

- **An even middle** (the same color, strength and size, flat over its middle), built here for a time: it keeps the feet at full dusk and loses them earlier, for about as long, so it buys nothing and leaves the approved picture. It was judged at two moments, as the lamp comes on and full dusk, which is why the probe asks nine.
- **An orange light, `#ff9e66` at 0.19**, built here for a time: it keeps the rims the most contrast, and it looks pink and dull, a red cast in a game whose red means danger, and is not the light the player chose.
- **The same yellow weaker**: the loss moves to another moment, or to the sidewalk, and the light is no longer the approved one.
- **A wider, flatter pool**, a rose light (`#ff8c80` at 0.33), which reads pink, a light laid over the ground and not added, golden, which keeps the palest rims and takes the amber ones, and changing the rim, which is the cue.

## Rejected

A `PointLight2D` for the pool, which lights figures standing in it unless every ground item is marked for it, and costs a light pass; the light drawn by the city on a node of its own, where a child of the lamp's sprite is culled and switched with the lamp; the glass as a rectangle cut out of the lit picture, which would leave the post in front of a north lamp's glass undimmed; the pool under the lamp's foot.

## Measured

At dusk, main road and a lamp in view, three runs each beside main: 2.1 and 1.1 more draw calls a frame, and no difference in frame time above the noise of a loaded machine (`docs/evidence/spotted-moose-lamps-light-the-ground-2026-12-22/`), measured with this light, before the materials were shared.

**The first lamp costs no frame.** The two materials of a lit lamp are shared by all of them and drawn once in the boot's warm pass (`LampShine.warm_materials()`), and a lamp far from the view is not redrawn as it comes on. With the shader caches off, the frame the lamps come on spent 36 to 63 ms in the renderer before, and 9 to 10 ms after, where a frame beside it spends 7 to 10.

## Seen

A lamp whose arm points north shows two slivers of glass beside its post; its light on the ground shows as the others' do.

## Not checked

The web build and a day played through by a person. Day 14's own blackout was seen on screen by the review of the pull request.
