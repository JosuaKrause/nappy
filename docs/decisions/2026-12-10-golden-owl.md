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

## The debate for structural designs only

Built from inbox #2106 in azure-stork, "do all four", the second of its four suggestions: use the debate only for structural designs, and give a design of wording, feel or a cue one Fable design and one Opus critique with no discussion rounds, then the build. The player's words accept the suggestion and say nothing else about it; the reasons are the usage analysis's, not the player's. The analysis (the assistant's, in the note) gave two-planner designs at $16-51 each against a median of $11 for a single Fable design the week before, and listed picks the player overturned within days (the policeman warning, the glow line, the thought texts). It does not say the debate failed to catch those picks, and this record does not either.

The rule of inbox #2051 in curly-lynx asked for the debate on every design for an open work item (the record misty-dolphin; the first run is curly-puffin). It now covers structural designs only: geometry, placement and contracts, where the critique finds factual errors in the other plan, and it keeps its two plans, two critiques, rounds and one signed plan unchanged.

### What was built

- `.claude/skills/orchestrating/SKILL.md` states the two paths in the opening list, in the model table (the design row split in two, the `fable-only` row and the "A design: always detailed" row naming both), in "A design is made by two planners" (the opening paragraph says what is structural, a new "Which path" and "The lighter path" give the decision and the four steps, "Where the files go" names the lighter path's files), and in "Proposed, not asked for".
- `.claude/skills/pr-review/SKILL.md`'s mention of two planners for a rethink that is a design points at both paths.
- **The lighter path**: Fable writes `design.md` with its "For the player" forks; an Opus agent writes `critique-of-fable-by-opus.md` and no plan of its own; the orchestrator writes into the builder's brief which critique points the build adopts and which it sets aside, with the reasons; the forks go to the board through its check. The model table's rule that Fable writes only the design and Opus reviews the build is unchanged.

### Picks left open to overturn

The filer's, listed under "Proposed, not asked for": the orchestrator decides the path by subject and names it in the designer's brief; a design with both parts, or in doubt, is structural; the critique is the second planner's reduced to the one design; the orchestrator resolves it into the brief; the working lives where the debate's does; an Opus designer and a second Opus critic take Fable's place when it cannot be used.

### Rejected

The designer revising once from the critique: it adds the round the player's words ask to avoid. Handing the builder the critique unresolved: the builder would adjudicate it.
