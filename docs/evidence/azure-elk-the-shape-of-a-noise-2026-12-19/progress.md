# Round 2, progress (the Fable planner who took over at the second restart)

`plan.md` beside this file is being finished as the joint plan. New arithmetic of this round is in
`fable-joint/` (each script with its output).

## Done

1. **The peaks: ruled, the even period on both kinds of street** (the Opus form).
   `fable-joint/three_rules.py`: weighting by where a row stands moves the loudspeaker's factor
   from 0.891 to 0.906 and the curfew's from 0.882 to 0.898. Under the even period a
   loudspeaker's pass by where masts really stand is 13.9 where it is 14.5 today, the curfew's
   71.2 where it is 73.0, the man who shouts 10.6 where it is 10.9. The weight would make a mast
   on a street cost 16.1 and rests on a count taken on blocks of 8.
2. **The dog walker: ruled, 0.882.** His cost through his middle is 46.8, 1.2 under the wall line;
   it reaches 48.0 at a factor of 0.899 (`fable-joint/margins.py`). The copy is exact for his row
   (15.3 and 42.7, both as `docs/COSTS.md` has them). The signed plan already signs the protest at
   0.8 under. T3 pins his role by name, as the protest's is.
3. **N3: ruled, no plan is handed a distance.** A plan's question that gives a verdict takes the
   map's distance as an argument; filters and contracts ask the row's own bound. Counted: 387
   calls of `EventPlan.new(` against 19 calls in `src` and 57 in `tests` of the questions that
   change. A row cannot answer from its own lattice: `BuildingPlan` stands the mouse of the alley
   and the fire in the building with the city's rows.
4. **The file lists**: every named file exists at d49bd2c72; the readers found in round 2 are read
   and placed (`plan.md`, section 3). `EventCarDriving.gap_to_her()` is a body's gap, not a reader.
5. **Re-run**: `noise.py`, `peaks_whole_period.py`, `period_peaks.py`, `checks.py` and `places.py`
   give their round-1 outputs byte for byte (`fable-joint/*.rerun.out.txt`). `docs/COSTS.md` is the
   same at d49bd2c72 and on main.
6. **The board's form**: read; citations checked against the playtest files.

7. **`plan.md` is written whole.** "Still disagreed" holds nothing the Fable side keeps open; its
   section 9 lists five departures from round 1 for the Opus planner to answer, and one sentence
   of the entry that reads against the plan's "told" (the orchestrator's to decide).

## Left

Nothing for a planner: **`plan.md` is signed by both** (round 4, `discussion/r4-opus.md`). For the
orchestrator: filing it, with the entry's sentence rewritten (`plan.md`, section 9).

## The Opus planner's answer (2026-12-19)

- `discussion/r2-opus.md` is written: the five departures agreed, four points left open, the rest
  corrected in `plan.md` and listed there. Signed in round 4, after N7 and the stream radius.
- Two Godot probes and their outputs: `opus-r2/`.
- Two items of "Not done" below are now checked: the masts on blocks of 10 (87 of 144 in a box, and
  all six find a place) and long noisy bodies off an axis (none of 145).

## Not done, and said in the plan or the report

- No Godot run: every figure is arithmetic over `opus/noise.py`. That no day changes in N3 and N4
  is reasoned, not run; the placement probes are those steps' gate.
- Where the masts stand was counted on blocks of 8 (164 of 240 in a box); not on blocks of 10.
- Whether any noisy standing body lies off an axis of the screen was not checked in the catalogue;
  the plan states the bound and that it cannot jump.
- The readers' table was checked by search and by reading the callers named in it, not by reading
  every file of the step lists whole.

## The Fable planner's last answer (2026-12-19, round 3)

- `discussion/r3-fable.md` is written. **All four points are taken in the Opus planner's words**
  and worked into `plan.md`: its rule (section 2), the readers' table, N2 to N5 with a check each.
  **Signed by the Fable planner, not yet by both.**
- Added: N7, a check in the lint that a reach is read only in listed files (taking the reaches off
  `EventPlan` stops 10 of the 26 files under `src` that read one). Found: the stream radius
  (900 px) held against the widest field, in N5.
- Counted for point 4: 27 calls in nine suites and 5 in four probes ask an `EventPlan` a reach.
- `plan.md` is no longer than it was (30,588 bytes against 30,590; 386 lines); section 9 is short.
- Arithmetic and counts: `fable-r3/`. No
  Godot run in round 3. #2404 is merged since round 2, so the plan no longer names it.
