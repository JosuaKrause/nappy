# sunny-ibis — What she means to a car's way: each number is worked out once · 2026-12-25

The player, of the lag: "most of the time a movement path doesn't change. you can compute it once. you only need to recompute it if something unexpected happens" (inbox #2819 in spotted-otter), and "The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again" (inbox #2808 in grassy-pelican). Step 1 of a design two planners made and signed (`docs/todo/2026-12-25-sunny-ibis/what-she-means-to-a-car-plan.md`). Its step 2, a car that keeps its own speed, stays open in the queue.

**What it is.** Every car near her asks on every tick what she means to the way it will drive (`WayPastHer.of()`), and most of what that cost was the same numbers worked out again. The rule, its order and which car is asked are as they were.

- **A vehicle at a place, facing a heading, is an object of its own** (`VehicleThere`): its ground as seen, its half and its angle are worked out as it is made, and it answers which side of it she touches, how soon she could, where she walks past it and when it is past. `VehicleTouch` keeps what is asked of the vehicle alone.
- **A way is laid for its vehicle** (`DrivenWay.new(vehicle)`), and each piece hands out the vehicle standing where it begins, made when it is first asked for. So the question, `RoadShare.asks()` and `room_along()` no longer take the vehicle beside the way.
- **Her ground works out her reach and her stroller's place once**, and `seconds_to_reach()`, the innermost sum, has its halving written out.
- **Somebody who is, and stays, clear of all its sides sweep is done with at once** (`VehicleThere.stays_clear_of_its_band()`): half of the drawn cases.
- The least time to a crosswalk is worked out when a stretch needs it, and, for picking the crosswalks near a car, what she leans over their edges once a tick.

## The same answers

- **`tests/test_way_past_her_unchanged.gd`** (new) compares the question to the bit with its meaning written apart, where nothing is kept (`tests/fixtures/way_past_her_reference.gd`), over 6,000 cases drawn from a seed: pace, room, hold and setting off. Each kind of answer has a stated share of the cases. The reference was compared with `main`'s own question first and was equal in all of them. Eight mistakes put in on purpose each turned it red: the band asked without its side, the first crosswalk's least time kept for the next, a stroller left behind on her walk and five more. **Its price** is that a mend of the rule is made in the reference too.
- **`tests/probes/plush_lark_table.gd`, seeds 1 and 2, is the same line for line as on `main`**, with its real turns and lights, and so are `plush_lark_off_the_main_road.gd` in each of its four lights and `leafy_magpie_who_meets_whom.gd` on days 1 and 9.
- **Everybody's place, speed and heading**, digested every 100 ticks (`tests/probes/lag_steps.gd`), are the same on days 1, 3, 5, 9, 13 and 14 of two cities, and on day 3 of both with a fire truck called.

## Measured

In turns of 24 ticks inside one run of the page, the question as it was and as it is, both walks of the phone's frame records, four runs each (`docs/evidence/sunny-ibis-car-question-step-1-2026-12-25/`), headless Chrome on a desktop, the 34 cars in:

| | before, ms a tick | after | less, by run |
|---|---|---|---|
| the crowd telling its cars of her | 1.32 | 0.88 | 0.44 (0.38 to 0.56) |
| the whole crowd's tick | 12.08 | 11.74 | 0.34 (0.16 more to 0.68 less) |

The plan reckoned 0.45. The whole tick cannot show a figure this small: two equal halves of a run differ by up to 0.36 there. **Nothing was timed on a phone**; the pass's share laid on the phone's crowd tick of 17 ms makes about 0.6 ms. A junction full of cars that turn is cheaper too: the asks take 1.7 to 2.4 ms a tick there where they took 2.2 to 3.3, natively.

## Built otherwise than the plan's words

- **`HerGround.is_within()` is new**: whether some of her is within so many px of a place. `VehicleTouch.is_out_of_reach()` and `VehicleThere` both need that sum, and the plan names no home for it once the question is no longer handed a `VehicleTouch`.
- **`VehicleTouch.half_extents()` is gone, and `straight_on_until()` takes no width of a horn's band**: nobody asks for either.
- **Which side she touches is asked only of somebody the vehicle is no further from than she reaches** (`seconds_until_touched()`): anybody else touches none. It takes 5 in 100 off the question over the drawn cases.
- **The band is asked of a way by the way** (`DrivenWay.stays_clear_of()`), which goes through its pieces as `touches()` does; the plan writes that loop into the question.
- **A route walk asks its row for its vehicle's ground once**, since a row drawn at a size of its own makes a new one at each ask.

## The two planners

Their plans, critiques, discussion and probes are `docs/evidence/sunny-ibis-plans-2026-12-25/`.

**The Fable planner gave up** a look inside the car before its way is laid (nothing in CI would reach it, it would be a second statement of the rule, and laying a way sets where a turn begins), a way kept in columns, an answer that holds what it is asked about, and its test of a whole crosswalk against the fastest car. **It held** that the look at whether she is too far off stays, that what an answer remembers of an arc's places stays in the answer, that the spare of the halvings is worked out from the stretch, that each kind of answer has a share of the suite's cases, and the band her walk stays clear of. In the last round it moved the band's margin from 0.01 to 0.05 px, which the first would not have covered in a slightly larger city.

**The Opus planner gave up** taking out that look (its own trial had it in), a fixed spare, one count for all kinds of answer, and putting the parts that are the same to the bit into step 2. **It held** the classes as they are, each with its own sums, and that the questions of a place move with no forwarder left behind, so four suites follow.

**Rejected by both:** one flat class, which would write the sums of four classes a second time; native code, the same rule in two languages, for about 0.3 ms more; asking the standing cars sooner now that an ask is cheaper, since cars would move on other ticks and the proof that nobody moved would be gone; keeping an answer while nothing changed, whose list of what must not have changed is long.

**On the player's phone** this step is measured only together with the engine's change and the rest of one day's work: the record
sunny-ibis-azure-heron, "Measured on the player's phone".

