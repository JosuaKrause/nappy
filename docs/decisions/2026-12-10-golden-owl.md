# golden-owl — One mechanism per pull request, one fresh builder per pull request · 2026-12-10

Built from inbox #2106 in azure-stork, "do all four", the first of its four suggestions: one mechanism per pull request, one fresh builder per pull request, and a plan's steps split into separate briefs before anyone is spawned. The figures that prompted it (median game diff 343 lines in Nov 18-26 against 1,217 in Dec 4-10, Opus builds peaking at a median 365k context, the eight pull requests built from a signed plan at a median 4,769 lines) are in the playtest.

## What was built

- **A rule in two files.** `.claude/skills/orchestrating/SKILL.md` carries it as a line in the opening list, a paragraph in "The task description is the contract" (a brief is one pull request, a pull request is one mechanism, a plan's steps are split into one brief each before any builder is spawned), a bullet in "Running agents in parallel" (a plan's steps are never parallel agents on one pull request), and a clause in "A warm agent is reused" (the next pull request of a plan is new work for a fresh builder, so "the next step of the same change" left that bullet). `references/writing-a-brief.md`, "Sizing the task", replaces "One mechanism per build ... split into pull requests, or into agents on one pull request" with the rule and its definition, and merges "A plan split across several pull requests is built by a fresh agent per pull request" into the plan-splitting bullet.
- **What a mechanism is**: one thing a change does that the next change could be built or reverted without (one rule, one check, one cue, one tool), named in the brief's first line; a refactor that has to move several files at once is one mechanism when it is one move. No example from the history is quoted, since the definition stands without one.
- **The 300k sentence** (`.claude/hooks/resume-guard.py` reads the number from it) is untouched, so `tools/test_resume_guard.py` passes unchanged.

## Picks left open to overturn

- The definition of a mechanism, the line in the opening list, steps on disjoint files starting together, and a builder's review fixes and merges of `main` staying with it while warm are the filer's and are listed under "Proposed, not asked for" in both files.

## Rejected

A check or a hook (the rule is about what the orchestrator writes in a brief, which nothing can hook), a change to the model table, and any size policing (inbox #874 in minty-dolphin; inbox #896 in plaid-raven).
