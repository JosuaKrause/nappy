# leafy-chipmunk — Every approved street sign is in the game in Rust, in the bubbles and at the screen's edge · 2026-12-29

**What the player gets** in the game in Rust: every thought bubble holds the street sign of its thing and, where there is
something to do, a blue sign beside it that says what. At the screen's edge the badge shows a fire truck and a robber as
white pictograms, a small yellow warning sign flashes over it, and it says no distance any more. When a bubble goes up,
for how long, its words, sounds and costs did not change. The drawings are pull request #3058's
(`docs/evidence/leafy-chipmunk-thought-bubbles-as-street-signs-2026-12-28/`, whose README says where each symbol is from
and what was tried), the game's part is #3094's, with stills and clips of it in
`docs/evidence/leafy-chipmunk-street-signs-in-the-running-game-2026-12-29/` (`beside-and-back.clip.webp` is the cloud beside her, below).

**Still open:** the loud van's sign and the pictograms of what else comes from beyond the edge (the entry leafy-chipmunk), the arrow
beside the house (golden-kestrel, her thought of home shows a house and an arrow), and whether the cyclist raises a thought
(coral-ibis).

## The cloud beside her

After a few seconds straight down the screen the camera leads her so far that a cloud over her head would lie under the
clock. There it comes down beside her. **Found by the builder and not asked for**, so all of it is open to the player's
overturn.

- **Where it stands is kept from step to step** (`CloudStand`, `game/crates/figures/src/thought_look.rs`): the side,
  and how far down it is.
- **The side is chosen once, as the cloud goes up**: behind her, where neither the stroller is nor what she walks to, or the
  other side where there is no room for the widest cloud. As first built it was chosen again each time a thought was *told*, and a
  thought is told again as its arrow turns or comes off and as another takes its place. So as she turned off a walk down the
  screen, her facing had changed and the cloud was at her other side in the next step (the review of #3094 measured up to 138 px
  at once, on day 1 among others). What decides is now whether a cloud stood in the step before, so a thought that takes the place of
  a standing one keeps the side too.
- **Down it goes with the camera, since it may never lie under the clock; back it goes at a pace of its own.** On her walks it takes 0.7 to 1 s
  down, about 6 px in a step of play. As first built it came back with the camera, which is over her again in a moment as she turns off: up to 42 px in a step, the
  whole way in four or five. Now the way back takes 0.8 s (`BACK_OVER_HER`), about 5 px in a step at the most, on the same path round her head; a bubble that ends on
  the way fades where it is.
- **The next bubble starts where it belongs.** One that goes up after another has gone is put over her head at once, or beside her where
  there is no room: a slide never goes on in it. Only a thought that takes the place of a standing one goes on in the same cloud, since
  a cloud put elsewhere in the moment it changes would be the jump again.
- **What it costs:** if she turns toward the cloud, it can lie over the stroller's hood until it is back over her head, which the slower way makes longer.

## What it stood against, and what gave way

