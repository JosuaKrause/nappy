# The window deal's comment names the room that is used twice

**What it is.** The class comment of `src/city/window_deal.gd` says no room is seen twice on one floor. Where no covered window fits that is not on the floor already, `WindowDeal` uses one that is, only not beside its twin (`_put_one_of()` with `again`).

**Built when:** the class comment names that case.
