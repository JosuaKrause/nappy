priority: now

# curly-walrus — Everything in the game gets a model, what still has the old graphics first · filed 2026-12-23

**The player's words** (the playtest files are `docs/playtests/2026-12-23-amber-marten.md` and `docs/playtests/2026-12-23-calm-gecko.md`), direct quotes, in the order said:

- Of what comes first: "it's nice to get some variation there but a lot of elements in the game have still the old graphics -- maybe let's focus on converting those first before going horizontal. for example the playground is still a super primitive drawing" (inbox #2736 in amber-marten).
- Of what shuts a sidewalk: "so for new things to convert almost all of the stree blockers (market stall, restaurant, dumpster, etc.) that come up in the tutorial don't read as blocking the sidewalk. we need to properly model them and size them like we did with the van and construction" (inbox #2736 in amber-marten).
- Of the yellow on the curb: "I think that is the main problem that caused us to use the yellow tint. if it is clearly readable that a path is blocked then people won't try" · "but let's not remove the tint just yet" (inbox #2736 in amber-marten).
- Of the goal: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten).
- Of the four things that stay without a model: "those are textures so yeah they don't need models. also agree on the easter egg" · "we can keep it like it is" (inbox #2736 in amber-marten).
- Of the escape: "I think you forgot the whole escape in your list of things to model" · "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten).
- Of road construction: "road construction can be randomly with and without crew" (inbox #2736 in amber-marten).
- Of what is modelled already: "let's the what is modeled in the game, like the vans and sewer, cable, electricity crews" (inbox #2736 in amber-marten).
- Of whatever stands on a sidewalk, said of the dug-up sidewalk on the lower one: "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko).
- Of the order below, asked whether it is right and told that without a word it is followed: "oh New: everything that still has the old graphics was a question? I thought it was informative. go ahead" (inbox #2752 in calm-gecko).
- Of the flat pictures: "so, the flat graphics like symbols etc we said we don't need models but can you take another look at them later -- might be able to get something better looking" (inbox #2752 in calm-gecko).

**Read as** (the assistant's reading, not the player's words):

- What is still drawn the old way is replaced by its model before further variants of things that have one (more crews, more kinds) are made.
- Everything that stands, lies, walks or drives in the game's world, the ground and the house from inside included, is rendered from a Blender model. Four things keep no model: the signs on the screen (over her and the baby, the thought bubble, the danger badges at the edge), the buttons, meters and title, the chalk marks and sprayed signs, and the pelican on the bicycle. The first three get another look later at whether they can be drawn better (the entry breezy-puffin); the pelican stays as it is.
- What shuts a sidewalk comes first, those of the tutorial before the rest, modelled and sized to the sidewalk so that one sees at a glance that nobody gets past.
- Road construction has a crew at some sites and none at others, picked at random.
- The yellow on the curb stays for now. Once what shuts a sidewalk reads as shut, whether the yellow is still needed is asked again; it is not a plan to take it out.
- "let's the what is modeled in the game" has a word missing: put what is modelled already into the game first, like the vans at real size and the three crews of the repair van.
- For every step of this entry that puts something on a sidewalk: on the lower sidewalk of a street running across it is as deep as on the upper one. The sidewalk is measured whole, with the strip that the building's roof hides, and the thing goes on under the roof, which covers its near part. Nothing is made shorter to end at the roof's edge. The market stall is the exception, which they ask to take only half of its sidewalk (the entry [sunny-koala](../2026-12-24-sunny-koala/README.md)).
- The hallway, the stairs, the lobby and the basement of the escape are modelled properly, as real rooms and stairs. The earlier instructions about single pixels of their drawings no longer bind how they look; what the rooms do in play stays.

**No step waits for the player's yes.** Their words (the playtest file is `docs/playtests/2026-12-24-velvet-sparrow.md`), direct quote: "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too. I will comment on everything eventually but it's not a problem to have the initial version in the game" (inbox #2785 in velvet-sparrow). **Read as** (the assistant's reading): every model goes into the game as soon as it is built, reviewed and green, on the assistant's pick where a question about it is open; the pictures and questions keep going onto the page (#2231), also for what is in the game, and what the player says there is then changed in the game. A question they have not answered stays a question, built on the pick. It holds "for now", until they say otherwise.

**The list** of what still has the old graphics, with its pictures, what is modelled already and which entry plans what, is `docs/evidence/what-still-has-the-old-graphics-2026-12-23/README.md`.

**The order** is the one the player was shown on the page of pictures (#2231), one item a step, and they said of it "go ahead" (inbox #2752 in calm-gecko). **Read as** (the assistant's reading): the order stands as shown.

**Where a step's work is planned in another entry it is built there and not filed twice**: the item names the entry, holds what that entry does not, and is deleted when its step is in the game.

**While the game moves to Rust** (the entry sandy-bunny) the models and their pictures go on. Putting one into the game goes on only where it needs no change of the code; the rest waits for the new game, and with it pull requests #2781 (the escape's street) and #2762 (what shuts a whole street), which stay open and are brought up to date after the switch.

**Items.** One for each model, in its step's order; each carries every sentence the player said of that model, under "What the player said of it", and is read whole before work on the model starts or goes on (inbox #2788 in olive-lemur). In that section only what stands in quotation marks is the player's; the state after it, and what it asks of the model, are the filer's reading. A sentence of theirs that a later one replaced is there only where it explains the later one. Step 1, what shuts a sidewalk, step 3, the parked vans and trucks at real size with the repair van's three crews, step 7, the shouting man, the man with the leaf blower, the dog walker and all the dogs, and step 8, the garbage sacks and the litter, are in the game, so no item holds them.

- **Step 2:** [the-fountain-in-paved-squares.md](the-fountain-in-paved-squares.md), [the-statue-in-paved-squares.md](the-statue-in-paved-squares.md).
- **Step 4, what shuts a whole street:** [what-shuts-a-whole-street.md](what-shuts-a-whole-street.md) (a crew at some of the closed roads), [the-fallen-house-front-and-wall.md](the-fallen-house-front-and-wall.md), [the-big-old-tree-that-falls.md](the-big-old-tree-that-falls.md), [the-cars-behind-a-closed-streets-barriers.md](the-cars-behind-a-closed-streets-barriers.md) (the two crashed cars of a street closed by an accident).
- **Step 5:** [street-trees-and-the-trees-of-squares.md](street-trees-and-the-trees-of-squares.md).
- **Step 6:** [the-unmarked-van.md](the-unmarked-van.md), [the-army-truck.md](the-army-truck.md).
- **Step 9:** [the-roofs.md](the-roofs.md).
- **Step 11, the escape:** [the-whole-escape.md](the-whole-escape.md) (what its parts share, and the tunnel and the bridge), [the-escapes-lobby.md](the-escapes-lobby.md), [the-escapes-collapsed-houses.md](the-escapes-collapsed-houses.md), [the-escapes-barricade.md](the-escapes-barricade.md), [the-escapes-craters.md](the-escapes-craters.md), [the-gunmen.md](the-gunmen.md).
- **Step 12, everything else that is still flat:** [the-cat.md](the-cat.md), [the-pigeons.md](the-pigeons.md), [the-squirrels.md](the-squirrels.md), [the-mouse-in-the-alleys.md](the-mouse-in-the-alleys.md), [the-cyclist.md](the-cyclist.md), [the-street-musician.md](the-street-musician.md), [the-poster-crew.md](the-poster-crew.md), [the-protesters.md](the-protesters.md), [the-loudspeaker-masts.md](the-loudspeaker-masts.md), [the-food-cart.md](the-food-cart.md), [the-power-station.md](the-power-station.md), [the-ground-of-parks-and-woods.md](the-ground-of-parks-and-woods.md), [the-sea-wall-with-its-rail-and-lanterns.md](the-sea-wall-with-its-rail-and-lanterns.md), [the-fence-at-the-citys-edge.md](the-fence-at-the-citys-edge.md), [the-fence-round-a-shut-park.md](the-fence-round-a-shut-park.md), [the-police-tape-round-a-closing-park.md](the-police-tape-round-a-closing-park.md), [the-papers-that-blow-through-the-streets.md](the-papers-that-blow-through-the-streets.md), and the small remainder in [everything-else-that-is-still-flat.md](everything-else-that-is-still-flat.md). The people still drawn by hand have their items in the entry crisp-chipmunk.

**Beside the models:** [the-escapes-replaced-drawings-go-into-the-archive.md](the-escapes-replaced-drawings-go-into-the-archive.md).

## What the player said of all things of a kind

An item names the groups below that hold for it and does not repeat their words. The goal, "No step waits for the player's yes" and the rule for whatever stands on a sidewalk are above.

**Every model:**
- "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron), and "I want to retain our current general art style but based on better models" (inbox #2201 in bouncy-hedgehog).
- Of what is judged, the picture in play: "they only need to look fitting during gameplay" (PLAYTEST-30), and "the high resolution graphics don't fit the low resolution screen and it just looks noisy" (PLAYTEST-42).
- Of the pictures shown to them, new models alone and in their surroundings: "why do you keep adding small things?" (inbox #2752 in calm-gecko), "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten), "needs to be in context of the actual surroundings you'd see in game" (curly-alpaca).
- Of directions: "maybe create 8 directional sprite sheets for all assets even if some direction is not currently used." (PLAYTEST-30), "make sure they're consistent throughout." (PLAYTEST-62).
- Of motion: "if only a part of a sprite is animated we stencil it out and have the animation in a separate sprite" (sunny-lynx).
- Of shadows: "for most objects the oval spans the entire visual bounding box. this does not read as shadow." (inbox #423 in minty-hedgehog), "The ellipse ones don't work well." (inbox #700 in velvet-marten). A model brings the long shadow of its own shape.
- Of the halo: it is "only the outline of the object not the influence radius" and does "not extend more than a few pixels beyond the object's outline." (the record `docs/decisions/2026-09-07-M89-a-halo-says-what-is-costing-her.md`), so it is as good as the picture's edge; and "the halo doesn't update when the drawn sprite updates." (PLAYTEST-66). Met on main; it follows each new picture too.
- Of files: "never draw in code -- at the very least use svgs" (PLAYTEST-29 3); in the words of the file, not the player's, already the first playtest asked for real asset files in place of pictures drawn in code (PLAYTEST-01 13).
- Of danger: "remember the main indicator should be the entity itself" (PLAYTEST-05 3); and in the words of the file, not the player's: how dangerous a thing is should be visible from looking at the thing (PLAYTEST-02 8).

**Sizes, which come from people:** "let's focus on the size first. take a few example placements and try out different sizes with people comparisons" (inbox #2336 in amber-lemur).

**Every person:** "let's make people less blocky." (PLAYTEST-123 4), and "the people should look like people in the game" (PLAYTEST-50 4), said of the crash's.

**Whoever walks:**
- 32 pictures a walk: "it doesn't work without 32. with 8 it just doesn't look good" (inbox #2552 in fluffy-koala).
- Feet that carry the body: "the leg movement happens independently from the movement on the ground so it looks like the objects are floating" (PLAYTEST-30).
- "when stopping movement the animation should always go to the together frame" (PLAYTEST-65).

**Whoever stands, sits or works in one place:** "all of them should have some motion or animation. even if it's just a blink or something. it looks weird if there is no motion at all" (inbox #2418 in speckled-marmot), and earlier "all living things should have movement animation" (PLAYTEST-56).

**Whoever charges at her on foot:**
- Three stages one can tell apart: "neutral (with neutral visuals), warning (when the player gets close; needs to be visually distinct), and then the actual charging." (inbox #699 in velvet-marten).
- "the raising is to indicate a warning to the user" (inbox #761 in minty-lemur), "If it will never charge it won't need a warning." (inbox #764 in minty-lemur).
- While he warns he stands: "nobody walks -- only the robber" (inbox #748 in woolly-penguin).

**Every vehicle:**
- "if you draw the spokes they need to be turning. also make them a bit muted so they don't pop out as much" (inbox #2264 in sandy-heron).
- "cars could bop up and down while the wheels stay in the same place" (PLAYTEST-56). Met on main: "Bob looks good" (PLAYTEST-128 7).
- "cars should always be parked alongside the travel direction." (inbox #2332 in pebbly-otter).
- "cars should only be lethal in front of them while they're driving. if they're standing still they are good." (inbox #433 in minty-hedgehog), and "new car rule should apply generally." (inbox #2583 in plush-magpie), open in the entry speckled-wombat.

**What shuts a whole street:**
- "should still be possible to avoid them but it should be clear that that road cannot be taken" (PLAYTEST-01 12), with road construction, a fallen tree and a car accident as their examples. It is the first ask for all of these things: one look says that nobody gets through.
- "even if she can technically walk through it everything about it tells the player to not do that." (inbox #1179 in gray-dolphin), said of a roadblock; only "a gap with a full sidewalk" (inbox #1179 in gray-dolphin) reads as a way.
- On a street running up it is seen from its own side: "vertical barriers look wrong (just sideways textures stacked on top of each other)" (PLAYTEST-64), as first said in PLAYTEST-19 and PLAYTEST-50.
- "inside fully blocked streets (eg tree) restaurants etc can still spawn which is silly" (PLAYTEST-49 5). Met on main, and stays.
- "only things like a fallen tree (which blocks the whole street) should prevent cars from entering" (PLAYTEST-78). Met on main; people on foot "should still go into the section until they cannot continue." (PLAYTEST-78).
- "static blockages in general shouldn't increase excitement" (PLAYTEST-25 9).
- "also there shouldn't be any barricades on the main road ever.", with the exception "(this doesn't apply to escape)" (inbox #1186 in gentle-owl), which may seal the main road. Met on main, and stays.

**What a walker does at a thing that stands:** "if it's people or dogs it's fine." (inbox #905 in freckled-moose), to walk through them; "if it's a restaurant or car they should avoid" (inbox #905 in freckled-moose). Met on main.

**What comes from off the screen:** "I don't want any pop in" (inbox #598 in olive-hedgehog). Met on main, and stays.

**The rule for models.** What is modelled here is modelled with its real shape and depth and toned down only after a picture shows noise, as the skill **illustrated-png**, "Rendered from a model", says (inbox #2277 in sandy-heron).

**The band `now`** is the filer's reading of "let's focus on converting those first".
