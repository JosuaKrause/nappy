# Refuse the cyclist at siting where his place down her line would go off the map

Proposed, not asked for: where a shift of her along her line within his badge's time (`Tuning.RUN_SPEED` times `EventDef.warned_for()` and a tile) finds no route down her line, the director refuses him as he is sited, before any badge goes up, as the convoy's hold does for its lane (`EventDirector._holds_while_its_badge_is_up()`). Refusing before the badge refuses nothing drawn, so it is within the player's rule that nothing drawn is refused, withdrawn or held back because of him (inbox #1836 in crisp-hedgehog). Not built in the pull request that found it.

A suite on a hand-drawn street with the map's edge a second's walk from her holds it: no badge goes up for a cyclist whose place off the map would withdraw it. `tests/probes/gray_bunny_cyclists_sent.gd` counts the withdrawals at arrival, which falls to 0.
