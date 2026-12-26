# One rule for a replaced drawing

**What there is:** when the models of the escape's basement went into the game, the drawings they replace were moved to the archive of rejected graphics (pull request #2780). When those of the hallways and stairwells did, the drawings were deleted (pull request #2778).

**What the skills say:** **rejected-graphics**: "artwork removed from `art/` after it shipped or was wired in moves to `docs/evidence/archive/rejected-graphics/`", which is the player's split (polite-sparrow). **illustrated-png**: a model that does not fit its SVG's canvas becomes a family of its own "and its SVG is deleted". The first is about rejected artwork; whether a drawing that a model replaces is rejected is what neither says.

**Read as** (the filer's reading of the split, not the player's words): the archive. The split moves there what is taken out of `art/` after it shipped, and a drawing that a model replaces is that.

**What to do:** say it in one skill, point the other there, and bring the drawings of the hallways and stairwells into line. They are 23 SVG files under `art/interior/`, in git's history alone, and are brought back into the archive byte for byte from the commit before the one that deleted them. **Open:** which of the two skills says it; **illustrated-png**'s "and its SVG is deleted" changes either way.

**Done when** one place says it, and the drawings of the escape's rooms are where it says.
