# The stroller and each pigeon are sorted at their own feet

**What the player gets.** The stroller is in front of or behind a person, a tree or a building's corner by where its own wheels are, not by where she stands; and a pigeon behind a person or a car is behind them, where today the whole flock is drawn at one depth. No picture is cut.

**The car stays as it is here**, so people still stand on its hood for a moment as it passes; that is the other item.

**Where it touches the code** (the record plaid-puffin has more):
- The stroller is drawn as a node of its own at its own feet (`Stroller`).
- Each pigeon is a node that is moved to the bird's spot on the ground every frame (`FlockLook`). `DrawLayer.add_slices()`, which the long barriers use, sets a slice's feet once and is not enough.
- **The pigeons' shadows stay with the event.** A shadow drawn from any canvas but the event's own is filled in place (`EventLook._put_down_shadow()`), so a bird that drew its own would lay it over people and cost the draws this item saves.
- **The glow** round a flock that charges the meter stays behind every bird of it.
- **The pigeons and the stroller move to the crowd's atlas page** (`assets/atlases/membership.json`), since a draw ends each time two neighbors in the order come from different pages. The parents stay on pages of their own: the player wanted no page that holds both, "since it's guaranteed to not use half of it" (PLAYTEST-109; the record M171, the groups and the moments a page may load).

**A step back at low roofs, unless the shader is tried.** At a building one row high today's order has the flock in front, and by height most of that is right. Sorted at its own feet, every bird whose spot on the ground is behind the building's front goes behind the whole building, the high ones too. The buildings beside her home's notch are that low. Accepted for now (proposed, not asked for): the birds are harmless, and the shader, tried only if the cut of the car bothers the player, would put it right.

**The stroller over him, his arrow over the stroller.** The player's words are that the soldier was settled by saying two halves (inbox #2305 in round-penguin). Read as: somebody who chases her from behind the stroller is partly hidden by its hood, and the arrow over him is never under it; the entry's README says what is read and what is proposed. (The assistant's reading, not the player's words.)

**Measured on a phone before it is kept**: a frame on a crowded street with a flock in view, against the build before it. Draws are what the web build pays most for there (the record M124, the phone half), and no phone was measured in the trial.
