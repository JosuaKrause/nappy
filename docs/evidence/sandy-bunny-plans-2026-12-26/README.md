# The plans for the move to Rust, and how they came to one

The working behind `docs/todo/2026-12-25-sandy-bunny/plan.md`, the plan the entry sandy-bunny (the whole game moves to Rust) is
built from, and behind the record sandy-bunny. Two planners wrote a plan each without seeing the other's, criticized each
other's, answered in two rounds and signed one; a reader of neither side read the draft before the player did.

Everything was counted in the game at commit d408e086c7f88f551bd371ac1310d6eec22d54ea of `main`, on 2026-12-26 (UTC), and the
times were taken on a PC with 24 threads while other work held it, so they are upper bounds.

| File | What it is |
|---|---|
| `joint-plan.md` | the plan as both signed it, but for what is left out below. The entry's `plan.md` is this one with the player's answers in it |
| `plan-fable.md`, `plan-opus.md` | the two plans. The texts call the first `design.md` |
| `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md` | what each found wrong in the other's |
| `discussion/r1-fable.md`, `r1-opus.md` | round 1: each answers the critique of its own plan and proposes the joint one |
| `discussion/r2-opus.md` | round 2: what had to change before the second signature |
| `review-by-a-fresh-reader.md` | the review of the draft by a reader of neither side |
| `contracts-by-part.md` | for each of the 41 parts, the contracts it is handed and the classes of other parts it still names |
| `the-trial-on-the-phone.json` | the player's own four runs of the trial's page on their phone, 2026-12-26 (UTC), Rust and TypeScript: each step's times and the start, taken from the file the page saved, without what it says of the phone |
| `design-probes/` | the first planner's scripts with their outputs |
| `opus-probes/` | the second planner's, `cut.py` among them: which script goes into which part |

**To run them again**, take the commit above (`git worktree add <folder> d408e086c7f88f551bd371ac1310d6eec22d54ea`) and stand in its root:

- `python3 <here>/opus-probes/cut.py` prints the parts and what each takes from which (`cut.out`); with `-v` every name
  (`cut-v.out.gz`). `graph.py`, `engine.py`, `tests.py` and `cross.py` beside it run the same way.
- `python3 <here>/design-probes/count_src.py .` first and `count_layers.py .` after it: they write `graph.json` and
  `layers.json` beside themselves, which `parts.py`, `ring_cut.py` and `count_tests.py .` read. The two files are not kept here.
- `python3 <here>/design-probes/contracts_by_part.py <here>/opus-probes .` prints `contracts-by-part.md`.

Run again from this copy on that commit, `cut.py`, `count_src.py`, `count_layers.py`, `count_tests.py`, `tests.py` and
`contracts_by_part.py` gave the same figures; two lists print entries of equal rank in another order from one run to the next.

**What is left out:** compiled files and caches, and what is about the account the helpers work under: one note of round 2 on the
length of time (`discussion/r2-time-opus.md`) with its scripts, and some figures and sentences of the other texts, the signed plan
among them, which are shortened or put in general words there. A longer copy is kept outside the repository. Paths of the machine are replaced
by neutral words, and `graph.py` and `builders_at_once.sh` are told their folders in place of naming them.
