# Trace the cars that stand inside each other in a crossing's box

**What the player gets:** nothing yet; an answer to how often a player would see two cars overlapping in a crossing, and why it happens.

**It covers:** an investigation, first. A probe that sees a car in a turn counts the deep meetings on today's streets, those 30 to 40 px deep and not the shallow one traced, and says for each what led to it and how often a player would see one: how many frames, how many cars, how deep, and on which streets. The build, if one is worth it, is filed from what it finds and not decided here.

**What the third review of #2416 found, on `main` as well.** `LaneMover.box_held()` names the box a car holds. A turn at a junction holds both axes, but a half turn in the street names no box, so it holds only the axis it points along at that moment. City 4247 of the probe (the first morning on the main road, twenty cities from seed 4242) shows it: an eastbound car ended a half turn inside the box (3, 6) five frames before a northbound one, which had been braking for it from 141 to 96 px/s, saw the box free while the turning car pointed up the screen, sped up to 160 and could no longer stop; they overlapped 2.8 px for 3 or 4 frames. With a half turn holding both axes the northbound car stops at its line and the meeting is gone. The same rule has a second effect: a half turn in the street just short of a junction, with a car waiting in that box, stops in mid-arc, and both were still standing 15 seconds later. Both are on `main` (the same car makes the same half turn in the same box there, with no car coming); nothing is changed for them in the pull request that found them, since holding both axes changes the traffic everywhere and needs its own measurements.

**The probe.** The review of pull request #2416 used a probe of its own, since `golden_pelican_lane_traffic.gd` never counts a car in a turn, which is where these cars are. That file arrives with #2416 and is not on `main` yet; the investigation either starts from the review's probe or adds the count of a car in a turn to the file once it has landed.

**Constraints.** The crowd's and the traffic's fairness contracts hold (the skill crowd-traffic); nothing is changed in this item but the probe's output and its record.

**What is judged:** by the reader of the investigation: whether the deep overlaps are traced to a cause and counted against what a player sees.
