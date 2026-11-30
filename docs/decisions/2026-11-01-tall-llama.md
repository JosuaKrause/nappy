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
fails the suite, in the new tests among others, but `_axis`: the event's axis is a function of where it
stands (`BodyStance.of()`), so no write of it alone is reachable and a key without it answers the
same as one with it. It is argued redundant with `_from` and left in the key.
The review's `intensity` term no longer exists: the key holds the row's field part, which the
row-replacement checks and the new row cases change setting by setting.

The audit's refusal to instrument its own repository (`tools/test_experiment_preflight.py`) is tested on
a copy inside a throwaway git repository, so a regression cannot rewrite the real checkout, and the
two evidence runners (the classification one and the prediction one) share `tools/lib_measure_native.py`,
typed, keeping their own paths for CI's sparse checkout.

## Scenery loading

- Measured, `docs/evidence/tall-llama-scenery-startup-2026-11-30/`: boot, day start and memory at the
  parent of #445's merge, at the merge and at main, five runs each, headless. At the merge, boot and day
  start are no slower and memory added at boot is lower; frame tails are not measured (no display, a
  loaded machine). The item's alternative, the player's waiver, is not needed for the measured part; the
  frame tails remain unmeasured and are reported.
- `tests/test_scenery_residency.gd`: the relocation starts from a pending region and requires the same
  layer to land in the ground's resident regions, the guard is checked without a relocation, and the
  promoted layer is compared. Checked: a mutation that lets the guard skip pending regions fails the
  suite (the relocation check among the failures).
- Three dead `lazy_scenery_*` probes are deleted and `tests/probes/scenery_startup.gd` is the probe that
  measured; `docs/GRAPHICS.md` states the water as main's one-tile design.
- `building_shadows.gd` loses `_by_chunk` and its always-true branch; `city.gd`'s two "used to be"
  docstrings are in the present tense; `city_decals.gd` no longer lays chunks at the previous day's
  view when a day sets its litter and tree pits (the residency's update lays them at the new view) and
  keeps the preparation for the mid-day pit refresh, where she is looking.

## Picks, open to overturn

- The shared runner lives in `tools/lib_measure_native.py`, not a new directory.
- `_axis` is left in the key as redundant, not asserted: no test changes it alone.
- The measurement is headless, five runs, three revisions; frame tails wait for a windowed run in an
  idle machine.
- chalk-mark-records stays an open item (its record and comments are other work).
