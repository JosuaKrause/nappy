# The shape of a noise's reach: the two plans, the debate and the probes

**Why it is here.** The queue entry azure-elk (the timings and the noise scale with the city), item "a noise carries along its
street", asked how far a noise should reach in each direction once the blocks are longer, after the player said a noise
need not be a circle (inbox #2389 in jolly-otter). It was planned twice, apart, by a Fable planner and an Opus planner, who
then criticized each other's plan, answered the joint draft over four rounds and signed one plan. The signed plan is
`docs/todo/2026-12-14-azure-elk/plan.md`; this folder is the evidence behind it: the two first plans, the critiques, the
discussion, the joint plan as it was signed, and the probes whose numbers they quote. The record of what was decided is
under `docs/decisions/` (`tools/decisions.sh azure-elk`).

**What it proves, and its limits.** Every figure is arithmetic over the cost table of `docs/COSTS.md`, or comes from one of
six small Godot probes that ran headless through `tools/test.sh` in a scratch copy of the tree and print what the real
catalogue and the real generator hold. No pass was walked and no day was played at the new shape, and every Godot probe ran on
streets of six tiles and blocks of 8, since the code has no blocks of 10 yet: blocks of 10 are a fixture in the probes. That
no day changes in the plan's steps N3 and N4 is reasoned, and the two placement probes those steps name are the gate. Every
peak is a start value, which the plan's last step measures. The probes changed nothing in the repository.

**Where.** Source revision `d49bd2c72222bd70792fa3182592dcbb3f110244`, the `main` both plans were read at (this folder is filed by `refs/pull/2409/head`). Scripts that read
`docs/COSTS.md` take the checkout as their first argument (`python3 opus/noise.py <checkout>`); each Godot probe (`*.gd`) is
copied into `tests/probes/` of a scratch checkout of that revision and run with `tools/test.sh probes/<name>.gd`, one at a
time, on Godot 4.7.2. They depend on the code of that revision and are not expected to run on a later `main`. The `.out.txt`
files are what each printed, kept whole.

## The files

| File | What it is |
|---|---|
| `design.md` | The Fable planner's first plan: the shape as a stretched distance with a fade where there is no street. |
| `plan-opus.md` | The Opus planner's first plan, made apart from the first: a px inside a block counts as a share, on each axis. |
| `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md` | Each planner's critique of the other's plan. |
| `discussion/r1-fable.md`, `discussion/r1-opus.md` | Round 1: each side's answer to the critiques. |
| `discussion/r2-opus.md` | Round 2: the Opus planner's answer to the joint draft the Fable side wrote: five departures agreed, four points left open, the corrections made in the plan. |
| `discussion/r3-fable.md` | Round 3: the Fable side takes the four points in the Opus planner's words and adds the check in the lint (N7) and the stream radius. |
| `discussion/r4-opus.md` | Round 4: the Opus planner's last word: signed, with the small corrections named one by one. |
| `plan.md` | The joint plan as both planners signed it, with its section 9 and its signatures. The queue's copy, `docs/todo/2026-12-14-azure-elk/plan.md`, points to this folder in place of the machine's, tells its section 8 as a choice built on a pick in place of two questions, and leaves out section 9 and the signatures, which the record holds. |
| `progress.md` | The Fable planner's working notes of the second restart: what was ruled on the peaks, the dog walker and N3, and what was not done. |
| `fable/` | The Fable planner's probes: `shape_numbers.py` (arithmetic over the cost table for its first plan) and `noise_shape_rows.gd` (every row that makes a noise, with the numbers the shape's contracts read), each with its output. |
| `opus/` | The Opus planner's probes: `noise.py` (a copy of the game's curve and of the cost table's pass; the other arithmetic scripts import it), `forks.py` (what was weighed), `draw.py` and its picture `shape.png` (one noise of 210 px at four places on blocks of 10, today's circle dashed), with outputs. |
| `critique/`, `fable-critique/` | The probes of the two critiques. `critique/` holds two Godot probes (every row's contract numbers, the masts of 40 cities, where the dawn stands 2,168 noisy things, how far from a junction box it stands them) and the Opus side's arithmetic; `fable-critique/` the Fable side's checks of the Opus arithmetic. |
| `fable-joint/` | Round 2, the Fable side: how a street row's peak is set (three rules side by side), the margins behind the dog walker's and the protest's factors, and re-runs of the earlier scripts whose `*.rerun.out.txt` equal their first outputs byte for byte. |
| `fable-r3/` | Round 3, the Fable side: how far in px a reach gets along a street and in any direction, and the counts of who reads a reach (`counts.txt`). |
| `opus-r2/` | Round 2, the Opus side: two Godot probes. `masts_and_edges.gd` asks whether all six masts find a place on blocks of 10 and where today's grown rect and a box round the thing disagree at the edge; `masts_stand_and_axes.gd` where the masts stand and whether any noisy long body lies off an axis of the screen. |
| `opus-r4/` | Round 4, the Opus side: `who_pursues.gd`, which rows answer `pursues()`, with their noise. |

**Left out.** The planners' task text, which names folders of the machine it was written on; the copies of the plan made before
each round's edit and the scripts that made the edits; Python's cache. The four copies of `noise.py` are identical, since each
script imports the one beside it. A machine path became a relative one in the discussion, and in two probe scripts:
`critique/mouth_park_box.py` takes the checkout as its argument and reads `noise.py` beside it, and `critique/box_factors.py`
reads `fable/shape_numbers.py` from this folder. Text is otherwise as it was written.

**Footprint.** 62 files, about 560 kB.
