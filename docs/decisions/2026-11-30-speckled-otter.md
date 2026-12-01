# speckled-otter — The test-only-members check counts a static called on a class name · 2026-11-30 · not from an entry

**Found in the review of #1879** (the danger cues): its head `05c0002be` made three public static functions of
`src/world/excitement_source.gd` (`sample_count()`, `sample_window()`, `never_closes_within()`) that only a test
calls, on the class name (`ExcitementSource.sample_window(horizon)`), and `tools/check_test_only_members.py` named
none of them, so CI's gates passed on members **writing-tests** says become internal or take a kept line with a reason
(inbox #1098 in curly-rabbit).

**The cause was not the class-name call.** The checker already reads `ClassName.static_call()` from a test as a test
use, and a call on a class name from `src/` as a game use; a static called on a value is no read of either kind
(the engine warns on it). The three calls stood in `tests/test_prediction_reuse.gd`, one of two suites the checker
skipped by name as "read by reflection". Only `tests/shared_state.gd` reads fields by reflection
(`get_property_list()`, `node.get(name)`); `test_prediction_reuse.gd` writes private members of the sources and calls
public ones like any suite, so skipping it hid every public member that file alone calls.

**What changed.** `SKIPPED_TESTS` holds `tests/shared_state.gd` alone. `tools/test_check_test_only_members.py` gains a
case that the prediction-reuse suite reads like any other, and the three cases the report asked for: a static called on
the class name from a test only is test-only (from `tests/test_thing.gd` and from `tests/test_prediction_reuse.gd`);
one also called on the class name from `src/` is not; one called through an instance is no read. Two of them fail
with the skip restored.

**Measured.** On `origin/main` at the time of the change the check reports no new member (130 test-only members, 0
failures) with the suite no longer skipped; on `05c0002be` it reports the three statics as `[own file only]`, which
`--list` prints as NEW. #1879's later head makes them private, and is clean.

**Not done.** The skip of `shared_state.gd` stays: it reads every property of every node by name and would read every
public member as a test read.
