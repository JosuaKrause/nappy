# The resistance's graffiti: the two plans, the debate and the probes

**Why it is here.** The queue entry amber-plover (graffiti on buildings and posters grows with the resistance's
tasks) was planned twice, apart, by a Fable planner and an Opus planner, who then criticized each other's plan,
answered, and signed one joint plan. The signed plan is `docs/todo/2026-12-14-amber-plover/plan.md`; this folder is
the evidence behind it: the two first plans, the critiques, the discussion, the draft the second round answered, the
signed copy, and the probes whose numbers the plans quote. The record of what was decided is under `docs/decisions/`
(`tools/decisions.sh amber-plover`).

**What it proves, and its limits.** Every figure is from a headless probe over ten generated cities and every route of
days 7 to 14, a tag counted as seen when its 32 by 30 pixel box meets the view at a cell's middle. None is from a played
day, a suite or a baked atlas, and a probe is a measurement, not a test.

**Where.** The probes ran against main at `7ec245edac82d37b44fca1ffd0c072d99a518b64` (the first plans and the
critiques) and at `b4aaa8aa8a8357c52dcc8e099d8907c35a8657cb` (the discussion's probes and the joint plan). The
files `design.md`, `plan-opus.md` and the two critiques are read against the first, the rest against the second.

**How a probe is run.** From a detached checkout of the revision named in the plan that quotes it, with a Godot 4.7.2
engine: copy the script to `tests/probes/` and run `tools/test.sh probes/<script name>`; a script prints its lines
with the prefix its header names (`GRAFFITI`, `COST`, `HASH`, `CMP_CITY`, `VANS` and so on). The `.out.txt` and
`run-N.txt` files are what each printed, kept whole. The scripts depend on the code of those revisions and are not
expected to run on a later main.

## The files

| File | What it is |
|---|---|
| `design.md` | The Fable planner's first plan (58 KB): the numbers, the places, the classes and the pull requests. `joint-plan.md` holds where they differ. |
| `plan-opus.md` | The Opus planner's first plan, made apart from the first. `joint-plan.md` holds where they differ. |
| `critique-of-fable-by-opus.md` | The Opus planner's critique of `design.md`. |
| `critique-of-opus-by-fable.md` | The Fable planner's critique of `plan-opus.md`. |
| `discussion/r1-fable.md`, `discussion/r1-opus.md` | Round 1: each planner's answer to the critique of their plan, point by point, with the two points that turned on a number. |
| `plan-draft.md` | The joint plan as the Fable planner drafted it after round 1, for the Opus planner to answer. |
| `discussion/r2-opus.md` | Round 2: the Opus planner's answer to the draft, fifteen corrections. Where it says `plan.md` it means `plan-draft.md`. |
| `joint-plan.md` | The signed plan as it was signed. The queue's copy, `docs/todo/2026-12-14-amber-plover/plan.md`, has the same decisions with its paths pointing here. |
| `probes-fable/` | The Fable planner's probes `graffiti_plan_sites.gd`, `graffiti_plan_trucks.gd`, `graffiti_plan_view.gd`, `graffiti_plan_cost.gd` and the round 1 probe `graffiti_round1_mix.gd` (the order of later tasks), with the lines each printed (the `.out.txt` files). |
| `probes-opus/` | The Opus planner's probes `graffiti_plan_opus.gd` to `graffiti_plan_opus_4.gd` (the first plan), `graffiti_compare_5.gd` (both plans' rules on the same cities), `graffiti_hash_6.gd` (the truck's dice: a string's hash modulo 4), `graffiti_mix_7.gd` and `graffiti_joint_8.gd` (the mixed order and the joint plan's numbers), with the run files `run-2.txt` to `run-8.txt`. |

**Left out.** The planners' task text, which names folders of the machine it was written on, and anything over 1 MB;
nothing else was over 1 MB. Every file was read before it was committed, and no path of that machine, user name or
session identifier remains in it.

**Footprint.** 34 files.
