# Playtest curly-dolphin — A test audit: churning tests, removable overlapping tests, tests that only restate code or settings, and the audit as a skill

2026-12-10.

Two notes from the orchestrating session, copied from the inbox as they stood when filed. The second was said right after the first, and the third a little later, about how churn is measured.

## #2103

1. **The note.**

   > let's schedule a test audit. it should look at tests that change frequently which can be a smell that they're not well formulated. also look for tests that can be removed without losing coverage. are those necessary? are they testing something unique or are they overlapping? lastly, check for tests that only restate code or settings

2. **Context** (the assistant's):

   Said in the orchestrating session, unprompted, as a new task for the queue. The repository's tests live under tests/ (GDScript suites run by the project's runner, plus tools/ tests); the writing-tests skill already says what a test holds and what holds nothing.

## #2104

1. **The note.**

   > let's also make this a test audit skill

2. **Context** (the assistant's):

   Said in the orchestrating session right after inbox #2103 (a test audit: tests that change frequently, tests removable without losing coverage, tests that only restate code or settings), while that note was being filed into the queue.

## #2107

1. **The note.**

   > how often a test changes, compared with how often the code it tests changes. -- if both change frequently that's a smell, too

2. **Context** (the assistant's):

   Said in the orchestrating session about the test audit filed as downy-plover (PR 2105, from inbox #2103 and #2104). The first part, before the dash, quotes the orchestrator's summary of how churn is measured: how often a test changes, compared with how often the code it tests changes, where a test that changes while its module does not is the smell. The player's addition is after the dash: a test and its code both changing frequently is a smell too.
