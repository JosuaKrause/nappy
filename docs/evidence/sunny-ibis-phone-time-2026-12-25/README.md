# What the phone spends its time on, and what comes next against the lag

**Why it is here:** the order of the next steps in `docs/todo/2026-12-25-sunny-ibis/plan.md` rests on these figures.

**The claim and its limits.** Two frame records of the player's phone say how much each system costs there. Replays of both
walks on a desktop say what is inside each system. **No saving here was measured on a phone.** A figure for the phone is
the desktop's share of a system laid on the phone's cost of that system, and is marked "reckoned".

## What the phone spends

Day 1, medians, in ms. The record of 2026-12-25 (build da9c843c2), the one of 2026-12-24 (build fd2175873) in brackets.

| A tick (30 a second) | 200 people | with the 34 cars |
|---|---|---|
| crowd | 9.6 (9.3) | 17.0 (15.1) |
| events, with a picture's share of their looks | 5.0 (4.2) | 4.7 (3.6) |
| her step, the hints and other unnamed work | 2.4 (2.0) | 2.5 (1.5) |
| the baby's sweep | 1.0 (0.9) | 1.2 (1.0) |
| the engine after the tick | 1.0 (1.0) | 1.3 (1.2) |

| A picture | 200 people | with the 34 cars |
|---|---|---|
| renderer | 5.8 (4.8) | 6.9 (5.5) |
| halo and edge badges | 4.0 (3.7) | 5.5 (5.5) |
| scenery | 0 (0), mean 1.5 (1.3) | 3.2 (2.2) |
| browser, after the picture | 2.1 (2.0) | 2.6 (2.3) |
| getting ready to draw | 1.5 (1.1) | 2.3 (1.2) |
| HUD and the rest | 1.3 (1.1) | 1.8 (1.3) |

- **The 34 cars cost 6 to 7 ms a tick**, 0.17 to 0.22 each. A person costs about 0.05.
- With cars the means of the later record are 29 ms a tick and 24 a picture. At full speed that leaves about 5 pictures a
  second; the phone shows 12 because the game runs at 81 in 100 of its speed.
- To hold 30 pictures at full speed, a tick and a picture together have to fit into 33 ms.

**The later record is slower because the phone was, not because of the build.** On the desktop, the same walks on both
builds, two runs each (`results/two-builds.txt`): with cars da9c843c2 is 4 to 9 in 100 cheaper in the crowd and 23 to 27 in
the halo and badges. Only the events' tick grew, by 1 to 9 in 100. On the phone the halo costs the same in both records and
nearly everything else rose. That the phone itself ran slower is inferred; whether it was warm is not known.

## Where the crowd's time goes

Desktop page, main at 99825a3a1, two runs, load 6 to 12 (`results/parts.txt`). **The timers make these too high**: the
crowd's tick with cars is 15.7 to 15.9 ms here and 10.5 to 10.8 without them, on a quieter machine. Read them as shares.

| What the 34 cars add, a tick | ms |
|---|---|
| their own steps | 2.9 to 3.1 |
| what she means to each car (`Crowd._tell_the_cars_of_her()`) | 1.4 to 1.5 |
| who goes at a junction | 0.7 |
| people on the road | 0.6 |
| the lanes' queues | 0.3 to 0.4 |

- **About half of what the cars cost is the crowd's pass over them**, not their own steps: 55 in 100 on this commit, 43 in 100 with
  the walkers' plans of #2851 in (`results/walkers-and-cars-on-plans.txt`).
- The walkers' steps do not get dearer with the cars in. Only their look at the curb does, by about 0.3.
- About 5 cars a tick have their way past her worked out. For 4 of the 5 the answer is that she means nothing to them.
- Inside a car's step: its speed about a third, the end of its tick about a fifth, the rest in small parts.

## Where the rest goes

