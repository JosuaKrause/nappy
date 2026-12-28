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
   for why. The December figures were checked against the signed plan for a part of their points and
   keep the reading from the answers for the rest.
5. **A rule or a plan taken whole** is noted apart and is in none of the sums.
6. **A build fault:** something in a signed plan that turns out wrong, missing or unworkable when its
   pull request is reviewed or it is built, graded A, B or C as a point is weighed, with whether a
   critique had raised it and from whose part it came. The count is a lower bound.
7. **Checked or argued:** the point's own item in the critique cites a run, a probe or an output
   (ran), a file, a line or a read (cites), or neither (argued).

**What the pairings are compared by is the build faults for each debate**, in all and of weight A,
since nearly everything a critique raises gets into the plan, so the shares of what got in mostly say
how many points each side raised.

A side's model is its exact version, read from its transcript and never typed, and two versions never
stand in one line.

## What is kept, and where

- **The list of points**, `points.tsv`, one tab-separated row a point under the header `debate`,
  `date`, `raised_by`, `model` (the exact id), `point`, `fate` (as item 3 names it, or `base or whole
  rule`), `weight`, `note` and `checked` (as item 7). It is copied with the debate's working.
- **The table in the plan's record**, under "What each planner conceded and held": a row for each
  planner and its exact version with the points raised, in, in part, held against and unclear, those
  of weight A raised and in, the rounds, and which of the two drafted the joint plan. No token figure
  goes into the repository.
- **The counter**, outside the repository: `tools/agent-stats.py debate`, one line a side with its
  rounds, its tokens and whether it drafted (`--help` has the flags).
- **When the plan is built:** the list of its build faults, `build-faults.tsv`, under the header
  `debate`, `fault`, `grade`, `stage`, `found_by`, `raised_by_a_critique`, `faulty_part_from` and
  `source`, copied with the working; their numbers as a line of the counter (`--faults`,
  `--a-faults`), and the record's table completed with them.
- **A figure given to the player** is written down in the same turn, in the record it belongs to or
  a new one, with how it was made.
