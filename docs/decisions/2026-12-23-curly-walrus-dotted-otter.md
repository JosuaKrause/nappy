# curly-walrus — The roadblocks, and the checkpoint's booths and boom, are drawn from their models · 2026-12-24

**What was built.** One kit of what the police and the army put across a street (`BarrierKit`), rendered from models at 25 px to a
metre: the pieces of a roadblock (`RoadblockPieces` lays them over the ground its body closes), a checkpoint's booth on each of the
four sidewalks with its door shut and open, and the boom in six pictures. Every body, warning, noise and place stays what it was.
The drawings they replace are in `docs/evidence/archive/rejected-graphics/the-roadblocks-and-the-checkpoint-2026-12-24/`.

**Of the player's words, what decided the look** (direct quotes):

- "there are two kinds of roadblocks. one that is open and one that is closing the street" (inbox #1491 in silky-lemur). The sign
  stands on the closing kind alone. Rejected: one road piece for both, which had the open one say ROAD CLOSED beside a sidewalk she is
  meant to take.
- "A, straight but put the sign behind the barrier. sign angle is okay" (inbox #2763 in spry-hedgehog), said of a closed street's
  barricades. That it holds for a roadblock is a reading. On a street running across people come from both sides, so there is a sign
  on either side, each turned to whoever comes along its own side: "in the horizontal view the signs face the wrong direction",
  "nobody from that side would be able to read their side's sign" (inbox #2806). Tried and turned down by those words: each sign turned
  to whoever comes from beyond the row, who would read it behind the barrier.
- "policemen get switched to guardman on day 9." (inbox #591 in olive-hedgehog), said of the pursuer on foot. The man at a
  roadblock is read from the same rule (`EventSurroundings.guards_walk_the_city()`).
- "We should us "gatehouse" instead of "hut"." (inbox #436 in minty-hedgehog). Her thought now says "I can walk through the
  gatehouse."; the names in the code stay.
- "also the guards are on top of the barrier?" (PLAYTEST-135). The men stand where they stood: 23 px to either side of a row on a
  street running across, 32 behind and 46 before one on a street running up. The pictures make room for them: the army's wire on the
  ground has a gap wherever a man may stand beside a row that lies down the screen, and the sign stands to his right behind a row,
  and farther up the road beside one. Rejected: the men 46 px out, clear of a wire with no gap, and 30 px beside the sign. It cost her
  up to a fifth of a second of the time in which she can still turn and run.

**She gets away from him as before, walk for walk, measured beside main.** Both kinds of roadblock, both kinds of street, both sides,
coming straight at him or 30 to 110 px beside the middle, walking or running in, turning round at every sixtieth of a second into his
warning and walking or running away: the last turn that still gets her away is the same tick in all 288 cases. Straight before
him on a street running across, that is 1.53 s into the warning for who walked up to him and 1.47 s for who ran, at her pace of #2615 (coral-rabbit). How far off he sees her (224 px) and how long he warns (1.78 s) are the same.

**Nothing of a row is drawn over a man who stands in front of it**, counted in every form of it (`tests/test_roadblock_men.gd`; the table is in the
evidence's README). Three places had been found by eye, one after the other: the army's sign over the boots of the men on the upper
sidewalk at a wall between two districts, and a strand of its wire over the men beside two of its rows. So a row that lies down
the screen is cut at its men's feet too, and what is behind them is drawn behind them; the army's sign stands 8 px lower on the
street. Rejected: the wire ended a loop earlier, which clears
only the places that are known; and a road's piece of its own for the wall, since one sign fits both.

**He leaves at main's new speed**: 175.5 px a second, the policeman with as many steps a second as the guard (`ModelledFigure.JOG_CYCLE`). As with
everybody who chases her, a foot slides forward by a quarter of the way while it is down, which coral-rabbit chose for the
quickness of the steps.

**The rest beside main**: 30 cities by 14 days place and shut the same, plan for plan; the route rig on day 12 of seeds 3 and 21 sticks at the
same door at the same moment (woolly-ibis); a roadblock's drawn frame costs no more; the pages take 4.8 MB more memory.

**No poster she can tear down is hidden** by the higher booth or a row: in 10 cities on days 9, 12 and 14, with 702 booths, a booth covers
at most 16 of 100 of any place for a sheet that she can reach, and a roadblock 4. Three places of 8,607 are more than half covered, and
there the body keeps her from the wall, as on main.

**The checkpoint's guard stands on the boards laid for him**: beside the booth on a street running across, 22 px from its middle, where the
boom's cabinet does not cover him, and 15 px before its front on one running up. At 22 the people of the crossing street walked
through him where the booth stands at a corner. Which guard raises his hand is chosen by whose raised hand she sees whole; walking straight
across under the boom she sees the far one's on both kinds of street, as before.

**Found and corrected on the way:**

- The escape begun by its flag or the page's address stood the police's barriers and policemen, since the run it finds is on its first
  day. Whose roadblocks stand and who stands at them follow from the walk she is on (`EventSurroundings.on_the_walk_of()`).
- A higher booth counted as met from farther off, since the box that says so was read from the picture. The three have sizes of
  their own for it (`EventPictures.BARRIER_STANDS_AS`, `BOOTH_STANDS_AS`, `BOOM_STANDS_AS`), the old drawings'.
- The lamps of the booth and the boom were painted lit and shone in the blackout. Each has a picture with its lamps out, switched with
  the street lamps (`EventManager.switch_power()`).

**Picks of the builder and the orchestrating session, open to overturn:** the day the barriers change hands (13); the boom's hinge on
the upper curb of a street running across, since an arm raised at the lower one lies over the road it has opened; the booth's height;
no sign at all on the open roadblock; no steps of a roadblock being set up, since none is set up in her view; the policeman's jog of
8 pictures, as many as the guard's.

**What is not done:** the small motion of the men at their posts (jolly-penguin); the police's barriers in concrete, the army's
barriers and the boom's stop sign (teal-egret).

## What the player asked of it

**Not met:** "all of them should have some motion or animation. even if it's just a blink or something. it looks weird if there is no motion at all" (inbox #2418 in speckled-marmot), said of whoever stands in one place. The men at a roadblock and at a booth stand perfectly still. It stays open in the entry jolly-penguin.

**Seen by the player on 2026-12-25 (inbox #2800 in brisk-alpaca)**, of the pictures on the page; these models go in as the first version:

- of the guard who comes out of the booth: "lgtm".
- of the booths, beside their photos of real ones: "Don't use the guardhouses from my photos. I think yours looked better." · "Maybe get some inspiration but I prefer yours over the real one": the booths stay. No detail of the real ones is tried on them here.
- **Open**, in the entry teal-egret, built on another branch: "those look like plastic barriers (like for construction). I will get a photo for proper concrete police barriers" and, with the photos, "Various police barriers for different purposes. Metal for protesters. Wooden for casual pedestrian streets. Concrete for actual blocking. The dragon one shows the shape most clearly but the nypd one is the more standard design. Also there is a boom closed and open": the police's barriers in concrete. The metal and the wooden ones are not part of it.
- **Open**, in teal-egret: "this doesn't read right. Maybe it's the perspective. Maybe it's the barbed wire", of the army's barriers.
- **Open**, of the army's barriers, said later with more photos (inbox #2806): "I added two new photos regarding army barrier. But also just a fence with barbed wire at the top would work. But your barbed wires just don't look right. Maybe I can find a photo" · "I added more photos of fences. I think the one with concrete plus wired fence plus barbed wire looks best.": none of that is in these models.
- **Open**, in teal-egret: "how does the stop sign not move with the boom? I've never seen one where it stays level": the sign turns with the boom.

**The roadblocks**

- "there are two kinds of roadblocks. one that is open and one that is closing the street" (inbox #1491 in silky-lemur), "even if she can technically walk through it everything about it tells the player to not do that." (inbox #1179 in gray-dolphin): only the one that shuts its street has the sign; the open one ends at the curb and nothing of it stands on the free sidewalk. Pictures Two kinds A to D, `test_roadblock_pieces`.
- "A, straight but put the sign behind the barrier. sign angle is okay" (inbox #2763 in spry-hedgehog), said of a closed street's barricades: behind the row on a street running up; on one running across one on either side, each turned to whoever comes along its own side (inbox #2806). That it holds for roadblocks too is a reading. Pictures Two kinds A to D.
- "the barrier itself also doesn't read as a continuous element." (PLAYTEST-55), "vertical barriers look wrong (just sideways textures stacked on top of each other) also barriers in horizontal alleys use the wrong orientation" (PLAYTEST-64), "the barrier is still the sideway view for each segment in vertical" (PLAYTEST-135), "the only barrier that is consistently correct is the full street closure" (PLAYTEST-19): each way a street runs has pieces of its own, end to end. Two kinds A and B, `test_barrier_kit`.
- "all good, only the barrier doesn't actually reach the full width/height is that intentional?" · "close the street fully" (PLAYTEST-135): the row covers its body from wall to wall, `test_roadblock_pieces`.
- "okay let's use the one sidewalk has to be open and match the roadblocks size to one sidewalk + road" (inbox #1465 in spry-plover), "one sidewalk must be open if they're en-route." (inbox #747 in woolly-penguin): the bodies are the ones on main.
- "roofs also should be drawn over objects. the barrier looks on top of the roof in those pictures." (PLAYTEST-57): the row goes on under the lower house's roof. Two kinds B and D.
- "also the guards are on top of the barrier?" (PLAYTEST-135): they stand clear of the row, and the army's wire leaves them a place. Two kinds A to D, `test_barrier_kit`.
- "have one guard on each side?" · "maybe four? one on each sidewalk. would that cover everything?" · "one guard in alleys on each end" (PLAYTEST-135): unchanged from main.
- "the guard needs to be at the barrier from the beginning, standing." (PLAYTEST-94), "the guard pursuer makes his barrier jump up and down and then dissappear" (inbox #601 in azure-koala): he is posted from the start, and the row stands still when he leaves. Clip Guard leaves A, `test_barrier_stays`.
- "two roadblocks are right next to each other and the second guard is invisible (hidden) until it already charges" (inbox #771 in minty-lemur): the new sign hid the man behind a closing roadblock, so it stands beside him. Two kinds A, and `test_roadblock_men` holds that nothing is drawn over him.
- "guards should lift their hand in warning." (inbox #748 in woolly-penguin): he does, from as far off and for as long as on main. Clip Guard leaves A.
- "if you place it in the middle of the street it is blocking." · "The gaps are at either end not contiguous so they don't read as opening." (inbox #1182 in gray-dolphin): the shut kind reaches from wall to wall, and the open one leaves a whole sidewalk at one end. The bodies are the ones on main. Two kinds A to D.
- "a blocked off alley must not have a chalk mark." (PLAYTEST-57): where marks and roadblocks go is unchanged, and no alley tile of ten cities lies behind a booth (the review's count).
- "why does the column leave a roadblock behind?" · "yes remove them" (inbox #1183 in gentle-owl): it leaves none, on main and here.
- "right now the barrier guard in escape has a radius so short that it is impossible to bait him." · "No cost at all, ever" · "Days too" (inbox #788 in minty-lemur): his radius, his warning and the last moment she can turn and run are main's, and the row costs nothing. Measured walk by walk.
- "the challenge is the guard not the concrete" (inbox #788 in minty-lemur), "there shouldn't be any barricades on the main road ever." (inbox #1186 in gentle-owl), "road blocks next to parks are pointless" (PLAYTEST-11): what a roadblock costs and where one stands are unchanged.
- "policemen get switched to guardman on day 9." (inbox #591 in olive-hedgehog): the men at a roadblock follow it. The barriers change on day 13, so from day 9 to 12 guardsmen stand at the police's barriers. That is a pick, asked in the review item.
- "policeman looks good" (inbox #591 in olive-hedgehog), "Guard looks good." (inbox #2239 in velvet-ferret): the same two models. The policeman's run off his post is new. Clip Policeman leaves B.

**The checkpoint**

- "at checkpoints cars should slow down halt then the bar should lift then the car drives through then it closes again" (PLAYTEST-55): the same, the arm in six pictures. Clips Boom with a car A and B, `test_boom_look`.
- "the gate for the cars is too high up. it needs to be further down" (PLAYTEST-57): the arm lies level with the booths' fronts. Clip Boom with a car A.
- "the checkpoint house disappears." (PLAYTEST-57), "both the guard and the player should disappear during the inspection" (PLAYTEST-55): the guard goes in with her and the booth stays. Unchanged, `test_checkpoints`.
- "the camera makes a huge jump from somewhere to the checkpoint." (PLAYTEST-57), "I should directly spawn at the new location" (PLAYTEST-116): how she goes in and comes out is unchanged.
- "when the player approaches the boom gate the guard should raise the hand (warning radius is around the boom gate not the guard) and when the player actually goes under it should immediately start charging" (inbox #764 in minty-lemur): the times are unchanged, and the booth's door opens for him. Clip Door A.
- "Boom shouldn't inspect her. It should block her." · "I didn't say it should stay solid when it's open" · "The guards should start pursuing her in that case" · "Or guards that pursue her should spawn at the huts" · "One guard is enough" (2026-09-24, the record M100, the boom never inspects her): lowered it blocks her, raised it does not, and the two pictures are told apart by the arm lying across the road or standing up. One guard comes out of a booth. Clips Boom with a car A and Door A, `test_checkpoints`, `test_boom_look`.
- "also cars go through the barriers and checkpoints" (PLAYTEST-55): cars turn round at a roadblock and stop at the boom, as on main. Clips Boom with a car A and B.
- "the barriers are oddly placed. why would they be in front of a checkpoint?" (PLAYTEST-55), "if a quadrant line goes through there it must become a guardhouse" · "traffic on the main road always needs to be able to go from the tunnel to the bridge unhindered" (inbox #1186 in gentle-owl): what stands where is the same as on main in 30 cities by 14 days, and on the main road the arm stays up.
- "walkers walk through checkpoints..." · "Held at the hut like her" · "a small fraction can do that" · "others can turn back" (PLAYTEST-58): people are held, go through or turn back as on main.
- "We should us "gatehouse" instead of "hut"." (inbox #436 in minty-hedgehog): her thought says "I can walk through the gatehouse."; no other text says hut.

**Both**

- "this does not read as shadow." (inbox #423 in minty-hedgehog), "The ellipse ones don't work well." (inbox #700 in velvet-marten): every piece, booth and step of the boom has its own long shadow.
- "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten), "don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron): all of it is rendered from models. The badges at the screen's edge stay drawn signs.
- "it doesn't work without 32. with 8 it just doesn't look good" (inbox #2552 in fluffy-koala), said of walking: the men's walks have 32 pictures. The policeman's run off his post has 8, as the guard's has; asked in the review item.
- "why is it the small cars?" · "why do you keep adding small things?" (inbox #2752 in calm-gecko): only real-size cars stand in these pictures.
- "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow): it is in the game, and what is not answered is asked in the review item.
