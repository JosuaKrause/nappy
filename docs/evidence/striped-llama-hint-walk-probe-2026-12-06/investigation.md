The yeller and the dog walker almost never get a bubble, and the use-the-crosswalk bubble can stay up across the stripes. Both are reproduced headless. No code changed and no PR was opened.

**How I ran it.** `tools/run.sh --route` does not walk the tutorial route. One `--route calm,home` run on seed 4242 went down a different street and never passed the three day-1 rows. A second run (`--route spawn:event:…`) idled until its 225 s wall-clock limit without walking, so I did not use it.

Instead I wrote a scratch probe, `tests/probes/zz_hint_walk.gd`, which is untracked and not committed. It uses the real watchers in `_hint_watchers()` order, the real `HintWatch`, the real ledger, and a real city with the day started through the real day order. It walks days 1 and 2 on seeds 4400, 5152 and 71717 through the shared rig `tests/tutorial_walk_rig.gd` (`_to_the_park()` and `_along()`).

Its limits:
- She walks the straight polyline between route-cell centres, so she can cut across road tiles that a sidewalk-hugging player would not touch.
- There is no crowd and no meter.
- I re-implemented `HintWatch._physics_process`'s ordering in about eight lines, because the probe's stroller does not turn on its own.
- `tools/test.sh` reports a "LEAK … nodes.runner" failure for the probe (I did not fix it); the printed output is unaffected.

## 1. Every hint, what triggers it, and how it is rationed

All eight are `HintKind.Kind` (`hint_kind.gd:13`).

**Ordering.** `simulation_builder.gd:219-224` lists the watchers, and that list is the priority order. `HintWatch._asked_in_order` (`hint_watch.gd:146`) picks the first watcher that applies, has shows left and has a picture. A higher hint replaces a lower one that is up (`:134`). An exclamation mark over her takes the bubble down (`:131`).

**Rationing.**
- `Tuning.HINT_SHOWS_PER_LESSON` is 3 (`tuning.gd:812`), counted in `HintLedger` (`hint_ledger.gd`).
- A bubble stands `SHOW_SECONDS` = 4 s (`hint_watch.gd:31`).
- A bubble taken down before 1 s gives its show back (`:33`, `:207`).
- `back_to_route` shows every time (`back_to_route_watcher.gd`).
- Most watchers also re-arm only after their condition goes false. There is no time cooldown.

**Words.** `HintWords` (`hint_words.gd:17-33`) maps each hint to a line in `texts.gd:119-135`. The cloud itself holds no words.

| Hint | Fires when | Words |
|---|---|---|
| `turn_back` | Pressed against a barrier for 0.6 s (`turn_back_watcher.gd`) | "The way is blocked. Let's go back." |
| `back_to_route` | Off the route for 0.6 s, or 6 steps behind her furthest point | "Wrong way. The way to the park is %s." |
| `use_zebra` | On a `ROAD` tile (`use_zebra_watcher.gd:53`), a crossing within 10 tiles (`nearest_crossing.gd:9`), armed, and not off-route before the park on day 1 or 2 (`:63`, `:72`) | "Not on the road. Let's use the crosswalk." |
| `cross_street` | Walking along a sidewalk (cosine ≥ 0.7, `cross_street_watcher.gd:35`, `:95`) with a **solid** body that is not a hut or boom on her stretch (`_is_closed_by_a_body`, `:118`), the far stretch empty and open, and a crossing near | "The sidewalk is blocked. Let's cross the street." |
| `walk_wide` | A source within 8 tiles ahead (cosine ≥ 0.3) whose `caret_strength()` is exactly 1 (amber) (`walk_wide_watcher.gd:9-12`, `:66-70`) | "That's loud. Let's keep our distance." |
| `way_to_park` | At the start of day 1 only (`_start_due` is false on a walked-again route), and once when the park first comes into view | "A park will get her to sleep." |
| `chalk_mark` | The mark first comes into view | "What is that mark?" |
| `walk_through_hut` | A hut she may walk through first comes into view | "We can walk through the guard hut." |

## 2. Which rows stand on the tutorial routes, and whether any hint can fire for them

**Day 1** (`tutorial_lessons.gd:148-155`). The slots are:
- `market_stall`, on the far sidewalk of street 0.
- `delivery_van`, on the far sidewalk of street 2.
- `homeless_yeller`, on the line sidewalk of street 3.

