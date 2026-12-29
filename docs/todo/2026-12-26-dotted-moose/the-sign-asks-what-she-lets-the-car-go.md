# The sign asks what she lets the car go

**What there is.** The moment `car_brakes_for_her` (`game/recordings/moments.tsv`) says that a car brakes for her. Its sign asks that the car stops for her and goes slower than a step ago, and that no light, gate, crosswalk or car ahead asks more of it. A car also slows for its own turn, for an event's figure in its lane and before a closed way (`CarStrategy._give_way()`), and the sign asks for none of those, so it counts too much. On `recipe-task-07-package` a car slows from 153 to 150 px/s for its own turn at step 106 while she would let it go 178; the counter says it brakes for her there, and for her it brakes only from 240. The walk the moment stands under, `closure-accident`, is right.

**Built when:** the sign also asks that what she lets the car go (`for_her`) is no more than its speed a step ago, with a case in which it must not come.
