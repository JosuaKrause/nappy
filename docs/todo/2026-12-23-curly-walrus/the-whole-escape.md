# The whole escape

**Step 11 of the order, a step of its own at the player's word**: "I think you forgot the whole escape in your list of things to model" (inbox #2736 in amber-marten).

**In the escape:** the hallways, the stairwells and the fire on the stairs (the record curly-walrus-sunny-ferret). **Modelled, and not in the escape yet:** the basement (pull request #2780), the lobby (seen through her street door), and of the street outside the craters, the barricade and the collapsed house (pull request #2781). The gunmen of day 13 are not modelled. The building they go into has two hallways above the lobby (the record azure-bison).

**What the player said of the whole of it, which every part keeps:**
- 2026-10-18: "the escape doors should be in a way that the graphics is always under her right now the door can be drawn on top of her." (inbox #789 in minty-lemur). Met on main: the doors have a layer of their own under her (`src/interior/interior_scene.gd`). **A modelled door has height and can undo it: no part of a door is drawn over her, in any of the rooms.**
- 2026-09-10: "maybe instead of multiple maps have all parts of the house on the same map with enough space inbetween and on transition fade to black, teleport, then fade in again" (PLAYTEST-55). Met on main, and stays.
- 2026-09-20: "yes all lights should go out. that actually applies also to the escape sequence." (PLAYTEST-119 17). Met on main; each room is modelled with the power out, and the streets too.
- 2026-10-17: "roadblocks currently are impossible to get past. one sidewalk must be open if they're en-route. the escape's street should not have fully blocking events like in the normal game." (inbox #747 in woolly-penguin). Met on main (the record grassy-dolphin-2): whatever shuts a whole street stands only on the streets the escape seals, never on one its ways out run along.
- 2026-10-18: "does the escape use the same placement rules as the regular game? it doesn't seem like it does. it should, though. I saw wood on the roof for example" (inbox #785 in minty-lemur). Met on main; a larger body is placed by the same rules, and nothing of the street lies on a roof.
- 2026-12-04: "also escape feels really empty right now -- we need more things and less spaced out" (inbox #2015 in downy-owl), and "the escape shouldn't be easy!" (PLAYTEST-121 3). Met on main; the models take no thing away.
- 2026-11-24: "there should be no dog walkers in escape it's not a calm night where people walk their dogs." · "also, the escape should end when actually entering the tunnel or crossing the bridge not when reach that intersection." (inbox #1733 in spry-ferret). Met on main, and stays.
- 2026-12-03: "inside can differ slightly for artistic reasons." · "the number of floors must be correct. windows is a bit more relaxed." (inbox #1971 in merry-swan), of the rooms beside the front of her building. It replaces "matching the interior means -- the number of floors and windows is the same nothing else" (inbox #1955 in merry-raven).

**The brief for the escape**, 2026-09-09, stands in no playtest, only in the record `docs/decisions/2026-09-09-M102-the-finales-brief-and-the-collisions-the-player-answered.md`. What it says of one room or thing is in that item. Of the whole:
- "masked men are trying to capture the player, army trucks are driving on the streets, explosions happen off screen (but loud enough to cause excitement) leaving craters on the street. burnt cars, blockades, craters, etc. block paths through the city." · "no regular cars or regular people on the street." · "this is the climax of the story with lots of lethal and dangerous events." (the record M102, the finale's brief). Met on main; the models keep each of them.
- "the timer for the sequence is the same length and running out loses (the bridge/tunnel collapses or something like that)." (the record M102, the finale's brief). That it loses is met. **Open: nothing shows the tunnel or the bridge come down**; at zero the section is lost with the line of any day, "Dusk. I'm still out here." (`Texts.DAY_LOST_DUSK`), and is walked again (in a hard run at the cost of a nerve). With both modelled it can be shown. How is not said: a collapse she sees as the time runs out, at the way out she is nearest to, is the filer's proposal.


**What the player gets:** everything the escape shows is modelled.

- **The rooms and the street outside**, an item each: [the-escapes-lobby.md](the-escapes-lobby.md), [the-escapes-basement.md](the-escapes-basement.md), [the-escapes-collapsed-houses.md](the-escapes-collapsed-houses.md), [the-escapes-barricade.md](the-escapes-barricade.md), [the-escapes-craters.md](the-escapes-craters.md), [the-gunmen.md](the-gunmen.md).
- **The tunnel and the bridge**, which this item holds: the tunnel's front casts no long shadow onto the sidewalk before it, and nothing shows either of them come down (above).

**Their words on the rooms**, direct quote: "the hallway, stairs, lobby, and basement use models", and asked what that meant, "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). **Read as** (the assistant's reading): they are modelled as real rooms and stairs. The earlier instructions on single pixels of the drawings, the stairs' above all, no longer bind how they look. What the rooms do in play (where the doors, stairs, windows and lamps are, the ways through, the two hallways of the record azure-bison) is not touched by these words and stays.

**Planned in part:** the sixteen ways of turning of the parent carrying the baby are the entry bouncy-lark's, built there. The fallen house front comes with step 4.

**What the hallways and the stairwells leave for the rooms still to go in** (`BuildingRooms`, `src/interior/building_rooms.gd`, holds the pictures of a modelled room):
- **The lobby** takes the same height of doors, windows and wall as the hallways, or its elevator is smaller than the one upstairs, and the hallways' light (`Palette.ESCAPE_HALLWAY_GLOOM`): until then it is darker than they are.
- **What is drawn over her** is a picture of its own on the canvas of its room. Everything else is under her.
- **She** carries the baby here, as the entry golden-magpie has her in the game (`art/illustrated/mother-carrying/`).

**In no other entry:** everything else. It needs one kit for the house from inside and one for outside, so it is three pull requests or more.
