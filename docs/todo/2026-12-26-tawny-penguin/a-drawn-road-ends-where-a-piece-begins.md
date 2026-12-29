# A drawn road ends exactly where a piece begins

**What there is:** `tests/test_way_past_her_unchanged.gd` draws no road that ends exactly where a piece of the way begins. With `>` turned into `>=` in `DrivenWay.stays_clear_of()` the suite stays green, while cars that may not set off do.

**Proposed, not asked for:** some of the drawn roads end at a piece's own `begins_after()`, or at `way.length()` on a way whose last piece has no length, as an event car's has where it parks.

**Built when:** that change of the sign turns the suite red.
