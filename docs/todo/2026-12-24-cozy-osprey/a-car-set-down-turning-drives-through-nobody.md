# A car the day sets down already turning drives through nobody

**Seen:** the day's first placement puts a car into a junction already turning, and it drives through somebody 0.6 s after the day begins.

**How often:** once in the record's nine city days (seeds 4242, 90210 and 31337 on days 1, 5 and 9), against 1638 meetings before the crossing rule.

**Replay:** `SEEDS=4242 DAYS=1 tools/test.sh probes/leafy_magpie_who_meets_whom.gd`; the meeting is the one counted under `c` at the main road's corner (8, 5).

**To find out:** whether it can happen in the player's view, the opening shot of day 1 included.

**Done when:** the probe counts nobody driven through on those nine city days.

**Proposed, not asked for:** no car is set down partway through a turn over a crosswalk with somebody on it, or nobody is set down in its way.
