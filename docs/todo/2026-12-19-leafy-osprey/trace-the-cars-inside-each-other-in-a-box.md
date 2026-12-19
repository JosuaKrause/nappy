# Trace the cars that stand inside each other in a crossing's box

**What the player gets:** nothing yet; an answer to how often a player would see two cars overlapping in a crossing, and why it happens.

**It covers:** an investigation, first. The probe `golden_pelican_lane_traffic.gd` (the one the review of pull request #2416 ran) traces the deep meetings on today's streets, those that are not the shallow one traced, and says for each what led to it and how often a player would see one: how many frames, how many cars, how deep, and on which streets. The build, if one is worth it, is filed from what it finds and not decided here.

**Constraints.** The crowd's and the traffic's fairness contracts hold (the skill crowd-traffic); nothing is changed in this item but the probe's output and its record.

**What is judged:** by the reader of the investigation: whether the deep overlaps are traced to a cause and counted against what a player sees.
