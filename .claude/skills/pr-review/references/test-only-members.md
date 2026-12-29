# Reviewing a change to the test-only list or its checker

Part of **pr-review** ("Then the code"). Read it when a pull request's diff touches
`tools/game_test_only_members.txt`, the list of `pub` items only tests name that are let stand, or
`tools/lib_game_members.py`, the check that reads it. What the check fails and what it counts
as naming an item is its own header; which items may stay `pub` for a test is **writing-tests**'s ("What a
test holds").

## What CI holds, and what is left to the reviewer

CI fails a new item only tests name, a line added to the list's `[after the switch]` or `[meeting]`
group against the pull request's base (unless a line of the same name left one of the two), a stale line
(a `[meeting]` line is never stale), and a `[kept]` line with no reason. Three
things it does not judge are the reviewer's:

- **Whether a `[kept]` line's reason holds**: the player's exception (the information cannot be
  had another way and the test needs it), a hand-in, or a line the check misreads.
- **A diff that changes the checker itself**, which CI exempts from the rule that the two groups
  only shrink, since a better checker surfaces items the old one could not see. The procedure
  below is how its added lines are read.
- **A change to the check's own exemptions in the tool**: `CALLERS` (the programs whose naming counts as
  a use) and what it takes for a fake, which it does not ask about. Each switches
  the check off with no list line and no reason.

What the check cannot see at all stays with the review of the tests: an item whose name the game
uses for anything else (its header says what else it misses), and a test of a setup the game cannot reach.

## A diff that changes the checker

For each line such a diff adds to the `[after the switch]` or `[meeting]` group, run the base's
checker on the head tree:

1. Make a checkout of the pull request's head of your own (`tools/agent-setup.sh --detach <head> <name>`).
2. In it, write the base's `tools/lib_game_members.py` and `tools/lib_game_crates.py` over the head's
   (`git show <base>:tools/lib_game_members.py`), and run `uv run python tools/lib_game_members.py`.
3. Read its output against the added lines:
   - **An added line it prints nothing for** is an item the base's checker still sees as
     test-only, which a checker change may not list.
   - **A `REMOVE` line**, whatever its reason, is fine: the base's checker does not see the item
     as test-only.
   - **Each other failure** is an item the base's checker sees as test-only and the head's checker
     no longer does. Check that the new checker is right to drop it, and not that the change hid
     it. A drop that is right, as an example: a use the base's checker could not read, and the head's can.
