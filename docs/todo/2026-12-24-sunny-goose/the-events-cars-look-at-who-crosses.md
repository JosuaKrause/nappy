# The events' own cars look at the crowd's people who cross

**What happens:** the police car, the fire truck and the driving vans that the day's events bring do not look at the crowd's people when these cross, so they can drive through them. The crowd's own cars and people look at each other: a car stops before a crosswalk with somebody on it, and nobody sets out before one that cannot stop (`GapInTheTraffic`, `PeopleOnTheRoad`, the record leafy-magpie). Neither asks about an event's car.

**Beside it:** the player, of the crowd's traffic: "a lot of pedestrians get run over" (inbox #2752 in calm-gecko). That this reaches the events' cars too is the assistant's reading.

**How often:** not counted. The review of #2766 sent the police car past her 14 times on the main road on day 6 and saw nobody on foot hit.

**Replay:** `tools/run.sh --seed 4242 --day 6` and stand on the main road. No probe counts it; `tests/probes/leafy_magpie_who_meets_whom.gd`, which counts the crowd's own cars, is the neighbor.

**The fire truck is ahead of the others here** (the record golden-pelican-crisp-dolphin): nobody of the crowd sets out over the road before it, and it drives through no car of theirs (`RoadShare`, for an event's car longer than 128 px). It does not look at somebody who is on the road already. The police car and the vans have none of it.

**Done when:** no car the events bring drives through somebody of the crowd, counted over many cities, and each still gets where it is sent.
