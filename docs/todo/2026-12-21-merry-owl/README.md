priority: next

# merry-owl — A cyclist's badge goes up and he never comes · filed 2026-12-21

**This is a finding of an agent and not the player's words.** The player did not say it; no note of theirs is behind it. The band `next` is the filer's proposal.

**The finding.** A man on a bike riding toward her is warned of first, by a badge at the edge of the screen, and created once the badge has been up. The builder of pull request #2511 (the new streets' sizes) saw, in 1 of 46 cities (run seed 1147869818), the badge go up and be withdrawn with no cyclist: he would have been created just behind a man with a leaf blower. It breaks the rule that a badge never goes up for what cannot come.

**Why.** Before the badge goes up, `EventDirector._has_a_route_while_its_badge_is_up()` asks whether he would still have a place to be created and a route from wherever she may stand by the time the badge is done. It asks her own spot and the middle of every other tile of that ground, and nothing between them, so a place she reaches between two middles can be refused at the arrival although every spot asked passed. `main` has the same check; that the failure shows there is not measured.

**Items.**
1. [a-badge-goes-up-only-for-a-cyclist-who-can-come.md](a-badge-goes-up-only-for-a-cyclist-who-can-come.md)

**Proposed, not asked for:** the whole entry: the player has not been asked and has not said whether they have seen it.
