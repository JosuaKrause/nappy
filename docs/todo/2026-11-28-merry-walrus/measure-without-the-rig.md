# The route rig slows down and distorts every --route measurement

`RouteRig._physics_process()` costs 1.3 to 2.2 times more on main than on v0.29.2 (mean 0.046 to 0.194 ms against 0.035 to 0.111 ms; first tick 70 to 122 ms against 57 to 71 ms; 31 to 73 ms at each new leg against 29 to 40 ms), and it makes the worst `physics_rest` frames of a `--route` walk on both trees. Every measurement that walks `--route` carries it, so two trees' frames are not comparable until it is read out (`frame_usec` less `rig_usec`).

**Proposed, not asked for:** make the rig's planning cheap or spread it over ticks (it replans every half second, 3 to 8 ms a time), or measure with a rig-free walk (`--walk`); until then a measuring walk reports frames with and without `rig_usec`.
