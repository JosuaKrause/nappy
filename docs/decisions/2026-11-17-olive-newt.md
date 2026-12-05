# olive-newt — The return-patrol check named for the rigged bag fails without the rig · 2026-12-04

The entry (filed 2026-11-17 from the delta review of #1488) said that in `tests/test_return_patrols.gd` the rig
that owes her a police patrol back after she has been let go (`_rig_the_next_patrol()`, called from
`EventDirector.owe_the_return()`) was held by one test only, the one with the ordinary row capped, and that
`_test_each_patrol_comes_within_its_rigged_bag` passed without the rig, because since #1477 the ordinary bag
hands out enough patrols that the suite meets one anyway. It proposed arranging the check so it fails without
the rig, by keeping the ordinary bag from handing out a patrol in it, or renaming it to what it checks.

## What was built

The first of the two. The check keeps the return day's director (the day's own plans, so the siting is the
real one) and replaces its route with `start_recipe_route()` over sixty marbles of two rows that are never a
patrol (a cyclist down her street, a cat across it), the bag the pacing check already uses. A patrol she meets
is then one the rig put in front of the bag, and the check fails without the rig. With `_rig_the_next_patrol()`
taken out of `owe_the_return()` the suite fails on this check (no patrol among the six events met) and on the
capped-row check (none of the three patrols comes); with it in, the suite passes. The check's guard, that the
day owes more than the patrols' bags, now reads the mocked route.

## What was tried

The same mocked bag on a director started on day 1 (`_a_route_of_cats_and_cyclists()`) put the first patrol third:
her walk turned at the map's ends, where a cyclist or a cat sent ahead of her finds no room and is handed out
later (`_send_what_waited()`), so events handed out meanwhile came before the patrol's bag. The walk now turns
`FAR_FROM_AN_END` short of the ends, as the forced-interval check's does, so every marble finds room.

## Filed from the review

The review found that the return patrols are sent-ahead marbles too, so at a map end a patrol can come later than
its bag; whether it should be exempt is the entry spry-finch, A return patrol owed after she is let go can come
later than its bag at a map end.

## Open to the player's overturn

Mocking the bag over renaming the check, and the rows chosen for the mock, are the builder's pick (the
entry's own first option); the entry holds no player quote beyond the inbox #561 words the check already cites.
The band `later` was the filer's.
