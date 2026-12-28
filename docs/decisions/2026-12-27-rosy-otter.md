# rosy-otter — A structural design is made by one Opus and one Sonnet, and its figures are counted · 2026-12-27 · not from an entry

A structural design is made by two planners, one Opus and one Sonnet, each a fresh agent, who plan
apart and criticize each other's plan. Fable is used for nothing. The lighter path for wording, feel
and cues has an Opus designer and a fresh Opus critic. The rules are in **orchestrating**.

## What was asked

The player asked how much the Fable side's counter reviews help, what the ratio is of Opus's
suggestions to Fable's in the final plans, and whether Fable can be removed, replaced or the double
review skipped (inbox #3021 in azure-hedgehog, statement 1).

## What was proposed, and what the choice rests on

The session counted ten debates of December roughly, from their records: 52 points of the Opus side
and 45 of the Fable side in the final plans. It answered that nearly every point raised was right,
so a critique stays, and that nothing shows it has to come from Fable, and it proposed one Opus
plan, one critique by a fresh Opus and one revision (inbox #3021 in azure-hedgehog, statement 2).
The player did not want only one, and named two Opus planners who plan apart and criticize each
other (statement 3), then one Opus and one Sonnet as the other way (statement 5), because the two
have different biases (statement 7). The pairing is the player's choice and that is its reason. They
also asked for the statistics to go on being kept, so that the effect of the change can be judged
(statement 9).

**The player decided on the rough count, and was told the real one afterwards.** The rough count was
wrong in its direction. All 22 debates were then counted point by point, and on that count the player
read Fable as well ahead of Opus 5.5 and about even with Opus 5.6, and confirmed that Sonnet takes
its place while more figures are gathered (statement 13). The decision stands on the real count. The
count was then checked against the signed plans and the builds, which leaves the shares where they
were; the figures below are the checked ones.

## What was decided

- The two planners of a structural design are one Opus and one Sonnet. The plans are
  `plan-opus.md` and `plan-sonnet.md`, the critiques `critique-of-sonnet-by-opus.md` and
  `critique-of-opus-by-sonnet.md`. Who drafts the joint plan is drawn by lot for each debate
  (statement 19) and is named with the figures, since one side drafted almost every plan of December
  and what that does cannot be told from them.
- When Opus or Sonnet cannot be used, it is drawn by lot between waiting, a day at most, and two
  planners of the one that can be used, whose debate is counted under its true pairing, never mixed
  into Opus against Sonnet (statement 19). Their drafter is drawn and their debate counted under a
  case name of its own, `<name>-two-of-<model>`, so that what was drawn for the plan's name stays on
  record. This takes the place of the older fallback, an Opus agent
  in Fable's place (inbox #1560 in grassy-bison, inbox #1571 in teal-quail).
- **Every such choice about how the work is done is drawn by lot** (statement 19): where the player
  has decided nothing and no way is known to be better, one way is drawn each time the case comes up
  and recorded, so that the ways can be compared. `tools/agent-stats.py draw` draws and records it
  and `draws` prints what was drawn. The session had set two such choices itself, the drafter
  alternating with the Sonnet first, and a wait of up to a day where nothing hangs on the plan or
  else two of the other model; the player's words replaced both with the lot.
- The rules the player set for whoever designs (design only, the lowest model builds, Opus reviews)
  hold for both planners, the lighter path's designer and its critic.
- The `fable-only` line of a queue entry and the label of that name have no use: CI's check of it,
  the line in `tools/queue.sh`, the label a rollup carried and the rules about them are gone. The
  label at GitHub and the older records stay as they are. The one open entry with the line,
  gentle-finch, the caret and arrows as picture files, stays open without it: asked that it be
  Fable's to design, overturned by the player's taking Fable out, 2026-12-27.
- Versions of a model are kept apart in every count and comparison (statement 11).
- A debate is counted the way December's were, when its plan is signed and again when it is built
  (statement 15). The pairings are compared by the faults of their plans that only the build found.
  After five debates of Opus and Sonnet the figures are put to the player beside December's.

**The session's readings, open to the player's correction:** that the lighter path stays, with two
Opus agents; that Opus is now the model considered for another task that needs planning; that the
pairings are compared by their build faults; that the figures are looked at after five debates; the
case name of its own for two planners of one model; and the lot's limits: only where no way is known
to be better, not how the game plays, not what the player has decided, not where one way is unsafe.

## Rejected

- **One Opus plan with one critique for every design**: the player did not want only one.
- **Two Opus planners**: the player's first choice of the two, given up for two models with
  different biases.
- **No second review at all**: nearly everything a critique raised got into its plan.

## The way of counting

1. **A debate:** a Fable planner and an Opus planner each planned apart, and at least one critique
   or first-round answer of each about the other's plan exists. One debate kept in two folders counts
   once. 22 debates, 393 points.
2. **A point:** each numbered item or numbered heading in the critique that faults the other plan or
   asks something of it; in a list of smaller or missing things, one per bullet. Where there is no
   critique, the same from the first-round answer.
3. **Fate:** in, in part, held against, both had it, or cannot be told. **Weight:** A, built wrong or
   unbuildable without it; B, plays, costs or reads better; C, wording, figure, reference. The
   weights are one reader's judgment.
4. **How the fate was read:** first from the other side's answer and the later rounds, then checked
   against the signed plan's text for 159 rows. Where the two differ the second stands. The other 234
   rows carry the first reading, not checked again.
5. **A rule or a plan taken whole** is noted apart and is in none of the sums.
6. **A build fault:** something in a signed plan that turned out wrong, missing or unworkable when its
   pull request was reviewed or it was built.
7. **Checked or argued:** the point's own item in the critique cites a run, a probe or an output, or
   a file, a line or a read (checked), or neither (argued).

## The figures, by debate

Fable is 5.2 in every one.

| Debate | Date | Opus | Answer rounds | Drafter | Fable: raised / in / in part / held / unclear | Opus: raised / in / in part / held / unclear | Fable weight A in | Opus weight A in | Build faults A/B/C |
|---|---|---|---|---|---|---|---|---|---|
| caret-from-calm-bar | 2026-12-07 | 5.5 | 3 | Fable | 7 / 7 / 0 / 0 / 0 | 5 / 4 / 0 / 1 / 0 | 2 | 1 | 0/0/0 |
| caret-geometry | 2026-12-07 | 5.5 | 1 | Fable | 6 / 6 / 0 / 0 / 0 | 4 / 4 / 0 / 0 / 0 | 1 | 1 | 0/0/1 |
| glow-line-amendment | 2026-12-07 | 5.5 | 2 | Fable | 7 / 6 / 1 / 0 / 0 | 4 / 4 / 0 / 0 / 0 | 2 | 1 | 0/0/1 |
| glow-line-cross-half | 2026-12-07 | 5.5 | 2 | Fable | 8 / 7 / 0 / 0 / 1 | 3 / 3 / 0 / 0 / 0 | 0 | 0 | 0/0/0 |
| glow-no-moment | 2026-12-07 | 5.5 | 1 | Fable | 5 / 4 / 0 / 1 / 0 | 5 / 5 / 0 / 0 / 0 | 2 | 0 | 0/0/1 |
| tutorial-thoughts | 2026-12-07 | 5.5 | 3 | Fable | 16 / 12 / 3 / 1 / 0 | 10 / 8 / 2 / 0 / 0 | 2 | 3 | 1/2/1 |
| dog-walker-send-in-view | 2026-12-08 | 5.5 | 1 | Fable | 7 / 6 / 0 / 1 / 0 | 5 / 3 / 1 / 1 / 0 | 0 | 0 | 1/2/0 |
| dog-walker-stall-rethink | 2026-12-08 | 5.5 | 2 | Fable | 6 / 6 / 0 / 0 / 0 | 4 / 4 / 0 / 0 / 0 | 1 | 1 | 0/1/0 |
| glow-line-pause | 2026-12-08 | 5.5 | 2 | Opus | 8 / 8 / 0 / 0 / 0 | 3 / 3 / 0 / 0 / 0 | 1 | 1 | 0/0/0 |
| policeman-warning | 2026-12-08 | 5.5 | 3 | Fable | 5 / 5 / 0 / 0 / 0 | 4 / 4 / 0 / 0 / 0 | 3 | 0 | 0/0/0 |
| thought-bubble-audit | 2026-12-08 | 5.5 | 2 | Fable | 6 / 6 / 0 / 0 / 0 | 6 / 5 / 0 / 0 / 1 | 2 | 0 | 1/0/0 |
| not-that-way-forks | 2026-12-09 | 5.5 | 1 | Fable | 6 / 6 / 0 / 0 / 0 | 6 / 6 / 0 / 0 / 0 | 1 | 3 | 0/0/0 |
| amber-plover-graffiti | 2026-12-14 | 5.5 | 2 | Fable | 11 / 8 / 3 / 0 / 0 | 11 / 9 / 2 / 0 / 0 | 1 | 2 | 0/1/1 |
| golden-pelican-vehicles | 2026-12-14 | 5.5 | 2 | Fable | 17 / 16 / 0 / 0 / 1 | 18 / 17 / 0 / 1 / 0 | 5 | 3 | 1/4/3 |
| sandy-penguin-city-scale | 2026-12-15 | 5.5 | 4 | Fable | 18 / 16 / 0 / 0 / 2 | 19 / 14 / 0 / 0 / 5 | 5 | 2 | 0/1/1 |
| azure-elk-noise | 2026-12-19 | 5.5 | 4 | Fable | 12 / 9 / 1 / 2 / 0 | 17 / 15 / 1 / 1 / 0 | 3 | 7 | 0/0/1 |
| feathery-hawk-hedged-parks | 2026-12-19 | 5.5 | 0 | a third Fable agent | 8 / 6 / 1 / 0 / 1 | 4 / 4 / 0 / 0 / 0 | 1 | 0 | 0/0/1 |
| spotted-moose-placement | 2026-12-20 | 5.5 | 3 | Fable | 15 / 12 / 1 / 1 / 1 | 12 / 9 / 3 / 0 / 0 | 3 | 4 | 1/2/2 |
| snowy-ferret-speeds | 2026-12-21 | 5.6 | 2 | Fable | 10 / 10 / 0 / 0 / 0 | 8 / 6 / 1 / 0 / 1 | 2 | 3 | 0/2/1 |
| sunny-ibis-car | 2026-12-25 | 5.6 | 2 | Opus | 10 / 10 / 0 / 0 / 0 | 12 / 12 / 0 / 0 / 0 | 3 | 6 | 0/0/1 |
| sunny-ibis-crowd-plan | 2026-12-25 | 5.6 | 2 | Fable | 12 / 12 / 0 / 0 / 0 | 9 / 9 / 0 / 0 / 0 | 7 | 5 | 1/1/3 |
| the-move-to-rust | 2026-12-26 | 5.6 | 2 | Fable | 12 / 10 / 2 / 0 / 0 | 12 / 12 / 0 / 0 / 0 | 4 | 4 | 1/0/1 |

## The sums, with Opus 5.5 (18 debates)

| side | weight | raised | in | in part | held | unclear | in, of its raised | share of all raised | share of all that got in |
|---|---|---|---|---|---|---|---|---|---|
| Fable 5.2 | A | 37 | 35 | 2 | 0 | 0 | 95% | 55% | 55% |
| Fable 5.2 | B | 83 | 70 | 6 | 5 | 2 | 84% | 55% | 53% |
| Fable 5.2 | C | 48 | 41 | 2 | 1 | 4 | 85% | 54% | 58% |
| Fable 5.2 | all | 168 | 146 | 10 | 6 | 6 | 87% | 55% | 55% |
| Opus 5.5 | A | 30 | 29 | 1 | 0 | 0 | 97% | 45% | 45% |
| Opus 5.5 | B | 69 | 62 | 6 | 0 | 1 | 90% | 45% | 47% |
| Opus 5.5 | C | 41 | 30 | 2 | 4 | 5 | 73% | 46% | 42% |
| Opus 5.5 | all | 140 | 121 | 9 | 4 | 6 | 86% | 45% | 45% |

| side | minutes | points checked (ran or cited) / all found | of weight A | build faults in these debates A/B/C | of them from this side's part A/B/C |
|---|---|---|---|---|---|
| Fable 5.2 | 1503 | 70 / 162 (43%) | 19 / 36 (53%) | 5/13/13 | 1/2/2 |
| Opus 5.5 | 1083 | 83 / 134 (62%) | 16 / 27 (59%) | 5/13/13 | 1/2/1 |

Faults per debate: 1.7 of all, 0.3 of weight A.

## The sums, with Opus 5.6 (4 debates)

| side | weight | raised | in | in part | held | unclear | in, of its raised | share of all raised | share of all that got in |
|---|---|---|---|---|---|---|---|---|---|
| Fable 5.2 | A | 16 | 16 | 0 | 0 | 0 | 100% | 47% | 47% |
| Fable 5.2 | B | 20 | 18 | 2 | 0 | 0 | 90% | 53% | 50% |
| Fable 5.2 | C | 8 | 8 | 0 | 0 | 0 | 100% | 62% | 73% |
| Fable 5.2 | all | 44 | 42 | 2 | 0 | 0 | 95% | 52% | 52% |
| Opus 5.6 | A | 18 | 18 | 0 | 0 | 0 | 100% | 53% | 53% |
| Opus 5.6 | B | 18 | 18 | 0 | 0 | 0 | 100% | 47% | 50% |
| Opus 5.6 | C | 5 | 3 | 1 | 0 | 1 | 60% | 38% | 27% |
| Opus 5.6 | all | 41 | 39 | 1 | 0 | 1 | 95% | 48% | 48% |

| side | minutes | points checked (ran or cited) / all found | of weight A | build faults in these debates A/B/C | of them from this side's part A/B/C |
|---|---|---|---|---|---|
| Fable 5.2 | 259 | 31 / 44 (70%) | 12 / 16 (75%) | 2/3/6 | 0/2/0 |
| Opus 5.6 | 153 | 29 / 41 (71%) | 15 / 18 (83%) | 2/3/6 | 0/0/0 |

Faults per debate: 2.8 of all, 0.5 of weight A.

## What the check added

**The answers hold.** 159 rows were checked against the signed plans: all 101 of weight A and a fifth
of B and of C. Of the 147 that had been called in, the plan does 143, two in part and two could not be
found. All five sampled rows held against are confirmed. The shares of what got in barely move.

**The builds found 42 faults in the signed plans, seven of them grave**, about 1.7 a debate with Opus
5.5 and 2.8 with Opus 5.6, a lower bound. A critique had raised only six of them, each taken by half.
31 of the 42 lie in parts both planners or the joint plan own, so whose points got in says little
about which plans were right. 35 showed in the build or its reviews and seven in the review of the
pull request that filed the plan; the faulty part was from Fable's plan in seven, from Opus's in four,
and joint, both or not told in 31. The grave ones are a later send that failed its gate (Opus), a
send the real view refused (Fable) and five in joint parts. No build fault was found in
caret-from-calm-bar, glow-line-cross-half, glow-line-pause, policeman-warning and not-that-way-forks.
Some plans are built only in part, so more may show. **This is the figure the new pairing is compared
by.**

**Beside the sums.** Of the 22 rules and plans taken whole, Fable's was taken in seven, Opus's in
five, one of each in two and neither in eight. The joint plan was drafted by Fable in 19 debates, by
Opus in two and by a third Fable agent in one.

## How sure

- The points of two debates were counted twice by script: the same rule gave the same rows, and
  counting each list of smaller things as one point gives 3 and 10 fewer.
- The fates were checked by the passage of the signed plan a script found, with a search where it did
  not settle it, not the whole plan read, and the checker saw the first fate.
- **Weight is soft:** a blind second weighting of 60 rows agrees on 37, 59 within one step, with no
  lean to a side. Small differences in the counts of weight A mean nothing.
- Build faults are a lower bound, read from the decision records, the pull requests (searched for
  sentences about the plan) and the final reports of the builders, not their whole working. Grades and
  whether a fault was raised before are one reader's judgment.

**Against the rough count**, which had Opus ahead: which ten debates it took and by what unit was not
traced.

## What the figures cannot say

- Nearly everything raised got in, mostly by the other side's word, so the shares measure how many
  points each side raised, not whose were right.
- Fable drafted almost every joint plan, and the effect of that cannot be separated.
- Opus 5.5 and Opus 5.6 faced different tasks, and four debates are too few to call a change. The same
  holds for faults per debate: later plans are larger and unevenly built.
- How often a side was wrong in its own plan and said so unasked is not counted.

## What is counted from now on

The same way, which stands in `references/counting-a-debate.md` of the **orchestrating** skill, with
the fate read by the signed plan for every point. A debate is counted when its plan is signed and
again when it is built. For each side: the exact version of its model, the points raised, in, in part,
held against and unclear, those of weight A, the rounds and which of the two drafted the joint plan;
and once the plan is built, its build faults. The plan's record holds the table.
`tools/agent-stats.py debate` holds the same figures outside the repository, with `--rows` and
`--fault-rows` making December's lines from the lists of its points and faults, and `summary` prints
them by pairing of models. A figure given to the player is written down in the same turn, with how it
was made.

A line of the counter holds the exact model id beside the family, taken from the agent's run;
`summary` splits by it and sums a family only on `--by-family`. `tools/agent-stats.py versions` fills
the id into older lines from the runs and the transcripts, and what neither names stays unknown.
