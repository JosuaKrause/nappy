# Act on the report: remove, merge and rewrite, in pull requests split by area

**Asked** (inbox #2103 in curly-dolphin): tests that can be removed without losing coverage, and tests that only restate code or settings, are dealt with and not only found. **Waits on** `run-the-audit.md` of this entry, and on the player only for a removal the report marks as judgement rather than evidence.

Each pull request takes one area of the report (the suites of one module family), each removal, merge or rewrite with its evidence, and goes through the review every pull request does. A removal carries what the skill says one needs before it is made. A test removed because it only restated a setting, or because another suite holds the behavior, leaves the checks that matter in place and the suite still passes; a member only the removed test read is dealt with as **writing-tests** says (`tools/check_test_only_members.py`). The pull request's record says what was removed and the evidence, which is where a later session finds that an approach was tried.

The entry's later items are filed fresh from the report when it exists: how many pull requests and which areas are known only then.
