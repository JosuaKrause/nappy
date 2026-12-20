# The main road's traffic lights at real size

**Step 3 of the plan** (section 1.2). **She sees:** the traffic lights of the main road's crossings taller, at the modelled 72 px in place of today's 42 px, each casting the long shadow of its own shape in place of today's oval; nothing else.

**The player's words:** "I want to see everything we planned in game" (inbox #2451 in bouncy-finch); the light for people on foot is 54 px high and must not stand taller than the traffic light beside it, so this comes first.

**Files:** `traffic_light.gd`, `traffic_light_drawer.gd`. A picture and its shadow only: no rule and no ground changes, and the traffic light has no body, as today. The head casts the shadow `signal_<way>` of `art/illustrated/long-shadows/` (the way its picture faces; its ground point is the one in the table of `docs/evidence/spotted-moose-the-fixtures-as-pictures-2026-12-19/`), through `GroundShadow.cast_picture()` called from `traffic_light.gd` in place of the oval `_shadow_ovals()` gives, which goes; it is the orchestrating session's pick that a fixture casts a long shadow and not an oval, open to the player's overturn. **Waits for:** nothing. **crowd-traffic**, **cues**, **godot** and **verify** govern the files.

**Checks:** every head where main has it, the lamps' colors by the phase as on main; no rule and no ground changes; the shadow falls west and south from the head's foot, as a walker's does.
