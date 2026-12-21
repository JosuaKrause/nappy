# Playtest cozy-puffin — The biker is placed where his way to her is open

2026-12-20. Said in the orchestrating session's chat, captured as inbox #2481; the quote blocks are the player's words, in the order they were said. The agent's side of the two exchanges (the summary and the reading the player answered) is under each answer.

## #2481

1. **The note.**

   > one thing I noticed earlier, the biker was turning around at a blockage. this is good in principle but the biker shouldn't get placed that way to begin with. when placing something ahead of the player it should take possible paths into account. (the areas behind) blocked off streets should not be considered for placement. also, the placement of the biker should happen exactly when showing the warning (how long does the warning show again?) the general location / direction should be locked in and after the warning disappears the biker should spawn immediately

2. **Note** (the assistant's):

   What is built today: the biker (the row `cyclist`) is warned for `Tuning.WARNING_ALONE_MAX`, 1.0 s, by the screen-edge badge alone, with nothing in the world. The direction is fixed when the badge goes up, but the place is found only when the badge ends: just out of sight from where she is then, on the nearest sidewalk or square down that direction, moved up to a street's width sideways or two streets' widths further (`PendingWarning.down_her_line()`). Nothing in that search asks whether his way to her is open, so it can pick a sidewalk past a closed-off street, and he turns round at the closure. He is created the moment the badge ends.

3. **Context** (the assistant's):

   The player answered, line by line, the assistant's summary of what the note asks for, which read exactly: "So your note asks for two changes: - He's only placed where his way to her is open, with nothing beyond a closed street considered. - His spot is fixed when the badge appears, not when it ends." The player's own lines quote each bullet and answer after "--".

4. **The player's words.**

   > He's only placed where his way to her is open, with nothing beyond a closed street considered. -- yes please
   >
   > His spot is fixed when the badge appears, not when it ends. -- not sure what you mean

5. **Context** (the assistant's):

   The player answered the assistant's reading, which read: "You said the general location and direction should be locked in when the warning shows. I read that as: the game picks his street and sidewalk when the badge appears, checking then that his way to her is open. When the badge ends, the only thing left to settle is how far along that sidewalk he starts. That keeps him appearing just out of sight: if his exact spot were fixed a second early, she could walk close enough to see him pop into existence."

6. **The player's words.**

   > yes the placement shouldn't jump around because she chose a different direction (in a way the warning pushes her to go into a different direction)

## Routing

1. **#2481** -> [misty-koala, the biker is placed where his way to her is open, chosen at the warning](../todo/2026-12-20-misty-koala/README.md), band `now` as a note from playing, behind the new streets.
