# Routes keep out of alleys: the day's routes before and now

**Claim.** On three days whose routes ran through an alley, no route does any more; the yellow goes round by the streets.

**What a picture shows.** A map of the whole city drawn from the models, not a frame of the game, both halves at one scale: buildings black, streets dark gray, sidewalks light gray, alleys brown, parks and other calm ground green, her door white, the yellow on the curbs as the game marks it, each route's way in purple, and a red box round each alley a route runs through.

**Limits.** Three city-days picked for having alleys on their routes. No day of a played run is shown: the calm areas a player has used are not taken off, and the tutorial's routes are not among the three.

**Source.** NOW: commit `8c78f336ad7a7409b6bd6806963c97f0d48c03a5` of `refs/pull/N/head`. BEFORE: commit `567520371aca3c322070148c399f27ac865ffef7`, the same tree without this change. Seeds and days: 4400 day 3, 5150 day 2, 5163 day 10.

**How.** `tests/probes/lilac_raven_route_maps.gd`, run on each of the two commits:

```sh
PIC="4400:3,5150:2,5163:10" PIC_OUT=<folder> PIC_TAG=here tools/test.sh probes/lilac_raven_route_maps.gd
```

The two halves of each file were set side by side with Pillow and saved in 64 colors.
