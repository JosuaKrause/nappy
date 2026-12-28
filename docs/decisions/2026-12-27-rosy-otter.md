# rosy-otter — A structural design is made by one Opus and one Sonnet, and its figures are counted · 2026-12-27 · not from an entry


A structural design is made by two planners, one Opus and one Sonnet, each a fresh agent, who plan
apart and criticize each other's plan. Fable is used for nothing. The lighter path for wording, feel
and cues has an Opus designer and a fresh Opus critic. The rules are in **orchestrating**.

## What was asked

The player asked how much the Fable side's counter reviews help, what the ratio is of Opus's
suggestions to Fable's in the final plans, and whether Fable can be removed, replaced or the double
review skipped (inbox #3021 in azure-hedgehog, statement 1).

## What was proposed

The session counted the ten debates of December below and answered that nearly every point raised
was right, so a critique stays, and that nothing shows it has to come from Fable. It proposed one
Opus plan, one critique by a fresh Opus and one revision (inbox #3021 in azure-hedgehog,
statement 2). The player did not want only one, and named two Opus planners who plan apart and
criticize each other (statement 3), then one Opus and one Sonnet as the other way (statement 5),
because the two have different biases (statement 7). The pairing is the player's choice and that is
its reason. They also asked for the statistics to go on being kept, so that the effect of the change
can be judged (statement 9).

## What was decided

- The two planners of a structural design are one Opus and one Sonnet. The Opus planner drafts the
  joint plan. The plans are `plan-opus.md` and `plan-sonnet.md`, the critiques
  `critique-of-sonnet-by-opus.md` and `critique-of-opus-by-sonnet.md`.
- The rules the player set for whoever designs (design only, the lowest model builds, Opus reviews)
  hold for both planners, the lighter path's designer and its critic.
- The `fable-only` line of a queue entry and the label of that name have no use: CI's check
  (`tools/ci_fable_only.py`), the line in `tools/queue.sh`, the label a rollup carried and the
  rules about them are gone. The label at GitHub and the older records stay as they are. The one
  open entry with the line, gentle-finch, the caret and arrows as picture files, stays open without
  it: asked that it be Fable's to design, overturned by the player's taking Fable out, 2026-12-27.
- A debate's figures are counted as below. After five debates of Opus and Sonnet they are put to
  the player beside December's rough ones.

**The session's readings, open to the player's correction:** that the lighter path stays, with two
Opus agents; that Opus is now the model considered for another task that needs planning; how the
figures are counted; and that they are looked at after five debates.

## Rejected

- **One Opus plan with one critique for every design**: the player did not want only one.
- **Two Opus planners**: the player's first choice of the two, given up for two models with
  different biases.
- **No second review at all**: nearly every point raised in December was right.

## The figures before the change, counted roughly

Ten plans of December, each made by an Opus and a Fable planner. **How they are counted:** from each
record's paragraph on what each planner conceded and held, one for each point named there as
conceded or taken over, a point being one element of the sentence's list as it is punctuated. A
side's points in the plan are those the other side conceded or took from it. Points only answered
in the discussion are not in the count, nor is how much a point weighed. azure-elk is left out,
since its record gives no numbers.

| Plan | Opus's points in the plan | Fable's points in the plan |
|---|---|---|
| gentle-tapir | 4 | 4 |
| golden-pelican | 10 | 7 |
| amber-plover | 7 | 4 |
| curly-puffin | 5 | 6 |
| sunny-tapir-feathery-panda | 1 | 2 |
| curly-trout | 2 | 4 |
| sandy-bunny | 6 | 6 |
| sandy-penguin | 6 | 5 |
| spotted-moose | 7 | 7 |
| sandy-penguin-tawny-egret | 4 | 0 |
| **Sum** | **52** | **45** |

gentle-tapir, golden-pelican and amber-plover were counted a second time from their records and came
out the same.

## What is counted from now on

For each side of a debate: the exact version of its model, the points its critique raised, and of
them those taken, taken in part and held against; the rounds; the planner's tokens; and its points
in the joint plan, counted as above, so that the two pairings compare. Once the plan is built, the
faults of the plan that the build or its review found. The plan's record holds the table, and
`tools/agent-stats.py debate` the same figures outside the repository; `summary` prints them by
pairing of models. The table of December above is rough and is not entered there.

**Versions are kept apart** (inbox #3021 in azure-hedgehog, statement 11): Opus 5.5 and Opus 5.6
are two models in every count and comparison. A line holds the exact model id beside the family,
taken from the agent's run; `summary` splits by it and sums a family only on `--by-family`.
`tools/agent-stats.py versions` fills the id into older lines from the runs and the transcripts, and
what neither names stays unknown. The December table names families only, since it was counted from
the records' text, which names no version.
