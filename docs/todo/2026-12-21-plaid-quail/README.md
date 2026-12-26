priority: next
after: 2026-12-25-sandy-bunny

# plaid-quail — Two checks of the door on day 4 count drawn frames and fail on a loaded machine · filed 2026-12-21

**Found by the assistant, not asked for by the player.** Two checks of `tests/test_main.gd` about the start of day 4, when her home's door opens and she steps out, fail when the machine is busy with other work: 3 of 5 passes on main failed so. The game does nothing wrong there.

**Items.**
1. [the-door-checks-hold-at-any-frame-rate.md](the-door-checks-hold-at-any-frame-rate.md)

**The band `next` is the assistant's proposal.**
