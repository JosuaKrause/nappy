# curly-egret — Day 13's column has room for all its trucks · 2026-12-25

A finding of an agent's, not the player's words: near an end of the main road, two or three of day 13's trucks could be made on one spot, since only the front one's place was asked for.

**Built**, with the army truck at its real size (golden-pelican-silky-goose): `ResistanceHappenings._send_the_column()` asks for the front truck's place and for the road behind it that the other two stand on (`_behind_the_front()`, two spacings of 160 px). Where the end it would come from has not that much road, the column comes from the other end, or its front starts further down the lane. A truck is still made out of her sight.

**Held by** `tests/test_resistance_happenings.gd`: with her near either end of the main road, no two trucks are made closer than the spacing.
