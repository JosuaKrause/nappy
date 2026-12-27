# A test case for the guard's git settings

**What there is.** In `tools/rollup.py`, `lost()` asks `touched()` for the files the other sides changed, with the `env` under which git reads what landed squashed as merged. With `env` left out of that one call, `tools/test_rollup.py` passes. The code as it stands is right.

**Built when:** a case in `tools/test_rollup.py` fails without it: a branch on a landed part, `main` changes one of that part's files later, and the merge gives the part's old version back. The tool stops there, and the case holds that it does.
