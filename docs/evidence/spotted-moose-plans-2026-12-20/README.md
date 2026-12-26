# Where each new thing of the streets and the parks stands: the two plans, the critiques, the discussion and the probes

**Why it is here.** The queue entry spotted-moose (where the new things of the streets and the parks stand) was planned by
two planners, a Fable planner and an Opus planner, who planned apart, criticized each other's plan, discussed in three
rounds and signed one plan. The signed plan is `docs/todo/2026-12-19-spotted-moose/plan.md`, a copy of `joint-plan.md`
here. This folder is the evidence behind it: both first plans, both critiques, the three rounds, the signed copy and
the probes whose numbers the plans quote. The record `docs/decisions/2026-12-19-spotted-moose.md` says what each planner
conceded and held and what the plan set aside.

**What it proves, and its limits.** Every figure is from a headless probe, a script run on a scratch copy of main
outside the repository, or from reading the code. None is from a played day or a drawn picture of a placed thing, no
fixture of the plan exists in the game, and a probe is a measurement, not a test. The census (`probes/results.txt`)
counts the day's placements under a refused ground laid by hand (`probes/refused-ground.patch`); the walk
(`probes/opus-bend-run.txt`) is one count of one run for each line, six cities, on today's streets of 64 px; the plan's
"Not measured" says what is left (streets running across, a body two tiles long, anything on the new streets, a day's
count with vans of real length, the frame's time). The scripts depend on the code of the revisions below and are not
expected to run on a later main.

**Where.** The census ran on main at `0ae132ca24917970bdb7c76a342642e78410f8f1`. The walk ran on main at
`41f6959f577f8a1b83fa792c5d2e0834e575a8ca` with `probes/opus-bend.patch` applied. The plans and the rounds read the code on
main at `2fe5a9b494b33ff11a75da421b41de590380a59f`. The folder was filed in pull request #2460 (`refs/pull/2460/head`).

**How a probe is run.** Copy the script under `tests/probes/` of a checkout of that revision, apply the patch it names,
and run it by path with `tools/test.sh probes/<script>.gd`, one Godot run at a time, headless. The header of each script
gives its command and the environment variable it reads (`FURN` names the refused-ground rule of the census). The `.txt`
files are what each printed.

## The files

The Fable planner's first plan was written as `plan.md`; it is `design.md` here, and every other file of the working keeps the name it names itself by,
so a sentence that says `plan.md` means `design.md` here.

| File | What it is |
|---|---|
| `design.md` | The Fable planner's first plan, written apart from the second. |
| `plan-opus.md` | The Opus planner's first plan, written apart from the first. |
| `critique-of-fable-by-opus.md` | The Opus planner's critique of `design.md`. |
| `critique-of-opus-by-fable.md` | The Fable planner's critique of `plan-opus.md`. |
| `discussion/r1-fable.md` | Round 1, the Fable planner: its answers to the critique of its plan, and the joint plan one line per difference. |
| `discussion/r2-opus.md` | Round 2, the Opus planner: its answers to the joint plan the Fable planner drafted from both round-1 files. |
| `discussion/r3-fable.md` | Round 3, the Fable planner: each point of round 2 taken or held, and the plan revised in one pass. |
| `joint-plan.md` | The plan both planners signed, as signed. The queue's `plan.md` is its copy, with the three commits of this README's "Where" named by that README instead of by their hashes, since a governed doc names no commit, and with the trees given to the steps that lay them instead of to R1. Once steps P1 and P2 were built the queue's copy also drops them: rounds 1 and 2, the steps table's rows P1 and P2 and their waits-for cells, their brief and the sheets left to judge are gone from it, and the rows of steps 3 and 6 say that each casts the long shadow of its own shape. |
| `probes/results.txt`, `probes/furniture_curb.gd`, `probes/refused-ground.patch` | The census of what a day's events take of the curb, tile by tile, the probe that prints it and the patch that lays the refused ground. |
| `probes/opus-bend-run.txt`, `probes/opus-bend-probe.gd`, `probes/opus-bend.patch` | The walk down one sidewalk past a body at the curb: as main, with the walkers one lane over and with them bent round it, the probe, the run's output and the patch. |

**Edits to the working.** Where a file named the machine's scratch folder or the orchestrator's untracked briefs folder, it
names this folder instead; that is the only edit.

**Footprint.** 15 files.
