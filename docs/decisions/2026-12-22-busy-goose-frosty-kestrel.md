# busy-goose-frosty-kestrel — Something moves behind some windows of the houses · 2026-12-23

The player accepted all six movers of the clip, and said "all the other ones can just keep looping" and "the light flip we can randomly let it happen" (inbox #2687 in azure-sparrow; the clip's record is `tools/decisions.sh busy-goose`).

**Built.** `WindowDeal` picks, after the rooms are dealt, some of them for a television's light, a pot, a shadow on the shower's curtain, a cat, curtains at an open sash, or a light that goes on and off. `RoomRunner` runs those in view, one node each over the front, and asks the house every frame what is seen there. `docs/CITY.md`, "What moves behind the windows", says how it works. `--daylight SHARE` starts a day with that share of its light left, so that dusk can be looked at at once.

**Decided here, open to overturning:**
- **One room with a loop to five windows of a house, floor by floor**, so that a street of houses shows two to four at once, and never two of a kind beside or over each other, two houses wall to wall included. Which kind is dealt is the one the house has least of.
- **A room picked to move may be another of its kind**: a kitchen becomes the one with the stove, a bathroom the one where somebody showers, a living room the one with its television on. How many kitchens, bathrooms, living rooms and bedrooms there are stays as it was. So a house may show other windows than in the pictures the player accepted in #2638; what they accepted there is the rooms and their variety.
- **At most six rooms run at once**, those on the screen first. The others stand as the front has them.
- **On the ground floor it moves behind the bars, and in both homes of a floor**, each with frames of its own, 198 pictures in all. **Nothing moves behind a fire escape's landing or in a tall window**, which would need every frame again for few windows. **Nor in the ground floor's window under a landing**: the landing's shade lies on the top rows of its glass, and a moving picture, drawn over the whole front, would take it off and put it back. What a floor cannot take moves on another. The cat is in the one home that has it.
- **A room where something loops is lit all day.** One window in eight is lit in full day, so nearly nothing would move before dusk.
- **The light changes a room of its own, never one with a loop**, in half the houses, and lays the glass of the window's other picture over it. When dusk turns that light on, it is on, and changes anew from there.
- **The time of it all begins at another moment in each city.** The houses round her home are the same in every run, and with one beginning their light went on in the same second each time.
- **Its time stands still behind the title**, where the city's own clock runs on.
- **The page is the city's own** (`moving_rooms`), taken while the boot loads and given back with the city, where every other page of a day is held for the process.

**Measured** (`tests/probes/busy_goose_moving_rooms_in_view.gd`): of 2346 places on the sidewalks of six cities with at least eight windows of houses in view, 78 in 100 have two to four rooms with a loop in view, 14 one, 7 none and 1 more; where twelve windows or more are in view, 86 in 100 have two to four. Counted by windows, of which a television has two, it is 72 in 100.

**Cost, in the game** at a street with five such rooms in view (`--seed 35 --day 2 --spawn arterial --daylight 0.05 --frame-record --after 20`, twice in turn with nothing running, medians, the machine at a load of 12): 93 draw calls in a frame beside 90, and a frame of 19.2 and 21.6 ms beside 28.0 and 22.0, so the time is lost in the noise. The movers' page takes 336 kB on the graphics card, and the windows they need add about 0.4 MB to the houses' page.

**Rejected:** leaving the shaded rows out of each moving picture under a landing, which keeps those windows but leaves a still strip over a flickering glass, and over a light that changed. Each kind once in a house at most, and other kinds in its first bay than in its last, so that no house needs to know its neighbor: it left most streets with one such room or none. Upper floors alone: 63 places in 100 had two to four. Houses taking turns along a row, each with three of the kinds: it took half the rooms away.
