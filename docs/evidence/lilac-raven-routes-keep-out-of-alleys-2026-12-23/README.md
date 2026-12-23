# Routes keep out of alleys: the day's routes before and now

**Claim.** On three days whose routes ran through an alley, no route does any more; the yellow goes round by the streets.

**What a picture shows.** A map of the whole city drawn from the models, not a frame of the game, both halves at one scale: buildings black, streets dark gray, sidewalks light gray, alleys brown, parks and other calm ground green, her door white, the yellow on the curbs as the game marks it, each route's way in purple, and a red box round each alley a route runs through.

**Limits.** Three city-days picked for having alleys on their routes. No day of a played run is shown: the calm areas a player has used are not taken off, and the tutorial's routes are not among the three.

**Source.** NOW: commit `225548463085e97a8ba300cd43513e7cbf0444ce` of `refs/pull/2725/head`. BEFORE: commit `cca8ed4fa80f0408443b921a2246e1a639e515c9`, the same tree without this change. Seeds and days: 4400 day 3, 5150 day 2, 5163 day 10.

**How.** `tests/probes/lilac_raven_route_maps.gd`, run on each of the two commits:

```sh
PIC="4400:3,5150:2,5163:10" PIC_OUT=<folder> PIC_TAG=here tools/test.sh probes/lilac_raven_route_maps.gd
```

The two halves of each file were set side by side with Pillow and saved in 64 colors.
