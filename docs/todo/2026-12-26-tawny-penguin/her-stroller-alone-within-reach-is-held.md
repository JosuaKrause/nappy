# Her stroller alone within reach is held

**What there is:** `HerGround.is_within()` answers yes where her body or her stroller is within reach. With the stroller's half taken out, `test_way_past_her_unchanged`, `test_way_past_her` and `test_vehicle_touch` all stay green.

**Proposed, not asked for:** one row in `test_vehicle_touch`: her body just out of reach and her stroller just within it.

**Built when:** taking the stroller's half out turns a suite red.
