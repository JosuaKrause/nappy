# spotted-moose — A lamp is lit at dusk and dark in the blackout · 2026-12-22

Step 4 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.1 and 2.4). The player wants the planned things in the game ("I want to see everything we planned in game", inbox #2451 in bouncy-finch), and of the last night, that every light goes out ("yes all lights should go out", PLAYTEST-119).

## What was built

`StreetLamps` (`src/city/street_lamps.gd`, world layer) decides for every lamp at once whether it is lit, less than `LIT_BELOW_DAYLIGHT` of the day's light left with the city's power on, and how strong its light on the ground is. The city tells it the light and connects each lamp's sprite to it; the blackout is handed it through the world and cuts and restores its power, and a scene set in the blackout cuts it with the signals'. It speaks only on a change, so a lamp is drawn again only when it comes on or goes out, and a stronger light is a `modulate`.

A lit lamp is its `_lit` picture with two more on it, each a `LampShine` child the day's light does not dim: its glass alone in its own color (four pictures cut from the lit and dark ones), and one soft warm light (`art/props/street_lamp_light.svg`) added to the ground under its head, on a draw layer of its own under every mark, halo, shadow, figure and vehicle (`DrawLayer.Layer.GROUND_LIGHT`). A kind whose row has no light has neither (`FixtureKinds.Row.has_a_light()`), so the hydrants and mailboxes to come are drawn by the same sprite. Out with the power: the blackout and the whole escape, from its first frame. No lamp moved and no placement changed: `tests/probes/placement_fingerprint.gd` prints the same lines as main.

## What the player chose

Shown a lit lamp at full dusk dimmed with the city (A), with its glass alone kept (B), and with that and a pool on the ground (C) (`docs/evidence/spotted-moose-lamps-lit-at-dusk-2026-12-22/`), the player chose C, said the lamps are off during the escape with the power outage, and that coming on halfway is fine (inbox #2655 in silky-bison). The cues skill takes the light as an exception, since a glow has otherwise meant what upsets the baby; what it asks of the light beyond the player's words (the same at every lamp, never moved by her or the meter, on the ground, giving way to the rim) is the builder's reading and marked so there. Of the picture of that yellow light the player then said "Lamps, light on the ground -- okay" (said of it as built at commit `28f612f771e2549c7adc2543a8b00c579752eb47`), so the light stays as near to it as the rims allow.

## The picks, open to the player's overturn

- **Half the day's light** is where they come on, which the player said is fine: with 1:45 of the 3:30 of days 1 to 5 left, and 1:30 of the 3:00 from day 6 on. A day won before then ends with them dark.
- **The light**: an ellipse 96 by 64 px, `#ffc46e`, of which full dusk adds 0.42 over its middle quarter, the color, size and strength of the picture the player chose; its middle is even where the picture's was pointed, and from six tenths of the way out it is the picture's. Three fifths of that strength as a lamp comes on (`GLOW_AT_FIRST`), growing evenly with the dusk in 32 steps.
- **Its place**: 17 px from the foot toward the arm's side across the screen, 11 px up or down it, read off the pictures.
- One share for all fourteen days, not one for each act.

## The light gives way to the rim

With the picture's pointed middle (`#ffc46e` at 0.42, falling from the center), the rim's lower part hid on the road: at the feet of a man in the middle of the light, a rim of 5 points was 2 from the ground (distance in CIELAB, where about 2 is the least an eye tells apart). The palest rim is a yellowish tan dimmed by the dusk, the lit road passes through that color at about three quarters of this light, and the pointed middle put the feet there. An even middle keeps the ground at the feet brighter than the rim, so the rim is an edge against it.

Median distance over the rim's pixels at full dusk of day 1, on the road, the man's foot 6 px below the light's middle, with no light, in the picture's light and in this one (`tests/probes/spotted_moose_rims_in_the_lamp_light.tscn`; every ground, day and moment is in the evidence folder's README):

| | 1 point | 5 | 15 | 25 | 40 |
|---|---|---|---|---|---|
| Head, arms and shoulders (the outline's upper two thirds) | 19, 14, 14 | 31, 23, 23 | 45, 36, 35 | 48, 39, 39 | 39, 34, 34 |
| Feet (the lower third) | 19, 3, 4 | 30, 2, 5 | 44, 21, 21 | 47, 30, 30 | 38, 34, 36 |

Over every ground, day and moment the upper outline keeps at least 0.71 of its distance without light (0.87 on average, about as the picture's), and the feet from 5 points on are at least 4.7 from the ground. By eye the head and arms read as without light and the feet's edge is there but faint.

**Some loss stays.** A man whose foot is at the light's lower edge has the light behind his head and shoulders, and the upper outline of a 1-point or 5-point rim then keeps only 0.2 and 0.12 of its distance, while his feet read well: the outline is not lost whole, but its top is faint. Any yellow this strong does that, the picture's included.

Tried and not taken:

- **An orange light, `#ff9e66` at 0.19**, which was built here for a time: it keeps the rims the most contrast, and it looks pink and dull, a red cast in a game whose red means danger, and is not the light the player chose.
- **The same yellow weaker, 0.26 to 0.34**: the ground at the feet passes through the rim's color near 0.3 on the road, so weaker is not better; at 0.34 the feet of a 5-point rim are 2 from the ground.
- **A wider, flatter pool** (112 by 48 px and others): it gains little for the upper outline and leaves the chosen picture.
- **A rose light** (`#ff8c80` at 0.33), which reads pink; a light laid over the ground and not added, golden, which keeps the palest rims and takes the amber ones; and changing the rim, which is the cue.

## Rejected

A `PointLight2D` for the pool, which lights figures standing in it unless every ground item is marked for it, and costs a light pass; the light drawn by the city on a node of its own, where a child of the lamp's sprite is culled and switched with the lamp; the glass as a rectangle cut out of the lit picture, which would leave the post in front of a north lamp's glass undimmed; the pool under the lamp's foot.

## Measured

At dusk, main road and a lamp in view, three runs each beside main: 2.1 and 1.1 more draw calls a frame, and no difference in frame time above the noise of a loaded machine (`docs/evidence/spotted-moose-lamps-light-the-ground-2026-12-22/`), measured with an earlier light, which costs the same: the picture is one texture whatever its colors.

**The first lamp costs no frame.** The two materials of a lit lamp are shared by all of them and drawn once in the boot's warm pass (`LampShine.warm_materials()`), and a lamp far from the view is not redrawn as it comes on. With the shader caches off, the frame the lamps come on spent 36 to 63 ms in the renderer before, and 9 to 10 ms after, where a frame beside it spends 7 to 10.

## Seen

A lamp whose arm points north shows two slivers of glass beside its post; its light on the ground shows as the others' do.

## Not checked

The web build and a day played through by a person. Day 14's own blackout was seen on screen by the review of the pull request.