| Desktop page, with cars | ms |
|---|---|
| halo, a picture | 3.2 to 3.5: projecting the sources 1.8 to 2.1 (events 1.0 to 1.5), going through the 200 walkers 0.8, picking 0.3, rims 0.2 |
| events' tick | 2.9 to 3.0: asking about 425 plans whether to stream 1.1, the events' own steps 0.8 |
| the live events' looks, a picture | 1.6 for 33 to 36 of them |
| hints, a tick | 0.8 to 1.0, of it the turn-back hint 0.4 |

**Drawing is well gated.** On the phone 1 to 2 events and 1 to 2 pieces of scenery draw again in a picture. The crowd
draws 17 times in a picture with no tick, which are the walkers in view between two ticks, and 38 in one with two ticks and
the cars. The badges drew once in each record.

## What each candidate saves

On and off in turns of 24 ticks inside one run, four runs each, with timers, cars in, ms. Two equal halves of a run differ by
up to 0.36 in the whole crowd tick (`results/turns-equal-halves.txt`), so a crowd figure under about 0.4 is weak.

| Candidate | Saves here | Phone, reckoned | Does it change anything seen |
|---|---|---|---|
| walkers' plans (#2851, at 9e77df34a) | 1.5 of 12.3 a tick (1.3 to 1.6) | about 2 a tick | no, by its own suite |
| only the plans near her are asked to stream | 0.67 a tick (0.63 to 0.71) | about 1.1 a tick | no, see below |
| events that never come in reach are not projected | 0.3 a picture (0.28 to 0.33) | about 0.6 a picture | no, see below |
| the turn-back hint asks only bodies near her | 0.15 a tick | 0.2 to 0.35 a tick | no; needs a bound that holds for every row |
| step 3, cars out of her reach: **upper bound** | 0.3 a tick (0.05 to 0.47) | under 0.5 a tick | not asked |
| cars off screen keep no picture | 0 | | |
| events off screen skip their look | 0.02 a picture | | |
| a cheaper first look at the walkers for the halo | 0.07 a picture | | |
| a kept list of walkers near her for the halo | 0.1 a picture | | |
| the halo's projection sampled only where the two are near | 0 | | |
| a crosswalk too far off is skipped in the question about her | 0.07 a tick | | |

The three tried together in the second round (the kept list, the sampling, the crosswalk) made 38 of 2150 ticks different, and
9 of 1918 on the other walk. Which of them does it was not looked for, since none is worth building.

**What a walker costs with plans in** (`results/walkers-and-cars-on-plans.txt`, ms a tick, cars in): 124 on a quiet tick 0.8
together; 30 on a plan and asked all the same 1.3; 10 who come to a next tile 1.2; 14 who get no plan 1.1; 21 in view 1.0.

**What "nothing moved" rests on.** The two patches in `patches/`, applied together to 99825a3a1, against main: the place,
heading and speed of everybody in the crowd, each event's place, caret and landed points, every event's rim and her
excitement are the same on every tick (`results/same.txt`). Day 1 on both walks counts whole, about 2000 ticks each. The
replays of days 3, 5, 9 and 13 count for 580 to 1460 ticks: she is set down on a walk made on day 1, and the day ends in a loss
there. **No suite was run on the patches**, and they bring no test.

## The next steps, in order

Each is one pull request. Savings are the desktop's, then the phone's as reckoned, in ms.

1. **The small ones outside the crowd**: the two patches and the turn-back hint. 0.8 a tick and 0.3 a picture; phone about
   1.4 and 0.6. Risk low. No debate: a plan's distance and an event's silent distance are facts the code already has.
2. **Step 2 of the plan, with the curb's look.** Coming to a next tile costs 1.2 and being asked on a plan 1.3; about 1 of the
   2.5 looks reachable, which is worked out and not measured. Phone about 1.3. The comparing suite proves it. The longer run
   is in the signed plan; the curb's part is not, so that part goes through the debate.
3. **Telling the cars of her.** 0.9 for about 5 cars, 4 of them for nothing. At most about 0.6, if a cheap test knows
   beforehand; phone about 0.8. **It touches the fairness contract, so it goes through the debate**, and
   `tests/probes/plush_lark_table.gd` has to come out the same as on main.
