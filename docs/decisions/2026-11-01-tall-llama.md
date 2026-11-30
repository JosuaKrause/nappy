# tall-llama — Prediction-cache key tests that fail, a shared experiment runner, and the scenery loading's measurement · 2026-11-30

Built for the entry tall-llama's cache-key-tests and scenery-loading items, continued because the
player asked for every open item to be continued so the whole game is judged once it is stable
(inbox #1869 in misty-chipmunk), on picks where a choice is open (inbox #1831 in dotted-raven).
chalk-mark-records stays open in the entry.

## Cache-key tests

`tests/test_prediction_reuse.gd` gains `_test_event_key_fields` and `_test_crowd_key_fields`. Each
changes one term of a source's cache key on a warm cache and requires the next ask to sample again
(`sampling_runs` rises); the crowd body is startled first, since a jolt reaches the query point only
while it runs. The suite's header already states why it writes private jolt fields (no game path
changes one input alone).

**Checked the review's way**: each term of `EventExcitement._projection_key()` and of
`CrowdExcitement._projection_key()` was replaced by a constant in turn and the suite run. Every term
fails the suite, in the new tests among others, but `_axis`, which is redundant, for two reasons.
For a row that does not drive, the axis is the street's lay (`BodyStance.spine_along()`), fixed by
where the body stands (`BodyStance.of()`), so it follows `_from`. For a row that drives it is the
heading, which is not a function of position, but the heading is part of the source's velocity
(`EventInstance.caret_velocity()` is the heading times the speed while it travels), which the key
holds; a driving row that turns in place at zero velocity is not one the game produces (a departure
turn is `is_on_its_way_out()`, which does not project). With `_axis` made constant the suite still
passes, and it is left in the key.
The review's `intensity` term no longer exists: the key holds the row's field part, which the
row-replacement checks and the new row cases change setting by setting.

The audit's refusal to instrument its own repository (`tools/test_experiment_preflight.py`) is tested on
a copy inside a throwaway git repository, so a regression cannot rewrite the real checkout, and the
two evidence runners (the classification one and the prediction one) share `tools/lib_measure_native.py`,
typed, keeping their own paths for CI's sparse checkout.

## Scenery loading

- Measured, `docs/evidence/tall-llama-scenery-startup-2026-11-30/`: boot, day start and memory at the
  parent of #445's merge, at the merge and at main, five runs each, headless; and the complete
  frame's median, tails and maximum in a window (`--frame-trace`, four interleaved rounds, the
  machine's load recorded beside each launch with `tools/machine-quiet.py`, which warned the machine
  was busy throughout and was read, not waited out: inbox #1829 in misty-bison). At the merge, against
  its parent, boot and day start are no slower, memory added at boot is lower, and the frame tails
  are not worse; the item's gate is met and no waiver is needed. The headless and the windowed rows
  were taken at different checkouts of main, which the evidence README names.
- `tests/test_scenery_residency.gd`: the relocation starts from a pending region and requires the same
  layer to land in the ground's resident regions, the guard is checked without a relocation, and the
  promoted layer is compared. Checked: a mutation that lets the guard skip pending regions fails the
  suite (the relocation check among the failures).
- Three dead `lazy_scenery_*` probes are deleted and `tests/probes/scenery_startup.gd` is the probe that
  measured; `docs/GRAPHICS.md` keeps main's one-tile water paragraph and says of the ground's
  stepped mode that its water stands as one surface per quadrant step that holds water, which is
  what `SceneryGround` does (main's sentence there read "separate quadrant surfaces"); the sentence is
  wrapped as the paragraph is.
- `building_shadows.gd` loses `_by_chunk` and its always-true branch; `city.gd`'s two "used to be"
  docstrings are in the present tense; `city_decals.gd`'s refresh of the tree pits only invalidates
  the chunks, and lays none at the view the decals were left at (it did, twice per day start,
  `City.start_day()` and the day director each calling `refresh_street_trees()`). The first frame's
  decals are laid at the new view by the update that follows each call (`scenery.update(view, true)`,
  whose guard is the whole load view, and the day director's `_prepare_the_scenery_round_her()`);
  `tests/test_city_decals.gd` pins that no chunk stands at the old view after the refreshes and that
  the update lays the chunk at the new one, and fails with the refresh laying chunks again.

## Picks, open to overturn

- The shared runner lives in `tools/lib_measure_native.py`, not a new directory.
- `_axis` is left in the key as redundant, not asserted: no test changes it alone.
- The measurement is five headless runs and four windowed rounds, three revisions, on one seed and
  one walk, on a busy machine whose load is recorded.
- chalk-mark-records stays an open item (its record and comments are other work).
