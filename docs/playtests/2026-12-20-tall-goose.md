# Playtest tall-goose — Esc on the death screen, the world kept grey, and the water at the bulkhead

2026-12-20.
Said in the orchestrating session's chat and written as inbox #2484; the quote blocks are the player's words, in the order they were said. The player's side of the exchange follows what it answers.

## #2484

1. **The note.**

   > on the death screen when I press esc I toggle to _a different_ death screen? also, can we keep the game screen black and white after the death screen starts showing. also also the water at the bulkhead doesn't read as splashing against it -- only the white part actually goes up instead of the entirety

2. **Note** (the assistant's):

   What is built today, read in the code: Esc on a lost day's screen opens the pause screen over it (`main.gd` `_unhandled_input()`, by the recorded decision minty-lemur #785 that Esc works over a lost day's screen as over any other); only during the lost day's beat, before the screen, is Esc taken and does nothing. The world is drawn grey during that beat (the lost-day grey shader); the player reports colour comes back once the screen shows. Not yet checked: what the pause screen shows over the lost day's screen that reads as a second death screen.

3. **Context** (the assistant's):

   The player answered the assistant's message, whose first point read exactly: "Esc on the death screen: Esc opens the pause screen on top of the death screen. That's deliberate: you once asked that Esc work the same over a lost day's screen as anywhere else, so you can always get out of the game. What I haven't checked yet is why the pause screen looks like a second death screen rather than the pause. That gets looked at when this is picked up. If it reads as a fresh death screen, it should look clearly like the pause instead."

4. **The player's words.**

   > how is pause screen related to getting out of the game? you can restart from the death screen. also it has a black background which is certainly not right. anyway a pause screen at the death screen doesn't make sense to me.

5. **Read as:** (the assistant's interpretation, not the player's words)

   Esc opens no pause screen over a lost day's screen (nor over a lost escape section's outcome screen, the same screen by minty-lemur #785); restart is on the death screen itself. This replaces the recorded decision that Esc opens the pause over the lost day's screen. What Esc does there instead (nothing, as during the lost day's beat) is the assistant's reading. The black background the player saw is the pause screen's; it goes with the pause.

6. **Note** (the assistant's):

   Correction of the assistant's line quoted in the context above: the player never asked that Esc open the pause over a lost day's screen. The reason is the code's own (`main.gd` `_unhandled_input()`'s doc: somebody who has lost a day and wants out should not have to find the one screen where the key works). minty-lemur #785, which that doc cites, is the player's rule that the escape works as the ordinary game does ("there really should be no separate code for escape"), which only makes a lost escape section's screen behave like a lost day's. Nothing the player said stands against the reading above.

7. **Context** (the assistant's):

   Said after the assistant's message, which ended: "My reading, which you can overrule: Esc then simply does nothing there, as it already does in the moment just after she loses."

8. **The player's words.**

   > esc shouldn't do anything on the death screen

## #2487

1. **Context** (the assistant's):

   Said after the assistant's message about the filing of inbox #2484 (the water at the bulkhead), which read: "Today a splash rises only as high as the water is white, so the blue part has no height at all. That's why only the white crest goes up the wall. Making the whole wave rise means changing how a splash's height is worked out." The code: `assets/shaders/sea_wall_splash.gdshader` reads, for each column of the wall, the one texel of the south water's tile at the wall's foot and draws white up the wall `whiteness * reach` high; the water is drifting Voronoi cells (`south_water.gdshader`), white outlines on the blue base `#215979`, so a column whose foot texel is inside a cell gets no height.

2. **The note.**

   > why is the blue part 0? it should still extend in a voronoi region?

3. **Read as:** (the assistant's interpretation, not the player's words)

   The orchestrator's reading: what climbs the wall is the water's own pattern, each Voronoi cell that meets the wall continued up its face as a region, blue with its white outline, not only the outline's white; how high each region climbs is the builder's pick, shown to the player in a picture.
