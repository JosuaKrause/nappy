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

## The three scenes that moved

**Claim.** Each of the three saved scenes whose street a route now runs along stands on another street and shows what it showed: `trailer-choice` (the leaf blower on her sidewalk, the turn to the other one), `trailer-trucks` (the army trucks driving beside her), `task-13-roadblock` (her walk from the unread mark toward the day's roadblock).

**What a picture shows.** A frame of the game at the scene's own `playback.capture_at` time, in her view, before on the left and now on the right. `trailer-choice` is at 8.21 s, `trailer-trucks` at 1.52 s, `task-13-roadblock` at 9.87 s.

**Limits.** One moment of each, not the whole walk; the walk's own checks are the scene's observations, which `tools/test.sh scene_recipe` runs. The houses differ because the streets differ. The black area in the task scene before is where its saved stretch of city ends.

**Source.** `trailer-trucks`: NOW commit `7fd26e7164906984501b3c7f38669b27911a0aec` of `refs/pull/2725/head`, BEFORE commit `7cac8c393742fbf9e17665e8c8175f96495f0077` of `main`. The other two: NOW commit `23b343ed67ba0357610234063eea4803a16c4e32` of `refs/pull/2725/head`, BEFORE commit `ae5417084f35e6155ed308b10bf2e6014b83a309` of `main`. The seed, the day and the walk are each recipe's own.

**How.** On each of the two commits, for each scene, then the two frames set side by side with Pillow and saved in 192 colors:

```sh
tools/shot.sh <out>.png <capture_at> --recipe scene-recipes/<name>.json --recipe-mode scripted --player-view --no-save
```
