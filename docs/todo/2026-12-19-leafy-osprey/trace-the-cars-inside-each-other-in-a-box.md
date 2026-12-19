# Trace the cars that stand inside each other in a crossing's box

**What the player gets:** nothing yet; an answer to how often a player would see two cars overlapping in a crossing, and why it happens.

**It covers:** an investigation, first. A probe that sees a car in a turn counts the deep meetings on today's streets, those 30 to 40 px deep and not the shallow one traced, and says for each what led to it and how often a player would see one: how many frames, how many cars, how deep, and on which streets. The build, if one is worth it, is filed from what it finds and not decided here.

**The probe.** The review of pull request #2416 used a probe of its own, since `golden_pelican_lane_traffic.gd` never counts a car in a turn, which is where these cars are. That file arrives with #2416 and is not on `main` yet; the investigation either starts from the review's probe or adds the count of a car in a turn to the file once it has landed.

**Constraints.** The crowd's and the traffic's fairness contracts hold (the skill crowd-traffic); nothing is changed in this item but the probe's output and its record.

**What is judged:** by the reader of the investigation: whether the deep overlaps are traced to a cause and counted against what a player sees.
