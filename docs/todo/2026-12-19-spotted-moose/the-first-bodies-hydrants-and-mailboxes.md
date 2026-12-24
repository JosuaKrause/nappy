# The first bodies: hydrants with posts, mailboxes and relay mailboxes

**Step 11 of the plan** (sections 1.2, 3.1 and 3.2). **She sees:** hydrants with their posts, mailboxes and relay mailboxes (the box with no slot) at the curb, and the crowd's walkers stepping round them. They stop her: each has a body, so she slides round it.

**The player's words:** "we can also do mailbox, hydrants, etc." (inbox #2445 in plush-yak); "fire hydrant with separators, mailboxes, mail distribution boxes I like" (inbox #2451 in bouncy-finch); "let's build it for now anyway; I want to see everything we planned in game" (inbox #2451 in bouncy-finch).

**What it is:** `fixture_kinds.gd` marks the three kinds as laid (hydrant with posts, 50 by 10, one long body, 50 a city, alone in a spot of two tiles; mailbox, 15 by 10, 25 a city, one at least in each field of 4 by 4 blocks; relay mailbox, 15 by 9, 12 a city, 9 to 11 where there is no room for more, never within two blocks of a mailbox or of another relay mailbox) and `fixture_sprite.gd` carries their physics bodies. The numbers are start values the player judges on pictures: four blocks from above with the plan's numbers, with half and with twice, before this step is merged. None stands on her street, the main road, a pedestrian street, an alley, a passage, a street with one sidewalk, a side with trees or a side a lesson of days 1 and 2 stands on.

**Files:** `fixture_kinds.gd`, `fixture_sprite.gd`. **Waits for:** steps 7a, 7b, 7c, 8, 9 and 10. **crowd-traffic**, **city**, **events**, **godot**, **verify** and **writing-tests** govern the files.

**Checks:** the walk of the run kept as a probe (the run's own, without its two bend modes), over two days' crowds: on her two careless lines, 32 and 36 px from the road, together at most 14 contacts in 626 s a line, and on all four lines together at most 48 (start values); streets running across and a body two tiles long read for the first time and written down; the strip of 28 px past every body, with the day's bodies of that side standing; the crowd's floor and contacts (`tests/crowd_rig.gd`) beside main; the frame's time on the long walk, read as **verify** says, with the build's own spread. Shown: a clip of the walkers' step to the other lane on a street running up and one running across, and of a hydrant she slides off in a chase.

## What the player said of it

- 2026-12-19: "note, most of the fire hydrants that you included are broken, I think" (inbox #2401 in rosy-walrus), of the photos. Met in the model: whole ones, and some with a cap missing.
- 2026-12-19: "we need to be careful about placing them. we can also do mailbox, hydrants, etc." (inbox #2445 in plush-yak). Open until they stand.
- 2026-12-19: "bike rack, bike rack with bike, news boxes, fire hydrant with separators, mailboxes, mail distribution boxes I like." (inbox #2451 in bouncy-finch). An approval of the models.
- 2026-12-22: "Map of the street things -- cool" (inbox #2657 in silky-bison). An approval of where they stand.

**Rules of theirs that hold for it:**

- Of sizes, which come from people: "let's focus on the size first. take a few example placements and try out different sizes with people comparisons" (inbox #2336 in amber-lemur).
- Of every model: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten); "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron). It goes in once it is built, reviewed and green, with no yes waited for (inbox #2785 in velvet-sparrow), and is shown beside new models alone: "why do you keep adding small things?" (inbox #2752 in calm-gecko).
