# A house has one shower at most

**What the player gets:** no house in which two people shower with the same shadow.

**The words it rests on:** the entry's quote (inbox #3091 in amber-hedgehog).

**How it is dealt today**, read from the code; how many houses show two is not counted:

- A house is dealt its rooms once, as it is put up (`game/crates/houses/src/house.rs`), by `game/crates/city-dressing/src/windows.rs`. Then some
  of the rooms are let move (`let_rooms_move()`): about one for every five windows (`WINDOWS_TO_A_ROOM` in
  `game/crates/rows/src/room_moves.rs`), floor by floor.
- On each floor the kind the house has fewest of so far is taken (`let_one_move()`), among the rooms that floor has. So a second shower comes where the
  floor has nothing rarer to offer, which a high or a wide house, with more rooms that move, meets sooner.
- **Two of a kind are kept apart only where they touch:** never beside or over each other, nor side by side across the wall to the next house
  (`is_alone_in()`). Nothing counts the showers of a house.
- A bathroom that does not move shows no shadow (`window_rooms.rs` has what each room shows). Only one picked to move
  becomes the one where somebody showers.

**Proposed, not asked for:** where the house already has its shower, that kind is not offered again, and the floor's next kind or the
next floor takes the turn, as it does today where a room cannot move. The house stays the same every day.

**Open:** what *a building* is where houses stand wall to wall. **Read as:** one house, as the game counts it. Two
houses side by side may then each have a shower, on different floors, as today; if a row of them reads as one building to the player, the
rule has to look at the neighbors too.

**It covers:** a check over many houses of every size that none has two; `docs/CITY.md`, "What moves behind the windows".

**What is judged:** a walk along high houses, by the player.
