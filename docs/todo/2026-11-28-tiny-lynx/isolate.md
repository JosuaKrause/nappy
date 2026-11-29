# The opening-shot title check passes in any order

Find which suite run before `tests/test_main.gd` leaves state that makes "the title's press starts the opening shot" fail (replay the shuffle seeds of the failed shards with `tools/test.sh --shuffle <seed>`), and fix the leak or the check so it holds in every order, the verify skill's rules on what a suite owes the runner. No check is loosened.
