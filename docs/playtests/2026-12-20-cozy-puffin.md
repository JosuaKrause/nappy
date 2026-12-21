# Playtest cozy-puffin — The biker, and everything placed ahead of her, is placed where its way to her is open

2026-12-20. Said in the orchestrating session's chat, captured as inbox #2481 and #2483; the quote blocks are the player's words, in the order they were said within each note. The agent's side of each exchange (the summary, the read-back and the filing message the player answered) is under each answer.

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

7. **The assistant's comment:**

   Filed in #2482. From here on the playtest file is the record; a later thought is a new note.

## #2483

1. **Context** (the assistant's):

   The player answered this message of the assistant's, about the filing of inbox #2481 (the biker placed only where his way to her is open, his street and sidewalk chosen when the badge goes up), which read exactly: "Your note on the biker is now in the queue (#2482), waiting for a check that it matches your words. It's set to be built once the new streets are live. A correction to what I told you earlier: the loose dog gets no warning badge, it just appears. So of your two changes, only one reaches the dog: it too will be placed only where its way to her is open. The other change, keeping the spot that was chosen when the badge appeared, is for the biker alone." Earlier the assistant had told the player: "The loose dog is placed the same way, so the same fix covers it."

2. **The note.**

   > there are two loose dogs. one with badge and one without, no?

3. **Read as:** (the assistant's interpretation, not the player's words)

   Two dogs come at her from ahead: the loose dog (no badge, created out of sight down her line) and the charging dog (sent by the director from off screen after a half-second badge, then chasing). The note #2481's words, "when placing something ahead of the player it should take possible paths into account", cover every row placed ahead of her, so both halves reach the charging dog and every badged row placed ahead, and the open-way half reaches every row placed ahead.

## Routing

1. **#2481 and #2483** -> [misty-koala, everything placed ahead of her is placed where its way to her is open, and the biker's place is chosen at the warning](../todo/2026-12-20-misty-koala/README.md), band `now` as notes from playing, behind the new streets.
