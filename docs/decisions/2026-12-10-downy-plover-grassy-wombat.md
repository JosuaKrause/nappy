# downy-plover — test-churn.py counts around a programme and classifies each commit · 2026-12-13

The first audit run found a finished programme (one conversion of every suite, in commits too small for `--mass`) making up more than half of the window's test commits and counted around it by hand. `tools/test-churn.py` now does it, and prints what the judging step sorted commits into by hand. A tool change, no `src/` change. The flags are the filer's proposal, not the player's words (the item `test-churn-leaves-a-programme-out.md`); the player's words behind the churn measure are inbox #2107 in curly-dolphin.

**Built.**
- `--exclude-subject REGEX` leaves out the commits whose subject matches (`re.search`, so a programme's record name is enough). It is applied before `--mass`, and the number it left out is printed beside the mass count.
- `--since YYYY-MM-DD` starts the window on that day, the day included. With `--days` too the window starts at the later of the two; `--since` alone replaces the 90-day default. A bad date or a regular expression that does not compile is rejected before the history is read.
- After the table, one row for every counted commit that touched a flagged test: the subject, the lines changed in its test files, the test files it touched, the flagged tests among them, the functions added and removed (a changed `func`, `def`, shell `name() {` or `function name` line), and the seed or golden names edited in place (a name containing `seed` or `golden` that one file's diff both removes and adds an assignment to; a new constant and a signature's parameter line count nothing). `--no-commits` leaves it out. The line counts come from the one `git log --numstat` read that also gives the file sets; the patches of every commit come from one `git log -p -U0` pass over the test files (a default run takes about 15 s).
- The skill test-audit's churn section names the flags and says how the list is used (it sorts, the diff decides); the using-tools row for the tool says the same.

**Chosen where the item was silent** (open to overturn). A function's signature rewritten in place counts as one added and one removed, since the line is the unit; a seed edit is a changed assignment to a name containing the word, not a changed literal that happens to be a seed; the list is on by default, since the item says the tool prints it.

**Not done.** The `--pairs` flag the README proposes (saving hand pairings) is a separate proposal and is not built here.
