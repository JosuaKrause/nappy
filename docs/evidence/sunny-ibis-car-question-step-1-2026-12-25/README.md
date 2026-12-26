# What she means to a car's way, each number worked out once: what it saves and that nobody moved (2026-12-25)

**Why it is here:** the record `2026-12-25-sunny-ibis-amber-hare` rests on these figures.

**The claim.** `Crowd._tell_the_cars_of_her()` takes 0.88 ms a tick where it took 1.32, on a desktop's page with the 34 cars in
(`turns.txt`), and every answer, strike, place and speed that was compared is the same (`same.txt`). A junction full of cars that turn,
the one place where the new objects could cost, is cheaper too (`tick-cost.txt`).

**Its limits.** Nothing was measured on a phone. The two walks are of day 1, and on them no car that turns is asked and no light is near;
the table and the junction have those. The pass's own timer is the figure to read: the whole crowd's tick is 0.34 ms less in the mean,
and from 0.68 less to 0.16 more by run, since two equal halves of a run differ by up to 0.36 there. The turn that asks the question
as it was hands its answer over in an object of today's kind, some 2 us a car, which makes the saving look that much larger. Other
work ran on the machine; its load is in the file.

**Which commits.** Before: main at `a89b2f8049f0aa587641a124f22f8b4f9702d414`. After: `5c701dc624844a9c76163e3fff653422492b7b31` (`refs/pull/PRNUMBER/head`).

## How to run it again

The page, in turns of 24 ticks inside one run, with the harness of `docs/evidence/sunny-ibis-phone-time-2026-12-25/probe/` and its two
`way-*.json` made by `docs/evidence/sunny-ibis-plans-2026-12-25/probes-opus/ways.py`; the page's engine files are those named there:

```sh
python3 patch.py <checkout of the commit after> --bare
python3 question_turns.py <the same checkout> a89b2f8049f0aa587641a124f22f8b4f9702d414
godot --headless --path <checkout> --export-pack Web <site>/index.pck
node run.mjs --browser <chrome> --site <site> --dpr 1 --nodraw --out out/a1.json --query '?way=a&builds=2' \
  --plan 'until:[pt] done;wait:500'
python3 turns.py out/*.json
```

`question_turns.py` puts the question as the first commit has it beside the one there is, under names of its own, and lets the two take
turns behind one timer. The probes of `same.txt` are named there with their settings; each ran on a checkout of either commit with
`tools/test.sh probes/<probe>`, and `lag_steps.gd` as its header says.
