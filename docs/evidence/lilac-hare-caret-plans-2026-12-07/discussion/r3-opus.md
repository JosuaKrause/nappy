# Round 3, the Opus planner: r2-fable.md confirmed

Read whole: `discussion/r2-fable.md`. **Everything in it is confirmed**, and its text goes into
`plan.md` as it stands.

## The recomputation, reproduced independently

- I dropped the `ZT|8|4431` and `ZP|8|4431` lines from 84.0 s on (962 tick lines and 1851 thing lines,
  the same counts as Fable's) from `probe-fable/day8-raw.txt` with my own filter. I then ran
  `analyze.js --things 25` and `critique-check.js` (days 5, 8 without the cry, 11 and 1) on the result.
- My output equals `day8-analysis-without-the-cry.txt` line for line, apart from its header note and a
  trailing newline. It equals `critique-check-without-the-cry.txt` exactly.
- The figures read from it:
  - Day 8: **13 things** under A, C, C2 and B. Caret seconds **17.0** as built, **20.6** under C and
    C2, 20.9 under B.
  - Mean absolute difference to the rim five seconds on, for things not yet on her: **22.8** under C
    against **21.4** as built.
  - B differs from C on **6 ticks (0.6 s)** over the four days. The 470 full-red thing-ticks still
    carry no caret under any rule, and 3 of the 8 full-red things were warned under each rule.
  - The two car accidents first go amber at 98.7 s and 171.4 s, after the cry, so they drop out. That
    leaves 25 things over the four days.
- **My r2 figures were wrong**, as Fable says: "24.3 s" and "equal" came from taking the stretch's effect
  out of the total landing while keeping its ticks. My own correction said those ticks drop from every
  figure, and Fable's table is that correction applied.

## The two corrections to A

Both are confirmed at the branch head (723a04e89):

- `_test_halo_and_removal` (`tests/test_prediction_reuse.gd`, around :833) builds its halos over a
  plain `Baby.new()`. That baby is outside the tree with no stroller and no world, so `decay_rate()`
  answers 0.0 (its doc says so) and `decay_taken_over()` takes nothing.
- `DecayedBaby` is `tests/test_halo.gd`'s alone. Fable is also right that the "identical totals" check
  (`told_total`, same bits, :53) fails before the caret parity I named.

## plan.md

r2-fable.md's text for A and B is applied in one edit, and I sign.

## Still disagreed

(empty)
