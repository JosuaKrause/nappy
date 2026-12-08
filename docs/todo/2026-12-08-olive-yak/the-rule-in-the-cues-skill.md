# The rule in the cues skill, its hook row, and the table of what each thought teaches

**What the player gets.** The player's standing instruction, that every possible thought bubble is judged for the lesson it teaches and one that teaches nothing or something wrong does not appear or is altered (inbox #2066 in velvet-kestrel), becomes a rule a builder cannot miss: it opens the cues skill's section on the thought bubble, a pointer sits in the events skill's "Adding a row", and the files that decide a thought (`src/player/hints/**`), which the cues hook did not reach, get its row. docs/EVENTS.md gains the section "What each thought teaches": every hint and every case of a thing seen with its lesson, picture, sign and words as they stand, and the rows that declare none.

**The design** is step 1b of the joint plan, `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/plan.md`, which holds the rule's text in full, the hook and CLAUDE.md row, the gate (`./tools/lint.sh`, `tools/test_rules_hooks.sh`) and the report to the player as a skill gap; the draft of the table is in `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/design-fable.md`, sections 3.1 and 3.2. The rule names `ThoughtSpec`.

**Order.** It merges after "No plain person in a cloud" (it names `ThoughtSpec`) and is built beside it.
