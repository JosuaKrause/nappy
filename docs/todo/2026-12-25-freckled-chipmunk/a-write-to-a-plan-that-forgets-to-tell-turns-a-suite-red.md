# A write to a plan that forgets to tell turns a suite red

**What there is:** only the planned events near her are asked whether they come into the world, and the list of them (`PlansWithinReach`) has to be told of every plan that is moved. No suite holds that the game tells it: with the call taken out of the one real mover, her walk's siting (`EventsAhead.site_what_is_on_her_way()`), `test_event_streaming`, `test_event_manager`, `test_event_manager_fire`, `test_event_director`, `test_route_bag`, `test_route_rig`, `test_day6_yeller_met` and `test_day7_van` stayed green (the review of #2859). In play a plan stood within reach would then come in up to 128 px late, and not at all while she stands still.

**Proposed, not asked for** (the review's two cheap ways): a walk through the event manager in which her siting stands a plan just past the reach, checked tick by tick; or a check that `EventPlan.stand_where()` has no caller but the two it has.

**Built when:** a suite goes red with that call taken away.