- **The arrow on top of the crosswalk** (speckled-egret-dappled-newt and brisk-squirrel), the first of the two ways the player had named: "for crossing the
  street we could do an arrow *on top of* the street spelling out the move exactly. or a symbolic way to indicate switching the side"
  (inbox #1830 in jolly-llama). "put the action _next_ to it" replaces it.
- **One cloud with no frame or tint per purpose** (speckled-egret). A red rim and a blue sign are a frame and a color per purpose; **cues** has the
  street signs' rules in its place.
- **Each thing as the street draws it** (cozy-finch-fluffy-beaver, after "the graphics don't look like the in-game counterparts so that's very
  confusing", inbox #1811 in speckled-elk). It holds for the two loud vans alone, until their sign has its yes.
- **Kept:** every bubble teaches one true lesson (olive-yak), her words stand below while the cloud stands (amber-yak-coral-panda), and a thought comes only for what
  she sees ahead of her (grassy-kestrel).

**Readings, open to the player's correction:** "all dogs" is the dog on its leash too; the crosswalk has the same sign in both its bubbles. **Picks:** no second sign for a thing
to keep away from; the yellow sign 0.5 s on and 0.3 s off, all of them together, and under the badge where the pointer is on top or the screen's top lines are in its
way; the robber's pictogram for the one who gives chase too; the old picture in the badge, with the yellow sign, for what has no pictogram yet.

**The review items** speckled-egret, olive-yak and olive-yak-spotted-beaver asked how the old pictures read. The last two are gone with them: whether the dog alone says that the dog barks, and how
many children and whether a table or its sitter, the player has answered by the signs they chose. The first asks about the arrows' directions alone now, and olive-yak-cozy-marmot about the words.

## What the player said of it

The last word on each, and how it was met; words these replace are in the playtest amber-hedgehog.

**The game and the screen's edge**

- 2026-12-29: "can we get the signs we approved in the game?" · "with that let's get all those symbols into the game" (inbox #3062 in amber-hedgehog): every approved sign is in the game but the biker's, which no thought raises.
- 2026-12-28, the edge: "You can use 101 stvo for the warning exclamation mark for incoming objects" · "Not in a thought bubble but at the screen edge" (inbox #3062 in amber-hedgehog): the mark is at the screen's edge and in no bubble; the red-rimmed sign gave way to the yellow one, below.
- 2026-12-28, the edge: "Showing what is coming should also be a pictogram and not the in-game graphic" (inbox #3062 in amber-hedgehog): met for the fire truck and the robber. **Open for all else that comes**: the item the-pictograms-still-to-draw-at-the-edge has it.
- 2026-12-28, the edge: "remove the meters" (inbox #3062 in amber-hedgehog): no badge says a distance any more (`screens/src/badges.rs`). The arrow home keeps its number: it is no badge.
- 2026-12-28, the edge: "offscreen -- how about B with a small A2 on top?" · "put a gap between warning and object" · "off screen with the gap looks good" (inbox #3062 in amber-hedgehog): today's badge with the yellow sign small over it and a gap between the two, under it where the thing comes from above (`screens/src/badges/tests.rs`, `edge-badges.webp`).
- 2026-12-29, the edge: "can the yellow warning side be flashing?" · "and the object stays opaque" · "blinking warning looks good" (inbox #3062 in amber-hedgehog): the yellow sign is on for 0.5 s and off for 0.3 s and the badge is steady, as in the clip they saw; it stands still in a pause (`screens/src/badges/tests.rs`, `fire-truck-comes.clip.webp`).

**The signs**

- 2026-12-28: "the bubbles need to be more abstract." · "using eg the yeller is fine but put the action _next_ to it." (inbox #3053 in mossy-elk): every action is a sign of its own beside the thing's, never on it; `figures/src/thought_look/tests.rs` holds it for each arrow, and `over-her.webp` shows six.
- 2026-12-28: "use street signs as reference and style." · "follow street sign rules. red rim -> danger / avoid blue -> good." · "but look at the graphic on low resolution/blurred to confirm it's still readable" · "follow all thought bubbles from this template" · "use arrow street signs for arrows, too" (inbox #3056 in mossy-elk): the red rim, the blue and the brown are the rules of the whole set (**cues**, "The thought bubble is a cloud, a street sign and at most one beside it"); each was looked at small and blurred (`catalogue.webp` and the sheets beside it), and in the game at a phone's size.
- 2026-12-28: "Keep the old style and colors that you already have. The references I have are meant for the symbols" · "The main thing is that the colors and line weights etc are consistent throughout." · "we don't need to force existing road signs into everything." (inbox #3062 in amber-hedgehog): one table of colors and two widths of line for every sign, and official signs lend their symbols alone, and only where the player liked them so.
- 2026-12-28, the references: "All signs should be public since they're from the DOT maybe find some references online yourself" · "Also, actually use the references. Do not guess" (inbox #3062 in amber-hedgehog): every approved symbol was looked up; the evidence's README says for each which official sign it is from, or that it is ours. The word goes on for what is still to be drawn (the loud van, the pictograms at the edge).
- 2026-12-28, the two tables: "I think https://de.wikipedia.org/wiki/Bildtafel_der_Verkehrszeichen_in_der_Bundesrepublik_Deutschland_seit_2017 can be used for references" · "https://en.wikipedia.org/wiki/Road_signs_in_the_United_States RS-017 for the leash dog shape." (inbox #3062 in amber-hedgehog): both tables were used, the German one for the kids, the biker, the arrows and the closed street, the US one for the dog and for her walking.
- 2026-12-28: "You can use thinner lines for certain things in the signs." (inbox #3062 in amber-hedgehog): a second, thinner width carries the details (the barks, the arcs, the notes' stems).
- 2026-12-28, the crosswalk: "Crosswalk B I like that she thinks of herself with the stroller" · "the old one but with the new zebra crossing." (inbox #3062 in amber-hedgehog): `thought_crossing.svg` is she with the stroller over the new stripes, in both bubbles that have a crosswalk.
- 2026-12-28, the park: "The way to the park -- I don't know what the new one is supposed to be. take the old one." (inbox #3062 in amber-hedgehog): `thought_park.svg` is the tree as first approved.
- 2026-12-28, the walk home: "The walk home -- old house is better" (inbox #3062 in amber-hedgehog): `thought_home.svg` is the old house. In the game it stands alone: the arrow home is golden-kestrel's.
- 2026-12-28, the hut: "The open door -- both are bad -- draw a guardhouse instead" · "guardhouse b it is" (inbox #3062 in amber-hedgehog): `thought_door.svg` is the hut alone, for the checkpoint she may walk through.
- 2026-12-28, the arrows: "the new straight arrow looks good." · "uturn B and turn arrow look good." (inbox #3062 in amber-hedgehog): the three arrows are in the game, laid in quarter turns, and the turn mirrored for the left; `figures/src/thought_look/tests.rs` holds all four ways of each.
- 2026-12-28, a shut street: "Turn back, Turn here, The walk home -- old one is better throughout." (inbox #3062 in amber-hedgehog): the closed sign as first approved stands for whatever shuts a street.
- 2026-12-28, loud people: "Loud people A is best but remove the torso and move everything a bit down" · "B, the face as a line, as the sign has it -- this one" (inbox #3062 in amber-hedgehog): `thought_people.svg`, a head with ear defenders whose face is a line, for the cafe tables and the protest.
- 2026-12-28, the musician: "The street musician -- the new one looks better." (inbox #3062 in amber-hedgehog): `thought_music.svg` is the new one.
- 2026-12-28, the shouting man: "Shouting man A it gets the essence across" · "The straight lines are to indicate shouting/a clear source. The arcs are general noise" · "it's the sound lines. three plus thinner" · "shouting man/ barking dog okay." (inbox #3062 in amber-hedgehog): `thought_shouting.svg` with three thin straight lines, for the man shouting, the market stall's seller and the street chase.
- 2026-12-29, the loud machine: "For the loud noise use a loudspeaker with arc lines not perpendicular straight lines" · "A loud machine -- needs three arcs" · "can we get the middle between both loud machine versions?" · "loud machine is perfect now" (inbox #3062 in amber-hedgehog): `thought_loud.svg`, three arcs, halfway between its two places, for the mast, the leaf blower and the steam.
- 2026-12-29, the crash: "crash B but with more subtle crumpling" · "let's use the front wheel ones and also add a bit more in the middle that they actually touch a bit" · "new crash looks good" (inbox #3062 in amber-hedgehog): `thought_crash.svg`, as last shown.
- 2026-12-29, the dogs: "or maybe we should simplify and just choose one of the three for all dogs" · "actually, no, let's do the loose dog one" (inbox #3062 in amber-hedgehog): `thought_dog.svg` is the loose dog, and every row with a dog names it (`hints/src/pictures/tests.rs`).
- 2026-12-29, the pigeons: "let's do the original Bird B" · "with three double arcs" (inbox #3062 in amber-hedgehog): `thought_birds.svg`, three birds of two arcs each.
- 2026-12-28, the kids and the biker: "Zeichen 138-10 for the biker" · "Zeichen 136-20 for the kids" · "The kids -- yes" · "The biker -- yes" (inbox #3062 in amber-hedgehog): the kids are in the game (`thought_kids.svg`). The biker's sign is drawn and shown nowhere, since no thought is about a cyclist: coral-ibis (whether the cyclist raises a thought) asks.
- 2026-12-28, the chalk mark: "Also the ? needs to be blue since it is an action. Only the other symbol is brown" · "The chalk mark -- yes" (inbox #3062 in amber-hedgehog): the brown boat beside the blue question mark.
- 2026-12-28, the fire truck: "make it shorter and more stylized. like the idea of a fire truck not the ingame model" · "firetruck looks good now" (inbox #3062 in amber-hedgehog): `edge_fire_truck.svg` is the pictogram in the badge that announces the truck.
- 2026-12-29, the robber: "for the robber just do the beanie and the eye mask. nothing else" · "for the robber remove the white line in the beanie maybe?" · "make the robber one a bit smaller" · "robber looks better now" (inbox #3062 in amber-hedgehog): `edge_robber.svg`, the smaller one, is the pictogram in the badge of the robber, of the one who already chases too.
- 2026-12-28, the loud van: "You can try arcs above the truck" · "I'm not happy with the truck yet and with the pigeons I'm still looking for a good reference. I will let you know" (inbox #3062 in amber-hedgehog): **still open for the van**, whose words are in the item the-loud-vans-sign: its two bubbles keep the street's picture in the small cloud. The pigeons have their yes.
- 2026-12-28: "in general if you change something bring both versions up. also, normally you shouldn't change something that was already approved" (inbox #3062 in amber-hedgehog): both versions stood side by side on the pull request of the drawings, and nothing approved was changed as it went into the game. It is a rule for every change now (**playtest-feedback**).
