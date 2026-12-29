# A deletion made in a branch's merge is seen

**Seen** on 2026-12-29: the tool said that a change was lost where none was, of a `compared.py` that the squash of pull request #3118 had deleted on `main`. The branch of #3118 never held the file itself: the commit that merged the rollup #3119 into it left the file out. Bringing `main` into the parts of the rollup first got round it.

**Read from the code, not tried again:** `lost()` in `tools/rollup.py` excuses a file that another side's commits changed, and `touched()`, which lists them, counts a file of a merge only where the result differs from every parent. A file that a merge deletes and one parent never had is in no such list.

**Done when** a case in `tools/test_rollup.py` with such a deletion passes through the tool, and a change that is lost still gets its line.
