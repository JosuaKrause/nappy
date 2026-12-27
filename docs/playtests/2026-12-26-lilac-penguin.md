# Playtest lilac-penguin — The first page passes, the trees' bodies go and the fence at the corners

2026-12-26.

Three notes, captured into the inbox by the orchestrating session from the session chat on 2026-12-26, after the player had tried the first page of the new game (#2970): inbox #2978, on that page, #2979, on the trees' bodies, and #2980, on the fence at the corners of the map. The quote blocks are the player's words; everything else is the assistant's, marked as such.

**Where they went** (the assistant's): #2978 passes gate 1 of the plan of the move to Rust (the record sandy-bunny-cozy-newt). #2979 is the entry gray-finch, and #2980 the entry frosty-newt. #2979 also answers the review item 2026-12-25-striped-kestrel (walk round the parks' trees): a trunk's body gets in the way.

## #2978

1. **The note.**

   > I put starttimes logs and figures in the dropbox

2. **The player's words.**

   > looks good

3. **Context** (the assistant's):

   Said to the orchestrating session on 2026-12-26, a few minutes apart, after the first page of the new game (/rc/next/, build v0.29.3-725-g66f4880, #2970) went live and the session had asked whether walking feels like in the old game, whether it runs smoothly and whether anything looks different. The three files the page saved on the player's phone say: nothing from the cache, the city stands and she can walk after 2.98 s, 3.8 MB loaded; about 342 s of walking, 69 pictures a second, 2 pictures over 50 ms, the longest 775 ms, 0.89 ms of work a picture. The old page on the same phone the same day, from the cache: she can walk after 18.2 and 16.0 s.

4. **Read as:** (the assistant's interpretation, not the player's words)

   The first page passes gate 1 of the plan of the move to Rust (sandy-bunny): the start takes less than a quarter of the old wait, and walking and looks are fine. The next parts may be written.

## #2979

1. **The note.**

   > so for later. a few things I noticed. let's remove the tree bounding boxes again. we removed them before because they get in the way. this time with the new tree design it looked weird to go through them but gameplay wins and we can't put the bounding box there. when we look into this we need to think about how we can solve the graphic thing.

2. **Context** (the assistant's):

   Said in the session chat on 2026-12-26, late in the evening, about half an hour after trying the first page of the new game (#2970), and marked by the player as for later. Trees had no body after PLAYTEST-58 ("trees shouldn't have a hitbox at all"); on 2026-12-25 the player asked for "maybe ... a small collision" "at the base" for the new trees (gentle-sparrow), which was built for the parks' trees alone, a body at the trunk (the record striped-kestrel), and is in both games.

3. **Read as:** (the assistant's interpretation, not the player's words)

   The body at the trunk of the parks' trees goes again, for her and for whoever else it stops, and no other tree gets one; it overturns what striped-kestrel records. What looked wrong without it, that she walks through a trunk drawn from its model, is a question of the picture and is solved there, never by a body. The work is for the game in Rust, since the old one stands still in how it plays.

   To find out when it is picked up: how the picture shows her passing a trunk (for example in front of it or behind it by where her feet are, or the trunk thinning while she is in it), tried as pictures for the player to choose from; and what else rests on the bodies (the routes through a park, the crowd, the pursuers, the recordings of the old game, which has them).

## #2980

1. **The note.**

   > next, the corners of the map look odd. the fence you used basically shows only the top bent segment. that doesn't make sense when it joins with the boardwalk fence in the south E/W corners

2. **Context** (the assistant's):

   Said in the same message as the note on the trees, after trying the first page of the new game (#2970), and marked by the player as for later ("so for later. a few things I noticed"). Both games draw the city's edge from the same pictures.

3. **Read as:** (the assistant's interpretation, not the player's words)

   At the corners of the map the fence along the city's edge shows only its top, bent piece, so it looks cut off, and in the southeast and southwest corners, where it meets the fence of the boardwalk at the water, the two do not join in a way that makes sense. Wanted: a corner that shows the fence whole, posts and all, and a join with the boardwalk's fence that could be built like that. It is looked at in pictures of all four corners before anything is drawn anew.
