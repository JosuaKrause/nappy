# Counting a debate

How the points of a design debate are counted and where the figures are kept. **orchestrating** says
when (step 5 of "The debate"); read this before counting one. The record rosy-otter
(`tools/decisions.sh rosy-otter`) holds the figures of the debates of December, counted this way, to
compare with.

## The way of counting

1. **A debate:** two planners each planned apart, and at least one critique or first-round answer of
   each about the other's plan exists. One debate kept in two folders counts once.
2. **A point:** each numbered item or numbered heading in the critique that faults the other plan or
   asks something of it; in a list of smaller or missing things, one per bullet. Sections saying
   where the other is right, what the critic changes in its own plan, or what neither plan answers
   are not counted; a "still disagreed" item counts only if it says something not counted above.
   Where there is no critique, the same from the first-round answer.
3. **Fate:** in, in part, held against, both had it, or cannot be told. **Weight:** A, built wrong or
   unbuildable without it; B, plays, costs or reads better; C, wording, figure, reference. The
   weights are one reader's judgment.
4. **How the fate is read:** by the signed plan, with the other side's answer and the later rounds
   for why. The December figures searched the signed plan only for points that were held, partly
   conceded, unanswered or unclear, so their "in" is an upper figure.
5. **A rule or a plan taken whole** is noted apart and is in none of the sums.

A side's model is its exact version, read from its transcript and never typed, and two versions never
stand in one line.

## What is kept, and where

- **The list of points**, `points.tsv`, one tab-separated row a point under the header `debate`,
  `date`, `raised_by`, `model` (the exact id), `point`, `fate` (as item 3 names it, or `base or whole
  rule`), `weight` and `note`. It is copied with the debate's working.
- **The table in the plan's record**, under "What each planner conceded and held": a row for each
  planner and its exact version with the points raised, in, in part, held against and unclear, those
  of weight A raised and in, the rounds, and which of the two drafted the joint plan. No token figure
  goes into the repository.
- **The counter**, outside the repository: `tools/agent-stats.py debate`, one line a side with its
  rounds, its tokens and whether it drafted (`--help` has the flags).
- **When the plan is built:** the faults of the plan that only the build found, its review included,
  as a line of the counter (`--faults`) and a sentence under the record's table.
- **A figure given to the player** is written down in the same turn, in the record it belongs to or
  a new one, with how it was made.
