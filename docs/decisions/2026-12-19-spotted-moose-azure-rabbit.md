# spotted-moose — The street's new things are game art · 2026-12-19

Steps P1 and P2 of the entry's plan, in one pull request, since both write the same lines of `assets/atlases/membership.json`. Nothing draws the pictures yet; the steps that lay them follow, and the entry stays open for them.

## What the player asked

The lamps, the light for people on foot and the rest are among the "new additions" they like (inbox #2445 in plush-yak); the bicycle stand with and without a bicycle, the newspaper boxes, the hydrant with posts and both mailboxes stay (inbox #2451 in bouncy-finch); the bin is nearly empty at first and overflows later (inbox #2454 in bouncy-finch); and "let's build it for now anyway; I want to see everything we planned in game" (inbox #2451 in bouncy-finch), read by the orchestrating session as the yes that lets the pictures in.

## What was built

`art/illustrated/street-fixtures/`: 63 pictures, each its render byte for byte: the street lamp dark and lit, the traffic light in its states, the light for people on foot, the hydrant and its post, the mailbox and the relay mailbox, three newspaper boxes, the bicycle stand and the bicycle, the bin in its fillings and the trash round it. Each one's foot and ground point are in `docs/evidence/spotted-moose-the-fixtures-as-pictures-2026-12-19/`. They are baked on `street_kit`, the page the traffic light is drawn from, read once at startup and held.

**Each thing casts the long shadow of its own shape**, rendered from the model it is drawn from, as a walker and a car do; the pictures are on the shadows' page. The plan named no shadow, and the orchestrating session picked the long one over an oval under the foot, which a person standing beside the lamp does not have. That is the orchestrating session's pick and not the player's words, open to the player's overturn; the entry README lists it under "Proposed, not asked for".

## Not installed

The fire alarm, the telephone, the parking meter and the street sign, which the player took out; the furniture folder's first bin, which the one with twelve slats replaces; the open hydrant, the hydrant without its cap and the worn post, which no step lays.
