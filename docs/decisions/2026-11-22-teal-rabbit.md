# teal-rabbit — The corner-runtime probe reaches covered and emerged · 2026-12-04

**What was asked.** A defect found by the agent of #1631 (minty-quail row 4b): the corner-runtime probe
(`tests/probes/m226_corner_runtime.tscn`, which reads the charging dog's drawing against the screen edge)
printed `CORNER_RESULT covered=false emerged=false` and exited 1, ran by `tools/test.sh` it failed with
`Nonexistent function 'run'`, and its header named no command. The fix had to name the exact command that
reaches both states, reach them on main, and exit 0 when both hold.

**What was found.** Two causes, not one. (1) `--walk` moves her only where a rig is built, and a run with no
`--screenshot` or timed `--after` builds none (snowy-hedgehog), so she stood still and the dog stayed 2512 px
away. (2) With a carrier, `--frame-trace --after 20` (a rig that photographs nothing), a straight-south walk
still never reached `covered`: the dog is placed ahead of her along her heading, so it arrives at x = 0, between
the two covered bottom corners of the joystick controls, and is never on the camera while hidden by one.

**What was built.** The probe's header names the command: `--walk 20@135@` (south-east, so the dog comes in
over a bottom corner) with `--frame-trace --after 20` as the carrier, and says why each flag is there. It is a
scene run with the engine directly, headless; it is not a suite. Three runs of the command print
`covered=true emerged=true` and exit 0, with no engine error. The probe's code is unchanged. The bearing 225
(south-west) reaches both states as well; 160 does not, the dog entering inside the visible area.

**Open to the player's overturn (the orchestrator's pick).** The carrier is `--frame-trace --after 20`, the plainest
that `tools/lib_dev_flags.sh` accepts, over a new flag that builds its own carrier (the second fix snowy-hedgehog
weighed and left); the bearing is 135, the first that worked. The probe stays headless-only: windowed it never
quits itself before the rig's 20 s, and the header says so.
