# The other seals that shut a street stand clear

`src/routes/seal_planner.gd` asks `_has_no_room_for()` (a street tree or its pit, a fixture's foot,
a body that already stands such as the district wall's, a missing house to lean on) only of a body
that stands on its model's own ground (`stands_on_its_ground()`), which the burst water main does
and the burnt-out cars, the collapsed house front and the barricade do not. Give those rows the same
question: where the picture drawn has no room, the street takes another picture of the day, or none.

**Done when** a count over the same 98 days finds none of the three over a pit or in the wall, or
says which are left and why. A change to where a day's things stand moves the recorded day plan:
`tools/test.sh test_observers` shows it, and each difference is explained.
