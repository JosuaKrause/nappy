# busy-goose-frosty-kestrel — Something moves behind some windows of the houses · 2026-12-23

The player accepted all six movers of the clip, and said "all the other ones can just keep looping" and "the light flip we can randomly let it happen" (inbox #2687 in azure-sparrow; the clip's record is `tools/decisions.sh busy-goose`).

**Built.** `WindowDeal` picks, after the rooms are dealt, some of them for a television's light, a pot, a shadow on the shower's curtain, a cat, curtains at an open sash, or a light that goes on and off. `RoomRunner` runs those in view, one node each over the front, and asks the house every frame what is seen there. `docs/CITY.md`, "What moves behind the windows", says how it works.

**Decided here, open to overturning:**
- **Nothing moves behind a ground floor's bars, a fire escape's landing or a tall window.** Each needs every frame again from its own model.
- **The television is in the one home that has it, the cat and the curtains in the other**, whose rooms have them; the pot and the shower are rendered for both homes, since with one home's alone most streets had nothing.
- **A room where something moves is lit all day.** One window in eight is lit in full day, so nearly nothing would move before dusk.
- **Each kind once in a house at most, and the kinds of a first bay are not those of a last one.** So two of a kind are never beside each other, without a house knowing its neighbor. The share of the light's rooms is a half.
- **The light changes a room of its own, never one with a loop**, and lays the glass of the window's other picture over it. When dusk turns that light on, it is on, and changes anew from there.
- **Its time stands still behind the title**, where the city's own clock runs on.
- **The page is the city's own** (`moving_rooms`): 81 small pictures, 110 kB on the graphics card, taken while the boot loads and given back with the city, where every other page of a day is held for the process.

**Measured.** With one mover a house, at most, most places had none. With the rule above, of 630 places in 45 cities (14 of the developer's spawn targets each) 139 have a room that moves in view, 22 have two or more, and the fullest has four. That is fewer than the two to four a full screen of houses the entry had in mind; many of those places are parks and squares, with few fronts.

**Cost, in the game** at a street with four windows in view (`--seed 4 --day 2 --spawn arterial --frame-record --after 20`, twice in turn with nothing let move, medians, the machine at a load of 11): 97 and 98 draw calls in a frame beside 95, and a frame of 24.9 ms both times beside 25.6 and 25.1, so the time is lost in the noise.

**Rejected:** houses taking turns along a row, each with three of the kinds: it took half the rooms away. Dealing more kitchens with a stove or bathrooms with a tub so that more moves: it would change the rooms the player has accepted.
