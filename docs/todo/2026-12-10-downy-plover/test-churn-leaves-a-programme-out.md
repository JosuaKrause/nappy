# test-churn.py leaves out a programme and classifies each commit

**Proposed, not asked for** (the filer's, open to the player's overturn): the first audit run found a finished programme (one conversion of every suite, in commits too small for `--mass`) making up more than half of the window's test commits, and counted around it by hand.

`tools/test-churn.py` takes `--exclude-subject <regex>`, which leaves out the commits whose subject matches (a programme's record name), and `--since <date>`, which starts the window after a programme closes. It also prints the per-commit classification the judging step made by script: lines changed, test files touched, functions added or removed, and seed or golden constants edited, so the judge reads every classified commit rather than a sample. The tool's `--help`, its unit test and the skill's churn section (`.claude/skills/test-audit/SKILL.md`) say so.
