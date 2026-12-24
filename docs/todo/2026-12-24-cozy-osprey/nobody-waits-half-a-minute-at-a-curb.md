# Nobody waits half a minute at a curb without a light

**Seen:** near the map's western edge, cars that turn come out of a queue one after another, each has its turn, and somebody on foot stands at the curb meanwhile.

**How often** (the record's five cities): 36, 49 and 52 s at 3 of 45 corners, under 24 s at the other 42. The longest a car stands first in line at a crosswalk is 18.5 s, over 10 s at 9 of the 45.

**Replay:** `SEEDS=777 DAYS=1,3 AT='3,5;2,5;1,4' tools/test.sh probes/leafy_magpie_who_meets_whom.gd`; junction (1, 4) gives waits of 35 and 38 s, and on day 3 a car first in line for 28 s. The record's cities are 1701, 8812, 555, 777 and 2024 on days 1, 3 and 6.

**To find out:** what holds the queue at those corners, and whether a player standing there takes it for a jam.

**Done when:** no wait at a curb without a light is far above the other corners' in that probe, no car stands longer for it, and nobody is driven through.

**Proposed, not asked for:** somebody who has waited long gets a turn too. The record tried it at 6 s and left it, since the worst wait fell from 49 to 44 s only. The plainer alternative is to leave it as it is.
