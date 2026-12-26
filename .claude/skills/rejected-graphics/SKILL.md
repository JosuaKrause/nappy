---
name: rejected-graphics
description: Guard the rejected graphics archive, and where rejected artwork goes. Load BEFORE moving artwork into this archive or citing it.
---

# Rejected graphics archive

Preserve artwork rejected by a human, and artwork suggested for human review. Keep drafts
rejected only internally by an assistant outside the repository. This retention rule applies
to both SVG authoring and PNG transfer; it does not call for deleting human rejection records.

**Where rejected artwork goes** is the player's split, by the candidate's stage (polite-sparrow): a
candidate rejected during its family's review stays beside that family's evidence with its verdict;
artwork removed from `art/` after it shipped or was wired in moves to
`docs/evidence/archive/rejected-graphics/`. An in-review rejection stays with the family that
produced it, and an out-of-service removal moves to this archive. A drawing that a model replaces in the
game is such a removal: it moves here and is not only deleted.

Everything under `docs/evidence/archive/rejected-graphics/` is preserved for posterity only. These
are rejected experiments, not visual guidance, style references, prompt inputs, or implementation
targets. Use the approved references in `docs/style-references/` and the roles documented in
`docs/VISUALS.md` for active work. Do not copy archived assets into a new family or cite them as
approval evidence.
