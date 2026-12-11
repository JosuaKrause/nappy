# golden-owl — One mechanism per pull request, one fresh builder per pull request · 2026-12-10

Built from inbox #2106 in azure-stork, "do all four", the first of its four suggestions: one mechanism per pull request, one fresh builder per pull request, and a plan's steps split into separate briefs before anyone is spawned. The figures that prompted it (median game diff 343 lines in Nov 18-26 against 1,217 in Dec 4-10, Opus builds peaking at a median 365k context, the eight pull requests built from a signed plan at a median 4,769 lines) are in the playtest.

## What was built

- **A rule in two files.** `.claude/skills/orchestrating/SKILL.md` carries it as a line in the opening list, a paragraph in "The task description is the contract" (a brief is one pull request with one fresh builder, a plan is cut into its steps and one brief each before any builder is spawned), a bullet in "Running agents in parallel" (a plan's steps are never parallel agents on one pull request), and in "A warm agent is reused" the sentence that a builder never takes the next step of a change, whatever its size; "and the next step of the change is new work for a fresh agent", which made the next step depend on the resume size, became "new work is a fresh agent's". `references/writing-a-brief.md`, "Sizing the task", replaces "One mechanism per build ... split into pull requests, or into agents on one pull request" with the rule, the one definition of a mechanism and the split into pull requests, never into builders that each take a part of one pull request (a fresh agent replacing a cold or dead builder is not a second builder), and merges "A plan split across several pull requests is built by a fresh agent per pull request" into the plan-splitting bullet.
- **What a mechanism is**, defined once, in "Sizing the task": one thing a change does that works on its own (the steps after it are not needed for it to work, and it can be reverted without breaking what came before it), whose pull request carries its tests, docs, any hook row it needs, its record and its queue move, so a rule and its hook row are one mechanism; a refactor that has to move several files at once is one mechanism when it is one move.
- **The 300k sentence** (`.claude/hooks/resume-guard.py` reads the number from it) is untouched, so `tools/test_resume_guard.py` passes unchanged.

## Picks left open to overturn

- The definition of a mechanism, the line in the opening list, that a brief's text is written from `origin/main` when its step starts (the player's words are that the steps are split into briefs before anyone is spawned), that steps which neither share a file nor build on another step's change start together, and that a builder's review fixes and merges of `main` stay with it while warm are the filer's and are listed under "Proposed, not asked for" in both files.

## Rejected

A check or a hook (the rule is about what the orchestrator writes in a brief, which nothing can hook), a change to the model table, and any size policing (inbox #874 in minty-dolphin; inbox #896 in plaid-raven).
