# The two-planner debate for structural designs only

**Asked** (inbox #2106 in azure-stork): "do all four", answering "Use the debate only for structural designs. That means geometry, placement and contracts, where the factual critique pays off. For wording, feel and cues, which you judge by playing anyway, use one Fable design plus one Opus critique with no discussion rounds, then build. That would save about $15–35 per design and probably a day of turnaround." **Read as** (the capturing agent's reading, agreed): the rule of inbox #2051 in curly-lynx narrows. Sonnet builds; Opus reviews, since it is a change to what a rule says.

**What it overturns, and who agreed.** The debate (inbox #2051 in curly-lynx) covers every design for an open work item. The player's "do all four" agrees to narrowing it, so the pull request's record says: asked for the debate on every such design, narrowed to structural designs on 2026-12-10 at inbox #2106 in azure-stork, because of the cost the note gives ($16-51 a debate against a median of $11 for a single Fable design the week before) and the picks the player overturned within days (the policeman warning, the glow line, the thought texts), which the debate had not caught.

**The rule.**
- **Structural designs** (geometry, placement, contracts: where the critique finds factual errors in the other plan) keep the debate exactly as it is: two plans, two critiques, discussion in rounds, one signed plan.
- **A design of wording, feel or a cue** gets one Fable design and one Opus critique of it, no discussion rounds, then the build. The Opus critique is the second planner's critique reduced to what is wrong with the one design, written to `critique-of-fable-by-opus.md` in the design's folder; neither writes a plan of their own.
- **Where it goes:** every place in `.claude/skills/orchestrating/SKILL.md` the debate is stated: the opening rule list's bullet, the model table's first row, the table's "A pull request labelled `fable-only`" row, "A design is made by two planners" (which gains the lighter path as its own short step list, and says what decides which path), and the "Proposed, not asked for" bullet on how the debate is run. Search the skill, `CLAUDE.md`, the other skills and `.claude/hooks/` for `debate`, `two planners` and `inbox #2051` and settle each hit.

**What the text must settle**, each a filer's proposal, open to the player's overturn:
1. **Who decides which path.** The orchestrator, in the brief's first line, by the design's subject: a design that fixes geometry, a placement or a contract is structural; a design of the words a thing says, how it feels or what cue shows it is not. A design with both parts is structural, and in doubt it is structural.
2. **What becomes of the critique.** The orchestrator reads it against the code and the records and writes into the builder's brief which of its points the build adopts and which it sets aside with the reason; the builder is not handed an unresolved critique. (The plainer alternative: the Fable designer revises once from the critique, which adds a round the note's "no discussion rounds" asks to avoid.)
3. **The fork lines.** The forks only the player can decide go to the board through its check as before; for the lighter path they are the design's, not a signed plan's.
4. **Where the working lives.** As the debate: `.claude/briefs/designs/<name>/`, and copied under `docs/evidence/` when the design is built, named in the record.

**What it must not do:** weaken what the debate owes a structural design, or change the model table's rule that Fable writes only the design and Opus reviews the build.

**Search first:** `tools/decisions.sh misty-dolphin` and `tools/decisions.sh curly-puffin` (the rule and the first run).
