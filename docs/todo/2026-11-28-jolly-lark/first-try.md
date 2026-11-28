# The opening shot plays on the first try

Find why the player's first start of the candidate showed no opening shot and the second did. The player's guess is a saved run on day 1 resumed; the cases to tell apart are a run resumed from a save on day 1 (made by the candidate, by an earlier candidate, or by the release at the root if the two share a save on one origin), a fresh run, and a retry after a lost day 1. A bug that does not reproduce here stays open (**playtest-feedback**): if no case shows it, the player is asked for what they did.

Proposed, not asked for: the shot plays on any start of day 1 that begins before she has taken a step, a resumed one included, since a resumed day 1 is still the day that teaches the way to the park; and a save written by another build is not resumed (sunny-hawk, the root and `/rc/`, checks whether they share one).
