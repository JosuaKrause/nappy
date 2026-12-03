# frosty-raven — The crowd tick's extra cost, attributed to the refactor's steps (frosty-raven) · 2026-12-03

The ask: split the roughly 700 µs a tick that head's crowd tick (fc29914e6) cost more than v0.29.0's between the mover base,
the lane interface and the rest, with the same probe (`probes/m159_crowd_tick_cost.gd`) on trees that differ by one step, and
say which part is worth a change. Measurement only; nothing was optimized. Figures, trees, rounds, load readings and the commands
to rerun every number: `docs/evidence/frosty-raven-crowd-tick-attribution-2026-12-03/README.md`.

## What was done

Thirteen trees from v0.29.0 to head (a refactor step each, plus bisecting trees inside the first and the field-read stretches)
ran in batches of two started together, each pair adjacent on the ladder, the order alternating, with the machine's load and
the other agents' Godot processes recorded at every start. A step is the later tree's time minus the earlier tree's in the same
batch, the median over its batches. Rounds run one after another were not comparable: the same tree moved by up to 25 percent
between rounds, so a first design of three rounds of unpaired trees was dropped for the paired one.

## What was found

Paired medians, µs a tick, v0.29.0 to the commit after the refactor's step 4b: +777 in all.

- **The mover base is 24 (3 percent).** One mover with two strategies (#847) is -13, the LaneMover base class (#856) +37. It is not where the cost is.
- **The lane interface is 324 (42 percent).** The narrow `Lane` inner class (#1261) is +191, the strategies asking where their mover is through it (#1336) +133. Almost all of it is in the agents' step; the doors part is +34 and the resolve and player parts +24 and +28 in #1336.
- **World passability is 155 (20 percent)**: one blocked record and one navigator every mover uses (#817) +94, one WorldMap for the city and the building (#835) +57.
- **Yielding to event figures (#895) is 104**, the field-read family from the Tuning move to the commit before the lane interface 121 (not bisected finer), GiveWay (#888) 30, propose-check-commit (#891) 12, step 4b 18.
- **Stepping the crowd on the physics tick, drawn interpolated (#890), costs nothing a tick (-5).**
- **The lag cuts after step 4b took 616 back.** Main (531d62f71) measured directly against v0.29.0 is +143 µs (ratio 1.088; five batches, four of them clean, +130 to +268 across all five). That direct reading is the measured figure; 777 - 616 = 161 is the steps' sum, 18 above it, because each step is its own batches (the lag cuts' two read -627 and -604) and the steps add up to the direct reading only within their spread. Main's extra is not 700. In the three days measured it is +91 to +603 on day 1 (234 agents; round 0's +603 is the outlier, the other four +91 to +226), +66 to +164 on day 9 (50) and +86 to +182 on day 14 (86).
- **The steps are commit costs, not shown to be cost-only.** The behaviour chains equal v0.29.0's in all 36 cases only for v0.29.0 itself; from #817 on 12 of 36 cases differ and from #890 on all 36, so a step may carry a behaviour change with its cost. Only the diagnostics are known to change nothing.
- **Diagnostics on main, behaviour unchanged (chains identical in every case):** reading the lane's 22 plain getters as the mover's own fields in the two strategies saves 30 to 52 µs a tick (2 percent); also reading its one-line delegations and position reads, and the crowd's own plain lane reads, saves 82 to 111 (5 percent). So about a third of the interface's cost is call-throughs of those kinds; the other 220 are in its remaining calls, and the part of it that came with the commits for other reasons, and was not separated.

## The design estimate

The sunny-osprey design estimated the crowd's share of a tick frame on days 1 to 3 at 4.0 to 4.3 ms. Main's whole tick on day 1 (234 agents), measured headless, is 3.08 ms as the median over its 13 complete runs (2.72 to 3.87 depending on the machine's load; the evidence folder's `by_day.py` prints it); the estimate is a windowed one and 1.3 to 1.4 times that (1.25 to 1.34 of a 3.2 ms tick), a gap a headless probe without the drawn frame's cost would be expected to leave. Days 2 and 3 were not measured and no windowed frame was.

The tick figure also overstates main's cost per second against v0.29.0: there the agents stepped every drawn frame (twice a tick at 60 fps), so main's tick-carrying frame is the one a frame budget feels, and a per-second sum is smaller than the per-tick difference.

## What is worth a change

Nothing is changed. Ranked by what a change could save, as a share of main's tick (the probe's 36-case mean, 1.9 ms; the steps were measured before the lag cuts, so each is an upper bound for main):

1. **The lane interface: at most about 320 µs (17 percent; 18 percent of a day-1 tick of 3.08 ms, where the two steps read +316 to +347 and +218 to +235)**, of which the call-through form is 105 (5 percent). Taking the 105 is a design decision, since it reads the mover's fields from the strategies again against the rule that fields are not API (designing-classes); the other 220 need a finer bisection first, inside #1261 and #1336, before anything can be said about them.
2. **Yielding to event figures: up to 104 (5 percent)**, bought a behaviour the player asked for; a cheaper way to ask would be the change.
3. **World passability: up to 155 (8 percent)**, spread over the shared navigator and the one WorldMap; no single change was identified.

## Rejected

- Unpaired rounds of the trees, as in the first measurement of the end remeasure: the machine's drift swamps steps of 10 to 40 µs.
- Treating a step as cost-only: the chains differ from v0.29.0's from #817 on, so no step is shown to change nothing but time; each is the commit's whole cost.

## Limits

Headless, debug build, an M2 shared with other agents' Godots (readings with one running at the start are marked F in the summary ). Two steps have one clean reading (v0.29.0 to #817, +94; the commit before the lane interface, +110) and one has none (#817 to #835, +57, all three batches started with another agent's Godot running), so 155 of world passability and 110 of the field-read family rest on them; readings with a foreign Godot at the start mostly sit inside the clean spread but one (round 6, #856's step, -126 against +34 and +39) does not. Whether a phone shows any of it is decided by the frame record, not by this.
