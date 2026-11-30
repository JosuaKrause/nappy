# Which is wrong, the cordon or its claims

Run `tests/test_park_cordon.gd` over a spread of seeds on the current main and read each failing check against what the cordon is meant to do (`docs/EVENTS.md` and the record of the spent park). For each failure kind, decide whether the behaviour is a defect (and fix it in the cordon's own code, with a case that fails without the fix) or the claim is stated wider than the design (and restate it, with the reason). A suite that fails on most cities holds the design on none of them, so the suite's pinned seed is not left as the only city that passes.
