# Real-size vehicles on the streets: the two plans, the debate and the probes

**Why it is here.** The queue entry golden-pelican (real-size vehicles on footprint-sized streets) was planned twice,
apart, by a Fable planner and an Opus planner, who then criticized each other's plan, answered, and signed one joint
plan. The signed plan is `docs/todo/2026-12-14-golden-pelican/plan.md`; this folder is the evidence behind it: the two
first plans, the critiques, the discussion, the draft the second round answered, the signed copy, and the probes whose
numbers the plans quote. The record of what was decided is under `docs/decisions/` (`tools/decisions.sh golden-pelican`).

**What it proves, and its limits.** Every figure is from a headless probe, a script run on a scratch copy of main
outside the repository, or is worked out in the plan from constants named beside it. None is from a played day, a suite
of the repository or a baked atlas, and a probe is a measurement, not a test. The probes did not change the repository.

**Where.** The probes ran on scratch copies of main (an export with `git archive`): both planners' first probes at
main `26f9d0cb7e5acc1b55827901db99b793e5d5b656`, the Opus planner's route-tree run for its critique at
`0978a1d89b1d45d30ad6515702344961996d860e`, and the probe made for the review's corner finding at
`ed56fc68d0df7793f7bbe659206b701bfac4cde2`; the plan was read against `674aeeb1d610c4a9e1a344e19c53f458214c94a0`.
`probes-fable/README.md`, `probes-opus/odd-street-width.md` and the header of each script say what it was run against
and what it changed in its copy (the Opus planner's odd-width probe changes one constant, `odd-street-width.patch`,
with its paths made relative to the repository). One output has no header of its own:
`probes-opus/route-tree-odd-width.out.txt`, which section 5 of `critique-of-fable-by-opus.md` describes; its 638
failures are 636 of the route tree's suite and 2 of the narrow target's. The route tree's 636 alone, with its three
other suites passing, are in `probes-fable/route_tree_at_7.out.txt`, the file `plan.md` points at for the count. The
scripts depend on the code of those revisions and are not expected to run on a later main.

**How a probe is run.** `probes-fable/README.md` and `probes-opus/odd-street-width.md` give each command: export main
to a scratch folder, copy the script under its `tests/`, and run `tools/test.sh <suite>` there; the `.py` probes run
with `python3 -I`. The `.out.txt` and `.out.md` files are what each printed, kept whole.

## The files

| File | What it is |
|---|---|
| `design.md` | The Fable planner's first plan. `joint-plan.md` holds where the two differ. |
| `plan-opus.md` | The Opus planner's first plan, made apart from the first. `joint-plan.md` holds where they differ. |
| `critique-of-fable-by-opus.md` | The Opus planner's critique of `design.md`. |
| `critique-of-opus-by-fable.md` | The Fable planner's critique of `plan-opus.md`. |
| `discussion/r1-fable.md`, `discussion/r1-opus.md` | Round 1: each planner's answer to the critique of their plan, point by point. |
| `plan-draft.md` | The joint plan as the Fable planner drafted it after round 1, for the Opus planner to answer. |
| `discussion/r2-opus.md` | Round 2: the Opus planner's answer to the draft. Where it says `plan.md` it means `plan-draft.md`. |
| `joint-plan.md` | The signed plan as both planners signed it, "Still disagreed" empty. The queue's copy, `docs/todo/2026-12-14-golden-pelican/plan.md`, has its paths pointing here and carries the changes the review's fixer made after the signature, which its head names: a parked vehicle beside a junction standing where it is placed, in place of the signed rule (the shift out of a junction box, put in first, was taken back), the wreck row, the repair van's work site, the turn's least radius and the note on the city's new scale. |
| `probes-fable/` | The Fable planner's probes: `bodies_today.gd` (every catalogue row's body and gaps today), `across_224.gd`, `numbers.py` (footprints, the road, the horn, the map), `route_tree_at_7.out.txt` and `doors_at_7.out.txt`, with what each printed and its README. |
| `probes-opus/` | The Opus planner's probes: `lane_rules_d1.py` (the lane rules on the fixture), `sidewalk_gaps.py` (the gap beside each blocking object), and the odd street width probe (`odd-street-width.md`, `odd-street-width.patch`, `route-tree-odd-width.out.txt`), with what each printed. |
| `probes-review/` | The probe made for the review's corner finding, by the fixer of the review, not a planner: `corner_shift.gd` (over six seeds and fourteen days, every parked vehicle standing within its real-size half-length of a junction box, its shift out of the box along its sidewalk, which spacing lines of the day's placement that shift would move, and whether the moved footprint meets another body or its field enters a checkpoint door's gap), and `corner_shift.out.txt`, its `CS` lines. The plan keeps the measurement as evidence and does not take the shift: a parked vehicle beside a junction stands where it is placed (the plan's 4.2). |

**Left out.** The planners' task text, which names folders of the machine it was written on. Every file was read before
it was committed, and no path of that machine, user name or session identifier remains in it.

**Footprint.** 28 files.
