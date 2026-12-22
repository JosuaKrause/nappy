# One rule for speeds and distances: the two plans, the debate and the probes

**Why it is here.** The queue entry snowy-ferret, things going slower up and down the screen than sideways, was planned
twice, apart, by a Fable planner and an Opus planner, who then criticized each other's plan and signed one joint plan.
The signed plan is `docs/todo/2026-12-21-snowy-ferret/plan.md`; this folder is what it was made from. Where a file here
differs from the signed plan, the signed plan holds. The record of what was decided is under `docs/decisions/`
(`tools/decisions.sh snowy-ferret`).

**What it proves, and its limits.** Every figure is from a headless probe on a scratch copy of the tree with the new
streets on (commit 7984276868b1a481765eca81f0f87c9f9ba600e2, a head of pull request #2511, kept at refs/pull/2511/head), or is arithmetic from constants named beside it. None is from a played day or a suite of
the repository, and a probe is a measurement, not a test. The scripts depend on the code of that commit (the Opus
probes on `opus/prototype.patch` as well) and are not expected to run on a later main. Each script's header says how it
is run; the `.py` scripts run with `python3 -I`, and each `.out.txt` is what its script printed, kept whole. Paths that
named a local checkout or an unpublished working file are replaced by words saying what they were.

## The files

| File | What it is |
|---|---|
| `brief.md` | The task both planners were given, with the amendments sent to the critics and for the joint plan. |
| `design.md` | The Fable planner's plan. |
| `plan-opus.md` | The Opus planner's plan, made apart from the first. |
| `critique-of-fable-by-opus.md` | The Opus side's critique of `design.md`. |
| `critique-of-opus-by-fable.md` | The Fable side's critique of `plan-opus.md`. |
| `discussion/plan-draft-1-fable.md` | The first joint plan, drafted by the Fable side. |
| `discussion/r2-opus.md` | The Opus side's answer to that draft: it signs once its six replacements are in. Where it says `plan.md` it means the draft. |
| `fable/design-before-the-two-settings.md` | The Fable plan as it stood before the player's words that the shares are settings. |
| `fable/snowy_ferret_numbers.gd`, `.out.txt` | The game's own formulas asked of lengths as walked (lines N1 to N7). |
| `fable/snowy_ferret_walks.gd`, `.out.txt` | The quickest walk from her door to every calm area of 24 cities ("W"). |
| `fable/snowy_ferret_roles.gd`, `.out.txt` | Which events' loud reaches lie near the two bounds a role is held against. |
| `fable/readers.sh`, `.out.txt` | Every line under `src/` that measures a length or advances a place. |
| `fable/lights_joint.py`, `.out.txt` | The lights' cycle built three ways, for one car alone. |
| `opus/numbers.py`, `.out.txt` | The Opus plan's arithmetic. |
| `opus/prototype.patch` | A rough build of the rule with a switch for three games, which the Opus probes ran on. |
| `opus/sf1_passes.gd`, `.out.txt` | What walking past an event costs along each kind of street ("Probe 1"). |
| `opus/sf2_walks.gd`, `.out.txt` | How long her walks are, and how often counting tiles ranks two calm areas wrongly ("Probe 2"). |
| `opus/sf3_crowd.gd`, `.out.txt` | The crowd and the cars under the rule ("Probe 3"). |
| `opus/sf4_chases.gd`, `.out.txt` | One chase run sideways and up the screen ("Probe 4"). |
| `opus/sf5_scale.gd`, `.out.txt` | A pass near and from the far sidewalk at larger noise radii ("Probe 5"). |
| `opus/lights.py`, `.out.txt` | The lights' cycle built four ways, for one car alone. |
| `opus/lights_slow.py`, `.out.txt` | The same for a car of its own pace, the slowest and the fastest. |
