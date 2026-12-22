# A badge goes up only for a cyclist who can come

**What the player gets:** a badge at the edge of the screen for a man on a bike is always followed by him.

**The case.** The city of run seed 1147869818 on the new streets (pull request #2511), a walk of six seconds down the main road: the badge goes up and is withdrawn. The place he would have been created at is just behind a leaf blower, reached from a spot between two of the tile middles that the check asks.

**What it takes.** The check before the badge (`EventDirector._has_a_route_while_its_badge_is_up()`) covers the ground between the spots it asks, or the arrival finds him another place when the first is refused. The case is reproduced and fails without the fix.

**Constraints.** A badge does not go down before what it warns of is seen ("a badge shouldn't disappear before the entity is visible", minty-dolphin #852), and nothing is created in sight. The check runs at siting and again every second for a row it refused, so what it costs is measured.

**What is judged:** by the reader of the change: the case, and how many more badges are held back than before, measured over the cities of the case's probe; only places that really have no room for him may be added.
