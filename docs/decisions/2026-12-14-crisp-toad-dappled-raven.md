# crisp-toad — The burning building's fire is made for the new fronts, and waits for them · 2026-12-22

**What the player asked** (inbox #2610, of the clip of the firefighters' arrival), direct quote: "The firetruck mock up used the old facade. The burning windows need to be redone as well". Read as: the arrival is shown before a house with the new front, and the fire is made again for every opening of the new fronts. The look they said yes to stays (the record crisp-toad; inboxes #2283 and #2293 in teal-magpie).

**What was built.** Twelve loops of eight pictures and one still picture, `art/illustrated/front-fire/`, made by `tools/render-models.sh front-fire`, on an atlas page of their own (`front_fire`), and `KitFire` (`src/city/kit_fire.gd`), the table: which loop burns in which part of `CityKit` and where the part's ground point lies on it. Nothing in the game draws them: a burning building is drawn from `BuildingFire`'s loops until the step N of sandy-penguin's plan builds the houses, and that step's row and section 13 now name the fire, which they did not.

- **It is the same simulated fire, seen from nearer.** A window's opening is 26 by 33 pixels where it was 12 by 16, so its fire is drawn 2.1 times as large, from the simulation and not from the old pictures; the dark line round a flame stays three quarters of a pixel. The hole in the roof is 1.4 times as large and its smoke as large as before. The smoke along the wall's head is today's strip.
- **The burnt frame is the new fronts' own**: their burnt models rendered with nothing where one looks into the house, so the fire is behind the shards, the charred bars of the sashes and the shop's torn awning.
- **One set of window loops serves every floor**: it has the low soot of a window under the ledge, since the fire's own smoke is where the rest would be. That covers a house of one floor and a window behind a fire escape's landing.
- **The bars of a ground floor are one still picture over the loop**, black before the flame. Loops of their own would have been another 1.1 MiB for the same look.
- **A portico's loop is only what is open between its columns**, so the portico stays its own part.

**What it costs** (`docs/evidence/crisp-toad-the-fire-in-the-new-fronts-2026-12-22/numbers.json`, counted from the pictures as the first record's evidence did). In memory the loops are 3.3 MiB, and today's 1.7 with the strip of smoke, which both use. On a front of 22 tiles and four floors 56 pictures for 72, and 1.95 screens of blended area for 0.91, since four new floors are twice as high as four old ones; as high in pixels as today's it is 34 pictures and 1.23 screens. On ten tiles and three floors 19 for 24 and 0.65 for 0.32. The area is what a phone feels, and no phone was measured.

**The builder's picks, open to the player's overturn:** the fire's size; that the hole in the roof grows less than the windows; that the smoke along the wall stays as it is; that a barred window burns out through its bars like any other.

**Tried and left.** The roof's smoke 1.2 times as large ended far behind a roof of four rows. The windows' smoke cut at the end of the simulated air showed a straight edge, so it fades out before it. A finer simulation was begun and stopped: the one there is has a point for each pixel at this size.

**Left to N:** what a boarded up window shows beside the fire (its boards are wider than the burnt frame), so a house that burns lays its burnt windows first or has none boarded up; and which windows burn how, which `BuildingFire` decides today by column and floor.
