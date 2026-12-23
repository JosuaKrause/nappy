# spotted-moose — The lights for people on foot show when the walk over the main road is open · 2026-12-22

Step 6 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.2 and 2.3), from "I like the new additions (pedestrian traffic light for the main road, street lights, etc) we need to be careful about placing them" (inbox #2445 in plush-yak).

## What was built

- **`WalkLight`** (world), four at each crossing of the main road where the map's fixtures say, green while `TrafficSignals.walk_is_open()`, red otherwise, unlit with the power out. What it shares with `TrafficLight` (the post, the shadow of its own shape, drawing only on a change) is their base, `CrossingLight`.
- **The game lays both kinds of the main road's lights** (`FixtureKinds.laid()`), so the day keeps its rows off their tiles and its standing bodies off their feet, as it does for a lamp. Today's traffic lights were refused nothing before. The 8 px round every foot come for every kind with the step that owns the rule (7a).

## A seed's day is dealt differently

The ground the day draws from has lost the tiles the eight poles stand on, so a draw over it can land elsewhere, and what is placed after it with it. The traffic lights stood on the street before this and the day did not keep off them; the plan begins that for them here (`plan.md`, section 1.1, "Rules 5 and 6 begin for a kind with the step that lays it", and step 6, which names the main road's lights). No car and no walker asks for a fixture.

**The recorded walk of day 10 on run seed 2** (`tests/test_route_rig.gd`) moved and is recorded again. Laid one kind at a time: the traffic lights' tiles move it, the walk lights' alone do not (they move a pigeon flock and two of the men shouting, away from her walk). With the traffic lights' tiles refused the night raid stands elsewhere in the city and so does the neighbor she is to warn, so from the walk's 24th sample the rig heads east after them where it headed west. The new walk meets a district door, whose hut holds the rig three times until it gives the leg up, and the leg after it the same way; no body of the crowd pushes her in it. The other two recorded walks did not move.

## Red begins with the amber

Between the end of the walk's green and the cars' green lie 2.4 s in which nobody should set out and the cars still stand. The light is red there: green would send her out with no time left. Whoever set out in the last moment has the amber to get over, which takes 1.4 s on 128 px; `tests/test_traffic_signals.gd` holds it. A blinking figure would say it too, and is set aside: nothing on the street blinks but a danger.

## The crowd's walkers do not keep to it

The step was described as saying what the walkers of the game do. They read no light, by an earlier decision (`tools/decisions.sh jolly-penguin-tiny-trout`). In 180 s at the main road's crossings in two cities (`tests/probes/spotted_moose_walkers_at_the_lights.gd`), 1117 stepped onto the road: 240 on green, 149 in the amber and 728 while the cars may go, so four in five on red. The light is true for her and the cars. Nothing is changed in the crowd here. The player has answered it: "jaywalkers are fine -- I guess as long as they time their crossing to not get hit I guess. but let's have some people who stop at the red light so the player gets the hint that the light is red." (inbox #2693 in azure-sparrow). Some walkers waiting at the red light is the entry mossy-goose, a pull request of its own.

## With the power out nothing is red or green

The player, on this work: "during blackout all streetlights should be off -- no red lights no green lights" (inbox #2703). Nothing was lit there, but the glass of a lamp that is off was modelled a dim red, amber or green, and at the game's size it read as lit.

- **The glass of a lamp that is off is near black and of no hue** (`OFF_GLASS` in `lights.py`), and the figure on a dark lens a little lighter, for the lights for people on foot and, the same, for the cars' traffic lights, whose dark pictures showed the three colors: in their dark pictures and for the lamps that are off beside a lit one. All their pictures were rendered again; their shapes and shadows are unchanged by it.
- **The street lamps are dark there already** (lilac-elk): their unlit glass is pale and of no hue, and neither glass nor light on the ground is shown.
- **Held**: the dark picture of both kinds of light has no pixel whose channels differ by more than the paint does (`tests/test_walk_light.gd`, `tests/test_traffic_light.gd`, `tests/picture_hue.gd`), and no glow shows with the power out.

## Beside the open work on cars at crosswalks (#2597)

It gives her the right to the main road's crosswalk from the side street's green (`seconds_until_green()` of the arm that crosses, which is nothing exactly while that arm is green) and keeps it until she is off the road. That is the moment this light turns green, read from the same phase, and the two edits of `traffic_signals.gd` stand side by side.

## Measured

Six cities, days 1, 2, 3, 7, 11 and 14 (`placement_rows.gd`): 723, 691, 668, 777, 596 and 662 placements with only the trees and lamps laid. With the lights laid they are the same but day 14, one ice cream van fewer (661). With 8 px round every foot tried as well, day 11 has one construction site fewer too (595). The moments she is owed are equal on all six.

A light's post is drawn once and again only when its figure changes, and a glow only when it shows (`tests/test_walk_light.gd`).

## The lit lamp glows

Seen from the side, which is how the main road's crossings show these lights (they face across the road at whoever comes over it), the lit figure was two or three pixels of color and could hardly be told. The lamp now glows: **the orchestrating session's pick, told to the player and not answered** (they were asked "should they get a small glow so you can actually see them?" and the answer did not speak of the glow, inbox #2693 in azure-sparrow), open to their overturn.

- **The lens stands out under its short hood** (2.2 units of the model, about 9 cm), as real ones do, a square lens with rounded flanks and the figure on it, so that the side view has a lens to see. The lit lens is bright with a paler figure; the dark one is as dark as before. It was modelled for the lamp and nothing was bent toward the camera: the figure is the same, the front view (the light turned south, which no crossing shows) reads as before. The west-facing picture grew a pixel wider, so `WalkLight.FEET` moved with it, and three of the four long shadows changed by a few dozen pixels.
- **The light round it** is the siren lamps' (lilac-lemur's `cut_lamps.py`): the pixels in which the lit picture differs from the dark one, and round the brightest of them two flat steps of the glass's color, one pixel out at half strength and two at a fifth. `walk_glow.py` in the evidence folder cuts it from the installed pictures, one `walk_<way>_<figure>_glow.png` each.
- **It is drawn as a street lamp's glass is** (`LampShine`, lilac-elk's): a child of the light's post, unshaded so the day's light does not dim it at dusk, shown for the lit figure alone and not at all with the power out. It is a picture on the post: nothing of it lights the ground or a person.
- **Smaller and calmer than a mark**: about 8 px wide and 12 high with its soft rim, still, with no caret and no badge. The cars' lights beside it are bare lamps in a dark head, without it.

Set aside: a glow on the cars' lights too (not asked, and the walk light would then not stand apart); a larger light or one that pulses (what moves or blinks on this street is a danger).

## Evidence

`docs/evidence/spotted-moose-lights-for-people-on-foot-2026-12-22/`: a clip of her waiting and walking over, the crossing by day, at dusk and in the last night, the last night before and now, and the script that cuts the glows.