4. **Step 4 of the plan**, queues and junctions kept. At most 0.5, about 0.35 likely; phone about 0.5. In the signed plan.
5. **Step 3 of the plan is last, or dropped.** Its upper bound is 0.3, where the plan reckoned 0.6 to 1.0.

**All of it is not enough for 30 pictures.** With #2851 and steps 1 to 4 the phone would come from about 29 ms a tick and 24 a
picture to about 23 and 23: 13 or 14 pictures a second at full speed in place of 5. That is reckoned from reckoned savings.

## What only the player can decide

Figures for the phone, reckoned, in ms. Each changes what is seen or how the street plays, so none is proposed as a step.

| Change | Saves |
|---|---|
| half the cars on a phone (17) | 3 to 3.7 a tick |
| 50 of the 200 people fewer | about 2 a tick |
| people out of view step every second tick | up to 2.8 a tick; ends the proof that everybody walks as before |
| cars out of her reach step every second tick | about 0.9 a tick; the same |
| the halo worked out on every second picture | about 2.4 a picture; a rim or a caret comes one picture late |

How they are reckoned, from the tables above: half of what the 34 cars cost there; 50 people at what one costs there with #2851 in;
half of the 4.4 ms those out of view cost here with it in, times about 1.3; a little under half of the halo and badges' 5.5.

Fewer cars or people change what a walk costs, so they are a balance change.

## Not measured

- Anything on a phone but the two records. The renderer, the browser's own time and the engine after a tick are about 4, 8 and
  2.5 times dearer there than here, and what is in them was not looked into. Together they are about 11 ms with one tick and
  one picture.
- The GPU's side: the page's draw calls were dropped, so that this machine's software renderer would not be measured.
- Any time on a day other than 1. A build with all steps in it.
- The scenery queue, about 3 ms a picture on the phone while she walks.

## Commits

- The parts, the small changes and the two patches: main at `99825a3a1b00394e06507ce2892001d0162b4f97`.
- Everything with walkers' plans: `9e77df34a8313d8e8f7971c79e64f38b078d9664` (`refs/pull/2851/head`; fetch that ref first).
- The two phone builds: `fd2175873fcd8a9f0aa1d45cd0fbd2da018adfb4` and `da9c843c23c0674dcc43f4a2424d5408ff04e1a0`. The page's
  engine files are those of the first, taken from the release candidate's page while it was up.

## How to run it again

In a clean checkout of one of the commits, with `tools/check.sh` run once and this folder's `probe/` beside it:

```sh
python3 probe/patch.py <checkout>   # the timers; --bare for none, --protos, --round2 or --round3 for what is tried
godot --headless --path <checkout> --export-pack Web <site>/index.pck   # beside the page's own index.html, .js and .wasm
node probe/run.mjs --browser <chrome> --site <site> --dpr 1 --nodraw --out out/<name>.json \
  --query '?way=a' --plan 'until:[pt] done;wait:500'
python3 probe/read.py out/<name>.json   # or turns.py for a run with &builds=2
```

`way=a` is the walk of the first record, `b` of the second. `patch.py` wants them as `way-a.json` and `way-b.json` beside it:
`{"seed": n, "way": [[tick, x, y], ...]}`, the tick being the running sum of a record's `physics_steps` once she plays.
`&builds=2` takes turns, `&turn=plans` with it turns the walkers' plans on and off in place of the prototypes, and `&plain=1`
leaves the fine timers out. Natively the same are `PT_WAY`, `PT_DAY`, `PT_OUT` and `PT_FORCE=0` or `1`, which also writes the
digests `same.py` compares. Runs were in headless Chrome 159 at 412 by 860. `results/loads.txt` has the machine's load.

## Files

- `nappy-frames-*.json.gz`: the two phone records, every row, only the white space gone.
- `probe/`: the timers, the prototypes, the replay and what reads the results. `results/`: what they print.
- `patches/`: two changes ready for a builder.
- `results/turns-cars-far-first-try.txt`: a first try at step 3's bound, whose own test cost as much as it saved. The later
  one is the figure used.