The dog walker has no slot. The director sends it onto lesson (3)'s street (`event_director.gd:1215`, `_send_the_lessons_dog_walker`).

**Day 2** (`tutorial_lessons.gd:161-168`). The slots are:
- `food_cart`, on street 1.
- `repair_van`, on the far sidewalk of street 2.
- A `car_accident_seal` in the mouth at the bend (a seal, not a row).

There is no yeller and no dog walker on day 2 by layout.

**Why `cross_street` can never fire for the yeller or the dog walker.** Both rows are `BodySpec….walked_through()` (`event_catalogue.gd:845`, `:896`), and `EventManager.bodies_on()` (`event_manager.gd:530-537`) counts only solid bodies. Only the delivery van and repair van, which are solid, close her sidewalk.

**Why `walk_wide` fires for the dog walker but not for the yeller.** Measured over the six probe walks, "max caret" is the highest `caret_strength()` seen (0 none, 1 amber, 2 red):

| Row | Nearest she passed | Max caret | Walks where `walk_wide` fired |
|---|---|---|---|
| `homeless_yeller` | 16 px | 0 in all 3 day-1 walks | none |
| `market_stall` | 112–128 px | 0 | none (far sidewalk, as designed) |
| `dog_walker` | 4 px | 1 (amber) | 1 of the 2 walks that met one |

- **The yeller.** The caret is the projected net over 5 s (`EXPECTED_IMPACT_HORIZON`, `tuning.gd:116`) and needs 40 points (`EXPECTED_IMPACT_POINTS` = `METER_MAX * 0.4`, `tuning.gd:108`). Walking past him never reaches that. `walk_wide` is never asked, and its shows stay at 3. Seed 4400 passed him at 16 px with no bubble at all.
- **The dog walker.** On seed 71717, `walk_wide` went up at t=7.9 s with the dog walker within 115 px. On seed 5152 the dog walker was within 115 px at t=8.6 s while `cross_street` was already up. The lower-ranked `walk_wide` could not replace it, and by t=11.8 s she had passed the dog walker, so it went unhinted.

**Bubbles observed on the route (day 1 | day 2):**
- Seed 4400: `way_to_park` at t=0.1 s | only `cross_street` at t=7.2 s.
- Seed 5152: `way_to_park`, then `use_zebra` at t=0.9 s, then `cross_street` at t=7.8 s | `use_zebra` at t=0.9 s, `cross_street` at t=7.8 s.
- Seed 71717: `way_to_park`, `use_zebra`, then `walk_wide` at t=7.9 s | `use_zebra`, `cross_street` at t=7.8 s, then a second `cross_street` at t=19.0 s.

## 3. What on screen says a halo is a noise source

- **Halo.** A thin rim on the source's own silhouette, drawn while the meter is climbing because of it (`ExcitementHalo`, `excitement_halo.gd`). Its floor is 1/s and it is capped at 8 sources. It carries no words or label.
- **Amber caret over the source** when its projected net reaches the threshold.
- **Walk-wide bubble.** It shows the source's silhouette with three amber "sound lines" (`hint_sign_noise`, `hint_sign.gd:19`), plus the HUD line "That's loud…". This is the only place anything says "noise" in words.
- **Sound lines on the world.** `EVENTS.md:3479` says concentric arcs are drawn only for the loudspeaker mast. The yeller and dog walker draw none, and the doc says "A discrete noise — a yell, a bark, a beep — reads only as the caret swelling" (`EVENTS.md:3716`).
- **Meter.** It rises while she is near the source.

Nothing teaches that a halo equals noise. The one noise bubble is gated on the amber caret, and the tutorial's yeller and market stall never reach it. The yeller is the only noisy tutorial source she passes close to, and he stays at max caret 0. I did not measure on screen whether his halo is drawn.

## 4. How many messages can be up at once, and whether anything ranks them

Up at once:
- One thought bubble (cloud, picture, at most one sign).
- Its HUD thought line.
- The teaching line (`Teach`, 7 s, hud.tscn `Root/Teach`).
- The header, clock and meters.
- The `HomeArrow` and `TaskArrow`.
- The exclamation mark over her.
- Carets on sources, screen-edge badges, and the halo rims (up to 8).

Ranking that exists:
- `HintWatch` ranks the eight hints against each other, and the exclamation mark wins over the bubble and the HUD thought line.
- The halo has its 8-source cap.

There is no ranking across channels. The thought line sits above the teaching line and both can stand together, and the teaching line is not lowered for a bubble.

