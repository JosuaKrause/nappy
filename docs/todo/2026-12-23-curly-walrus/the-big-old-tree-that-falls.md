# The big old tree that falls and shuts a street

**Part of step 4 of the order, what shuts a whole street.**

**What the player gets:** the tree that has fallen across a street is rendered from a model, and it is one they have seen standing.

**Modelled, and putting it into the game is what is left** (pull request #2762).

**For putting it into the game.** Read off the pictures, in pixels along the street, where a body across the street is 48 today; the README of the evidence folder has the rest.
- **Tree:** its body follows the roots, the trunk and the crown, 244 at a slant. The standing one needs a pit of 42 by 36 and room for a crown 118 wide away from a door.

**The tree that falls is a big old tree one has seen standing.** The player's words, direct quotes from `docs/playtests/2026-12-23-calm-gecko.md`: of the first pictures, "so the tree across the street is not any tree that could show up anywhere in the game right now. how can it be explained?"; offered three ways to explain it, "we can put occasional big trees on upper sidewalks. let's see how that looks like. the two trees falling I'm not sure if that would be enough anyway"; and of the big old tree standing and fallen, "good now" (inbox #2752 in calm-gecko).

**Read as** (the assistant's reading, not the player's words):
- Now and then a big old tree stands among the small ones on the upper sidewalk of a street running across. The one that falls and shuts the street is one of these: on other days it is seen standing, and on that day its spot is empty.
- Two ordinary trees falling, one from each side, is out.
- A street running up has no upper sidewalk, so it is shut by something else.

**What it narrows:** their earlier rule, direct quote: "fallen trees should only be possible on streets with trees and one spot should be empty (the fallen tree's spot)" (PLAYTEST-57). Both halves stay; the streets the fallen tree can shut become those with a big old tree, where today any street with trees, running up or across, will do (`ClosurePlanner`, which names a shut street's kind, and the seals' fallen tree with it).

**The orchestrating session's picks**, open to the player's overturn: about one in every five to six blocks has one (asked with the pictures, which they answered "good now"), and it stands clear of a house's door.

## What the player said of it

- 2026-09-10: "also I noticed that objects like fallen trees don't stop/redirect traffic or pedestrians" (PLAYTEST-52). Met on main, and stays.
- 2026-09-11: "can we make only some streets have trees? it should be continuous segments of 3/4/5 blocks randomly placed on the map in both directions. fallen trees should only be possible on streets with trees and one spot should be empty (the fallen tree's spot)" (PLAYTEST-57). Met on main; narrowed by the words of 2026-12-23.
- 2026-09-12: "so trees must be quite rare to be able to still place vans restaurants etc." (PLAYTEST-58). Holds for how many big trees there are.
- 2026-10-03, of an earlier painted version: "the water main break and fallen tree look worse than the SVG version and basically don't add anything over those versions" (bouncy-squirrel). Replaced; that version is gone.
- 2026-12-23: "so the tree across the street is not any tree that could show up anywhere in the game right now. how can it be explained?" · "we can put occasional big trees on upper sidewalks. let's see how that looks like. the two trees falling I'm not sure if that would be enough anyway" · "New: now and then a big old tree on an upper sidewalk -- good now" (inbox #2752 in calm-gecko). Met in the pictures, open in the game.

**Rules of theirs that hold for it:**

- Of sizes, which come from people: "let's focus on the size first. take a few example placements and try out different sizes with people comparisons" (inbox #2336 in amber-lemur).
- Of what shuts a sidewalk, the whole lower one with the 16 pixels under the roof: "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko).
- Of every model: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten); "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron). It goes in once it is built, reviewed and green, with no yes waited for (inbox #2785 in velvet-sparrow), and is shown beside new models alone: "why do you keep adding small things?" (inbox #2752 in calm-gecko).
