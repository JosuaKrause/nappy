priority: now
after: 2026-12-25-sandy-bunny

# spotted-moose — Where the new things of the streets and the parks stand · filed 2026-12-19

**The player's words** (the playtest file is `docs/playtests/2026-12-19-plush-yak.md`). Of the new things of the streets and the parks on the page of pictures #2231 (pull request #2433), told that the lights for people on foot would be left out unless they objected, direct quote: "I like the new additions (pedestrian traffic light for the main road, street lights, etc) we need to be careful about placing them. we can also do mailbox, hydrants, etc." (inbox #2445 in plush-yak). Of the extras, once they were shown (`docs/evidence/sandy-penguin-mailbox-and-hydrants-2026-12-19/`, pull request #2446), direct quote: "the fire box (red box on a pole) and telephone box and the parking meter we can remove" and "bike rack, bike rack with bike, news boxes, fire hydrant with separators, mailboxes, mail distribution boxes I like. street sign I don't want either, it would either need to be everywhere (which would oversaturate) or nowhere (better)" (inbox #2451 in bouncy-finch). Of building them, direct quote: "let's build it for now anyway; I want to see everything we planned in game" (inbox #2451 in bouncy-finch).

**Read as:**
- The lights for people on foot go in, at the main road. Everything new that was shown stays, and a mailbox, hydrants and things like them are modelled too. (The assistant's reading, not the player's words.)
- "Careful about placing them": where each thing stands is planned before any of it goes into the game, for what it blocks, hides and crowds. (The assistant's reading, not the player's words.)
- The extras that stay are the bicycle stand, empty and with a bicycle, the newspaper boxes, the hydrant with its posts, the mailbox and the relay mailbox, the box with no slot ("mail distribution boxes"); the fire alarm box, the telephone, the parking meter and the street sign are out. (The assistant's reading of inbox #2451 in bouncy-finch, whose words name the red box on a pole as "the fire box".)

**Context.** The things are modelled and shown: street lamps and park lamps, bins, flower beds, the playground's pieces (a slide, a sandbox, a seesaw, swings), benches, guards and stakes at young trees, traffic lights, and lights for people on foot (`docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/`, pull request #2433), and a mailbox, hydrants with their posts and the extras nobody asked for, newspaper boxes, a bicycle stand, with and without a bicycle, and the four the player has taken out, a telephone, a parking meter, a fire alarm and a street sign (`docs/evidence/sandy-penguin-mailbox-and-hydrants-2026-12-19/`, pull request #2446), and the bin at four fillings (`docs/evidence/spotted-stork-the-bin-filling-2026-12-20/`). In the game are the parks' benches, lamps, trash cans, flower beds, fountains and statues (`ParkFurniture`), the street lamps at the crossings, lit at dusk, the main road's traffic lights and its lights for people on foot (`tools/decisions.sh spotted-moose-tiny-goose`). The trees are the entry freckled-magpie's, and the hedges of the parks the entry feathery-hawk's.

**The plan is signed**: [plan.md](plan.md), made by a Fable planner and an Opus planner who planned apart, criticized each other's plan, discussed in three rounds and signed one plan; its working is `docs/evidence/spotted-moose-plans-2026-12-20/` and its record `tools/decisions.sh spotted-moose`. It is one owner of every fixed thing (a pure function of the map, built once, fixed for the run), a rule that keeps the day's ground 8 px off every foot, and the steps below. **Which extras stay is settled** by the player's words above: the bicycle stand with and without a bicycle, the newspaper boxes, the hydrant with posts, the mailbox and the relay mailbox, and not the fire alarm, the telephone, the parking meter or the street sign; the plan does not place the four that are out.

**Told to the player** (the plan's "For the player"; nothing waits for an answer, and each is open to their overturn): hydrants, mailboxes, newspaper boxes, bicycle stands, bins, benches, flower beds, the slide and the seesaw have a body and stop her, so she slides round them; **the bin stops her too, since it is as wide as the stroller, which changes what the player was told of it before, that it is a look only**, and only the trash on the ground has none; lamps, lights, trees, the swing and the sandbox do not stop her. (In the game the swings and the sandbox do stop her: the record minty-ibis-pebbly-walrus.) (Of the trees they ask otherwise: the parks' trees get a small body at the foot and the street trees' is open until measured, inbox #2846 in gentle-sparrow, the entry striped-kestrel.) The walkers of the crowd step to the other lane at such a thing and back. Her own street and the main road have no boxes and no bins, and her street no lamp but at its crossings; the sidewalks the lessons of days 1 and 2 stand on have no boxes and no bins either. The first thing seen is a lamp at the crossings, then the lights for people on foot at the main road, then hydrants and mailboxes; the three larger street trees and the parks' things come after the streets change.

**The order is rounds, and what is built side by side.** A round is built side by side: no two steps of a round write the same file. A step that shows nothing is merged as soon as it is green.

| Round | Built side by side | She sees |
|---|---|---|
| 4 | 7a, 7b, 7c, 8, 9, 10 | nothing new |
| 5 | 11 | **hydrants and mailboxes** |
| 6 | 12, then 13, then 15; 14 beside 15 | newspaper boxes, bicycle stands, bins, the other lamps |
| after the flip | 16 and 17, then 18; what is left of 19b (the gateposts); 20 any time after 11 | larger trees, the parks, the mail truck |

Every step up to 15 is built before the flip (step G of the entry curly-marmot), on today's streets; all of it survives the flip, since every place is px from the road's edge and px from the side's end. Steps 7b and 8 sit beside steps of curly-marmot that write the same files (their items say which).

**Items,** in the plan's order, each one step (the step's number and letter are the plan's). They build on the owner of the fixed things, `CityFixtures` (`tools/decisions.sh olive-marten`), which has sited every street fixture and answers for each (`tools/decisions.sh spotted-moose-woolly-sparrow`): a step that shows a kind adds it to `FixtureKinds.laid()`. Their pictures are the files of `art/illustrated/street-fixtures/`, with each one's foot and ground point in `docs/evidence/spotted-moose-the-fixtures-as-pictures-2026-12-19/` (`tools/decisions.sh spotted-moose-azure-rabbit`):
1. [the-rule-keeps-the-days-ground-off-a-fixture.md](the-rule-keeps-the-days-ground-off-a-fixture.md) (7a).
2. [a-seal-steps-off-a-fixture.md](a-seal-steps-off-a-fixture.md) (7b).
3. [the-named-askers-ask-the-owner.md](the-named-askers-ask-the-owner.md) (7c).
4. [a-walker-changes-lane-at-a-fixtures-tile.md](a-walker-changes-lane-at-a-fixtures-tile.md) (8).
5. [a-figure-on-a-route-steps-aside-at-a-body.md](a-figure-on-a-route-steps-aside-at-a-body.md) (9).
6. [a-free-step-is-carried-round-a-body.md](a-free-step-is-carried-round-a-body.md) (10).
7. [the-first-bodies-hydrants-and-mailboxes.md](the-first-bodies-hydrants-and-mailboxes.md) (11).
8. [newspaper-boxes-and-bicycle-stands.md](newspaper-boxes-and-bicycle-stands.md) (12).
9. [the-bin-stands-nearly-empty.md](the-bin-stands-nearly-empty.md) (13).
10. [lamps-on-the-sides-and-on-the-main-road.md](lamps-on-the-sides-and-on-the-main-road.md) (15).
11. [doors-are-a-fact-of-the-map.md](doors-are-a-fact-of-the-map.md) (16).
12. [marks-are-drawn-over-crowns.md](marks-are-drawn-over-crowns.md) (17).
13. [street-trees-of-three-kinds-at-real-size.md](street-trees-of-three-kinds-at-real-size.md) (18).
14. [park-lamps-gateposts-and-bins.md](park-lamps-gateposts-and-bins.md) (19b, the gateposts).

**Two steps are other entries' items, which wait on this one's:** step 14, the bin's state follows the day, is the item of the entry spotted-stork and waits for step 13 here; step 20, the mail truck stands at a mailbox, is the item of the entry plaid-stork and waits for step 11 here. Step G, the flip, is the entry curly-marmot's.

**The band `now`** is the filer's proposal, and it has no `after:` line: the player wants to see it in the game ("let's build it for now anyway; I want to see everything we planned in game", inbox #2451 in bouncy-finch), and the steps that touch the streets' tiles name the steps of curly-marmot they wait for in their own text.

**Proposed, not asked for:** that each fixture casts the long shadow of its own shape, as a walker and a car do, and not an oval under the foot, is the orchestrating session's pick, open to the player's overturn (the plan names no shadow; the shadow pictures are installed beside the walkers'); every number of the plan (how many of each, a spot on two sides in five, the third and fourth tile, the reach of each foot) is the assistant's pick, to be judged by the player on pictures and in the game, as are which things have a body, no fixture on her street, no spot on a lesson's side, one kind of tree to a run, and every step up to 15 before the flip. That the player's words on the pictures (inbox #2445 in plush-yak, inbox #2451 in bouncy-finch) are the yes that lets them into the game is the orchestrating session's reading. The plainer alternatives the plan weighed and set aside are in its section 6.

**Depth on a lower sidewalk.** The player's words, of a thing that shut a lower sidewalk, direct quote: "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko). **Read as** (the assistant's reading): every depth here that is measured across a sidewalk counts the whole sidewalk, the strip the building's roof hides included, and a thing on a lower sidewalk is not made shallower to end at the roof's edge.
