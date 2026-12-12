# Playtest spry-panda — Remove the duplicated crowd checks

2026-12-12.

One note from the orchestrating session, copied from the inbox as it stood when filed. It answers the board question downy-plover-crowd-duplicates. The work it asks for is done in the pull request that files it, so no queue entry is made from it.

## #2145

1. **The note.**

   > yes remove

2. **Context** (the assistant's):

   Board question downy-plover-crowd-duplicates: the crowd and traffic test audit found the side-green line and the horn checks stated twice, in tests/crowd_rig.gd and tests/test_tuning_fairness.gd. My pick: remove the copies in crowd_rig.gd, keep test_tuning_fairness's (the crowd-traffic skill names it).