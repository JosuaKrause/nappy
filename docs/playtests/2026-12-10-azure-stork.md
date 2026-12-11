# Playtest azure-stork — Four suggestions from the usage analysis: one mechanism per pull request, the debate for structural designs only, lint for the paperwork findings, and compaction stays

2026-12-10.

One note from the orchestrating session's inbox, copied as it stood when filed. The player's words answer four suggestions that closed a usage analysis; the suggestions are in the context block.

## #2106

1. **Context** (the assistant's):

   The words answer the four suggestions closing a usage analysis (a non-orchestrating session, Nov 26 18:17Z to Dec 11 02:00Z; data in ~/.claude/nappy-agent-stats/usage/2026-12-10/), which read, as shown:

   **What I'd suggest**
   1. **One mechanism per PR, one fresh builder per PR.** This targets the 3.5× PR growth, the Opus builds peaking at 365k, and the compactions. When a plan lists several steps, the orchestrator splits them into separate briefs before spawning anyone.
   2. **Use the debate only for structural designs.** That means geometry, placement and contracts, where the factual critique pays off. For wording, feel and cues, which you judge by playing anyway, use one Fable design plus one Opus critique with no discussion rounds, then build. That would save about $15–35 per design and probably a day of turnaround.
   3. **Catch the paperwork before review.** Records, docs and citation issues are a third of blocking items. I can classify the 1,390 blocking items from Dec 4–10 to find which recurring ones a lint rule could catch, so builders fix them before the reviewer sees them.
   4. **Keep compaction at 400k.**

   Items 1 and 2 change rules (the orchestrating skill and #2051), so I haven't made them. Tell me which to file.

   The figures behind them, from the same analysis:
   - Game PRs grew: median diff 343 lines (Nov 18-26), 705 (Nov 27-Dec 3), 1,217 (Dec 4-10); median files 16 to 33. Reviewer posts per game PR 2.5 to 3.3; PRs with two or more changes-requested reviews 36% to 63%. Inline findings per 1k diff lines fell 6.6 to 1.7.
   - Sub-agents since Dec 2: 76 of 611 compacted automatically (98 compactions), 46% of sub-agent spend past 250k context. Opus builds Dec 4-10: median peak 365k, 75% compacted. Fable planners: 74% compacted. Compaction itself saved about $315 net of $37 in rewrites; compacted agents graded 91% good (2.17 rounds) against 95% (250-368k, not compacted) and 98% (under 250k).
   - Two-planner designs since Dec 7: $16-51 each against a median of $11 for a single Fable design the week before; Fable 24% of spend Dec 4-10 (4% before). The 8 game PRs built from a signed plan: first review sent back 100% (11 without a plan: 100%), inline findings 12.4 (9.5), median diff 4,769 lines (1,658). Each critique listed 15-66 items, 1-9 of them factual errors in the other plan. Picks the player overturned within days: the policeman warning (#2085), the glow line (removed in #2094), the thought texts (#2073, #2079, #2080).
   - Blocking items in changes-requested reviews, Nov 18-26 to Dec 4-10: records/queue/docs 26% to 32%, the player's words and the design 12% to 21%, code 36% to 28%, tests 32% to 20%.

2. **The note.**

   > do all four

3. **Read as:** (the assistant's interpretation, not the player's words)

   All four suggestions are wanted, each as work on how the project is worked on (orchestrating, "Work on how the project is worked on goes first"):
   1. A rule in the orchestrating skill and writing-a-brief.md: one mechanism per pull request, one fresh builder per pull request; a plan with several steps is split into one brief per step before any builder is spawned.
   2. The two-planner debate (inbox #2051 in curly-lynx) narrowed to structural designs (geometry, placement, contracts); a design of wording, feel or a cue gets one Fable design and one Opus critique, no discussion rounds, then the build.
   3. Lint checks for the recurring paperwork findings a script can catch, chosen from a classification of the Dec 4-10 blocking review items (the session that captured this note does the classification and appends it here).
   4. No change: the harness's 400k autocompact for sub-agents stays; the context numbers (250k, 300k, 350k) stay as they are.

4. **Note** (the assistant's):

   The classification for the third item (the lint checks). The data is in a git-ignored design folder of the main checkout. It is copied into the repository, in `docs/evidence/golden-owl-review-findings-2026-12-10/` (the filing replaces the local path the note gave; `findings.json` joins the items and the three class files for the 573 findings, and `lint-candidates.json` is the totals):
   - items.json: each item, with its PR;
   - class-0.json, class-1.json, class-2.json: per item, whether it is a finding, its category, whether a script could catch it, and the check;
   - lint-candidates.json: the totals.

   The 1,390 bullets of the changes-requested reviews on PRs opened Dec 4-10 were read by three Sonnet agents. 573 of them are findings; the rest confirm something holds, or are headers and verdicts.

   Findings by category:
   - a doc false against the code or a probe: 158 (28%)
   - the PR description wrong or stale: 65 (11%)
   - evidence: 61 (11%)
   - test: 56 (10%)
   - code bug: 46 (8%)
   - record: 42 (7%)
   - other: 36 (6%)
   - a reading not marked as the filer's: 26 (5%)
   - queue layout: 23 (4%)
   - citation: 14 (2%)
   - wording: 14 (2%)
   - the player's words or the plan not followed: 12 (2%)
   - layering: 12 (2%)
   - review item: 8 (1%)

   A deterministic script could catch 35 of the findings (6%), and flag candidates for 51 more (9%). The other 487 need judgement. A lint closes a small part of the review rounds; most of the paperwork findings are prose that is false against the code, which no script reads.

   The checks worth building, by findings covered (fully and partly). None is in tools/lint.sh today; check_citations.py reads only CLAUDE.md and the skills.
   1. A path, file or identifier named in backticks in a committed doc exists at the head: 26 (9 and 17).
   2. Queue layout: an entry README lists only item files that exist, and every item file is listed; an entry with no item files left is deleted; no "built", "done" or "merged" narration under docs/todo: 14 (2 and 12).
   3. Evidence folder: a README is present, no file is over the 1 MB cap, and the file count and revision the README states match the folder: 13 (5 and 8).
   4. A citation in docs/decisions, docs/todo and docs/review resolves (the playtest exists and holds the statement number, a named record exists), as check_citations.py already does for CLAUDE.md and the skills: 10 (6 and 4).
   5. No local or git-ignored path (/Users/, .claude/briefs/, a job's tmp) in a committed doc: 3 (3 and 0).
   A further 20 scriptable findings are one-offs, such as a missing final newline, a stray .uid file, or a probe patch that does not apply.
