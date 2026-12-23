priority: now

# silky-badger — The rooms behind the windows have several looks, and kitchens and bathrooms stand over each other · filed 2026-12-22

**The player's words** (the playtest file is `docs/playtests/2026-12-22-merry-alpaca.md`). After
their yes to the variety of the windows and their word that cooling machines are likely to stand on
the same line (the apartments over each other, in one column of windows), direct quote: "To a lesser
extent that goes for room type"; then "Actually kitchen and bathrooms would be stronger since they
need water access which is defining the line. Bedrooms and living rooms and offices would be
weaker"; and, told that there is a living room, a study and a kitchen so far, that a bathroom with
frosted glass gets drawn and that there is no bedroom of its own, "What would be needed in that case
would be variation for each type as well (and maybe some animation sometimes, too?)"
(inbox #2619 in merry-alpaca).

**Read as:**
- The room behind a window tends to be of the same kind floor over floor in one column of windows:
  kitchens and bathrooms strongly, since the water pipes run up the line; bedrooms, living rooms and
  offices more weakly.
- The kinds of room are the ones they name: kitchens, bathrooms, bedrooms, living rooms and
  offices.
- Each kind of room has several looks, so that three kitchens over each other are not the same
  picture.
- "maybe some animation sometimes": the entry busy-goose's (now and then something moves behind a
  window), and no part of this one.
(The assistant's reading, not the player's words.)

**Their word on the first rooms** (the playtest file is `docs/playtests/2026-12-22-sunny-walrus.md`). Of a clip of
a house front of three floors and six windows a floor, in which four things move, asked "Do the four
little movements stay?" (a television, curtains, a light that goes on, a cat's tail); its top row
from the left was a bedroom whose curtains sway in a closed window, a kitchen with pans hung behind
the glass over half curtains and a bathroom with ribbed or patterned glass, and its second row began
with a living room whose lit television screen faces the street; direct quote: "Rooms, moving -- from
top left horizontal row by row: 1) the window is closed? why are the curtains moving in the wind?
2) is that a kitchen supply store? why are the pans on display? model the kitchen properly inside.
what we see we see what we don't we don't. 3) not sure what this column is? bath? same as with
kitchen -- model first. don't put things just so they can be seen. second row 1) tv is in front of
the window? who can see the screen? what we would see is more the indirect light of the tv... try all
again with the model a proper room first approach" (inbox #2633 in sunny-walrus).

**Read as:**
- No yes for the rooms or the movements as they are: all of them are made again. The light that goes
  on and the cat's tail are not named, and "try all again" takes them with the rest.
- Each room is modelled first as a real room, with its walls, its depth and its furniture where it
  would stand in life, and the window is what one happens to see of it from the street. Nothing is
  put behind a window so that it can be seen.
- Curtains move only where a window stands open. A television is seen as the light it throws on wall
  and ceiling, not as a screen.
- They could not tell what the third column is (they guess a bathroom): it too is modelled first as a
  real room, as the kitchen is, and nothing is put there just so that it can be seen.
(The assistant's reading, not the player's words.)

**Their word on the four rooms modelled whole:** "the apartment models look good we can place the window in different
locations to show different details -- that way we don't have to model multiple apartments -- can also be a different wall
eg for the kitchen or bath" (inbox #2656 in silky-bison). They are built so.

**Their yes to the rooms** (the playtest file is `docs/playtests/2026-12-22-fluffy-chipmunk.md`), of
the pictures of the four rooms modelled whole, direct quote: "rooms look good now" (inbox #2679 in
fluffy-chipmunk). Read as: the rooms of pull request #2629 are accepted as drawn. What moves in them
is the entry busy-goose's.

**Context.** The rooms are pictures of the new house fronts, and `WindowRooms` (`src/city/window_rooms.gd`) is the
table of the kinds, their looks and how strongly each keeps to its column of windows (the record:
`tools/decisions.sh silky-badger`). No house of the game reads it, and nothing moves in a window. The houses are the
entry sandy-penguin's (the city drawn and modelled at people's scale), whose step N puts the new fronts on them.

**Items.**
1. [the-houses-deal-their-windows-from-the-rooms.md](the-houses-deal-their-windows-from-the-rooms.md).

**The band `now`** is the filer's proposal; the player named none.

**Proposed, not asked for:** an entry of its own; how strongly a kind stands in a column written as data the houses'
laying reads, kitchens and bathrooms 0.8 and the others 0.5 or less; a window keeping its room when its light goes,
with the power out too. The plainer alternative is every window dealt its room alone.
