# The city at people's scale: the two plans, the debate and the probes

**Why it is here.** The queue entry sandy-penguin (the city drawn and modelled at people's scale) was planned twice,
apart, by a Fable planner and an Opus planner, who then criticized each other's plan, answered over three rounds and
signed one plan, and then a second round for the block of 10, the sidewalk of two tiles and the vehicle in the middle of its sidewalk after the player's decision of 2026-12-15 (inbox #2369 in spotted-lark). The signed plan is `docs/todo/2026-12-14-sandy-penguin/plan.md`; this folder is the evidence behind it:
the two first plans, the critiques, the draft, the discussion, the signed copy, the second round's text and answer, and the probes
whose numbers the plans quote. The record of what was decided is under `docs/decisions/` (`tools/decisions.sh sandy-penguin`).

**What it proves, and its limits.** Every figure is from a headless probe run on a scratch copy of main outside the
repository, from a walked day of the real game there (`probes-joint/j4_walked_days.sh`), from a rough render, or is worked
out from constants named beside it. Every Godot probe ran on main's streets of six tiles, since main has no street of
seven. The noise figures are arithmetic on the cost table over a standing disc, not a walked pass. The two rendered
pictures are boxes with real depth that show sizes, not how the city will look. Section 9 of the plan lists what nobody
measured. The probes did not change the repository.

**Where.** The second round's probes (`probes-amendment/`) ran on a copy of main at
`7276d34413941174b06606f8b79b2071211c1552`, and it reads main again at `24f2663177b3d55eb3b001a1f188c66ca6921b46` for the picture of
four blocks; main's commits since the plan was first read (`3b96351b81c236fab0c2d450ecb2764477aaff13`) that the round names
are those two. Every Godot run of it is on streets of six tiles too. `docs/COSTS.md` at the first of them is the table the
noise probe reads and is not copied (the folder's README says how to get it). The first probes of both planners ran on main at `94d9ef2d7968e6c1e66153aba1c58fa17831f52f`, the Fable side's
later ones (`p10` among them) at `0f0df04a2c0e52c1d0a7e67d9df9521551b782e5`, and the last three arithmetic probes read
`docs/COSTS.md` of main at `3b96351b81c236fab0c2d450ecb2764477aaff13`, the commit the plan was read against.
Each probe folder's `README.md`, where it has one, and the header of each script say what it ran on and
how; `probes-opus/` has no `README.md`, and section 10 of `plan-opus.md` and the last section of
`critique-of-fable-by-opus.md` list its probes. The scripts depend on the code of those revisions and are not expected to
run on a later main. The `.out.txt`, `.out.md`, `.out.json` and `.raw.txt` files are what each printed, kept whole.

## The files

| File | What it is |
|---|---|
| `design-fable.md` | The Fable planner's first plan. `joint-plan.md` holds where the two differ. |
| `plan-opus.md` | The Opus planner's first plan, made apart from the first. `joint-plan.md` holds where they differ. |
| `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md` | Each planner's critique of the other's plan. |
| `plan-draft.md` | The joint plan as the Fable side drafted it from the two critiques. The discussion files call it `joint-plan.md`. |
| `discussion/r2-opus.md` | The Opus side's answer to the draft: five objections with replacement text, five corrections. |
| `discussion/r3-fable.md` | The Fable side's answer: all ten adopted, one part held (the order of the steps after the streets change). |
| `discussion/r4-opus.md` | The Opus side's last word: signed, the held part conceded, small corrections named one by one. |
| `joint-plan.md` | The plan as both sides signed it, "Still disagreed" empty. The discussion files call it `plan.md`. The queue's copy, `docs/todo/2026-12-14-sandy-penguin/plan.md`, differs from it in the second round's text worked in, in its paths, which point here, in two phrases the queue's checks refuse, in saying that the golden-pelican plan's text is corrected, and in the corrections the review of its filing asked for, which the record lists. |
| `probes-fable/` | The Fable side's probes `p1` to `p10`: today's sizes, cities at blocks of 8, 10, 12 and 16, the generator's suites at 12, a rough corner from the kit (`p4`), people at three doors (`p8`), a tower's picture on a roof (`p9`). |
| `probes-opus/` | The Opus side's probes: today's city in metres, the calm rates, city walks at blocks of 8, 12 and 16, people's heights over the ground, the atlas's pages, the city at a least depth of three rows. |
| `probes-joint/` | The draft's probes `j1` to `j4`: the factors, 40 cities at 12 tiles with the rule that every lot holds a floor and a roof (`j2_rows_rule.patch`), the suites on that tree, the walked days. |
| `amendment.md` | The second round's text as both planners signed it: the block of 10, the sidewalk of two tiles, the vehicle in the middle of its sidewalk, the shorter water tower, the rule for the lower sidewalk measured to the thumbs, the start values of section 4 worked out again, and the round's account of what the Opus side asked for. The queue's `plan.md` has it worked in. |
| `answer-opus.md` | The Opus side's answer to the Fable side's draft of it: the three texts it would not sign without, and the smaller ones. |
| `probes-amendment/` | The second round's probes `t0` to `t7` with two READMEs (`README.md` the Fable side's, `README-opus.md` the Opus side's): a city at a block of 10 over 40 seeds, courts of three shapes, the generator's suites, the arithmetic for the start values, every footprint in the middle of a sidewalk, the lower sidewalk against the thumbs. `docs/COSTS.md` at its commit is left out. |
| `probes-opus-r2/`, `probes-fable-r3/`, `probes-opus-r4/` | The arithmetic on the cost table made for each round's answer: how far noise carries, the lines the bar's fall is held against, running against walking, the warnings a louder field owes. |

**In the two first plans and the critiques**, `plan.md` alone is the golden-pelican plan
(`docs/todo/2026-12-14-golden-pelican/plan.md`) and `round2/` is this folder.

**Left out.** The planners' task text and the builder's brief for the first picture, which name folders of the machine they
were written on. Every file was searched before it was committed, and no path of that machine, user name or session
identifier is in it.

**Footprint.** 110 files.