## Amendment 1: the use-the-crosswalk bubble

**Condition.** `use_zebra_watcher.gd:53` returns false unless the tile is `TileType.ROAD`. A crosswalk's stripes are `TileType.CROSSING` (`city_map.gd:1408`), so standing on the stripes does not ask. The watcher has no `is_over()` (default `hint_watcher.gd:46` returns false). Once up, the bubble stays its full 4 s (`hint_watch.gd:185-197`) even after she moves off the road onto stripes or sidewalk.

**Reproduced.**
- Day 1 seeds 5152 and 71717 and day 2 on all three seeds went up on a ROAD tile (`(78,86)` or `(81,86)`), at t=0.9 s, on the route.
- It stayed up for 11 steps on ROAD, 22 on SIDEWALK, and **7 steps (0.7 s) on CROSSING**.
- It came down on SIDEWALK at t=4.9 s.
- This is the player's complaint: it is up while she is on the stripes.
- The rig run on seed 4242 stepped into the road "at a zebra" five times and got no `use_zebra` bubble, because it entered on stripe tiles directly. So whether it shows depends on whether a ROAD tile is touched first.
- `EVENTS.md` says "the one a step into the road shows" is intended. The probe's cell-centre path overstates how often a real player touches ROAD before the stripes.

## Amendment 2: can each hint go up or stay up while she already does what it asks

| Hint | Guard | Gap |
|---|---|---|
| `use_zebra` | `:53`, plus the armed flag | Yes, as above: up through stripes and onto the far sidewalk. |
| `cross_street` | Asks only while she is walking along a sidewalk (`:95`). `is_over` (`:68`) fires only when the arrow direction changes. | **Yes**: stays up while she steps onto the stripes and crosses. Observed 5 steps on CROSSING with it up. `EVENTS.md` says this is intended ("on the stripes and on the road the arrow is still true"). It ends on the far sidewalk, or at 4 s. It also went up again on day 2 seed 71717 at t=19.0 s (`(102,118)`, arrow left), after she had crossed once. |
| `walk_wide` | The amber caret itself moves with her (its net uses her motion, per the cues skill). | **Yes**: there is no `is_over`, so once up it stands 4 s even if she has already swerved wide and the caret has gone. I did not reproduce a swerve. |
| `turn_back` | `is_over`: she has walked away a quarter tile, or the arrow stops being true. | No. A bubble with no arrow stands its time until she walks away. |
| `back_to_route` | Does not ask while she already walks the arrow's way (cosine 0.7). Comes down after 8 px walked the arrow's way. | No. |
| `way_to_park` | None on heading. It fires at the start and when the park comes into view whatever she is doing. | Mild: the start bubble goes up regardless of heading and stands 4 s (day 1, seed 4400 t=0.1 s to 4.1 s). It has no direction. |
| `chalk_mark`, `walk_through_hut` | Once per mark or door. | Neither tests whether she is already heading there. The hut bubble can go up as she is walking in (not reproduced). |

## Other findings

- **On the doorstep.** On day 2 `use_zebra` went up at t=0.9 s on the route, about seconds after the start, on 3 of 3 seeds. On day 1 it did on 2 of 3 and displaced `way_to_park` (seeds 5152 and 71717).
- **Rationing at the end of the walk.** After a full day-1 or day-2 walk the ledger still showed `walk_wide` 2 to 3 shows left and `cross_street` 1 to 3. So rationing is not what hides the yeller and dog walker.
- **The brief changed on disk.** Its two amendments were added, which I took as deliberate.

## Needs a person to judge

Whether the bubble on stripes is wrong in play. The probe path cuts across road tiles, so it may over-count. The keyboard and joystick path onto the stripes is worth a look by eye.

## Architecture questions

Not applicable: no code changed. The scratch probe is `/Users/krause/workspace/nappy-claude/.claude/worktrees/tutorial-noise-bubbles/tests/probes/zz_hint_walk.gd` (untracked, not committed). A design can reuse it by running `tools/test.sh probes/zz_hint_walk.gd`.

result: Investigation reported in full, no code changed and no PR opened. `cross_street` cannot fire for the yeller or dog walker because both are walked-through. `walk_wide` never fires for the yeller (max caret 0) and fires for the dog walker only when no higher hint is up. The `use_zebra` and `cross_street` bubbles both stay up while she is on the crosswalk stripes. `walk_wide` has no early end, so it also stays up after she swerves wide.