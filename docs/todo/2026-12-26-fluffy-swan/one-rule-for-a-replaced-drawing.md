# One rule for a replaced drawing

**What there is:** when the models of the escape's basement went into the game, the drawings they replace were moved to the archive of rejected graphics (pull request #2780). When those of the hallways and stairwells did, the drawings were deleted (pull request #2778).

**What the skills say:** **rejected-graphics**: "artwork removed from `art/` after it shipped or was wired in moves to `docs/evidence/archive/rejected-graphics/`", which is the player's split (polite-sparrow). **illustrated-png**: a model that does not fit its SVG's canvas becomes a family of its own "and its SVG is deleted". The first is about rejected artwork; whether a drawing that a model replaces is rejected is what neither says.

**What to do:** read the player's words on the split again, say in one skill which of the two is right for a drawing a model replaces, point the other there, and bring whichever of the two pull requests' drawings went the other way into line. **Open:** which it is. If their words do not settle it, it is a question for the player.

**Done when** one place says it, and the drawings of the escape's rooms are where it says.

**The drawings of the hallways and stairwells** are 23 SVG files under `art/interior/`, in git's history alone. The split reads as asking for them in the archive, since it moves there what is taken out of `art/` after it shipped; they are brought back byte for byte from the commit before the one that deleted them.
