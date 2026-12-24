# What shuts a sidewalk, in the running game

For the queue entry curly-walrus. The player: the street blockers of the tutorial "don't read as blocking the sidewalk. we need to
properly model them and size them like we did with the van and construction" (inbox #2736).

**Claim.** The restaurant's tables, the dumpster, the scaffolding, the dug-up sidewalk with and without its crew, and the market stall
stand in the game from the houses to the curb, each drawn from its model for the sidewalk it is on.
**Limits.** Seed 4242, day 1, daylight. The rows are put down by the game at places the probe names, with the crowd and the day's other
events taken off, so the pictures say how a thing stands and not where a day puts it.

| Picture | What it shows |
|---|---|
| `five-in-the-game-day-1.webp` | One thing a row, with her against it: on the upper and the lower sidewalk of a street running across and on one running up; the scaffolding, which has no place on the lower one, on the upper and on both of a street running up |

Made at dba88d9c2f267a44f796bc683a343a6f1e54513c:

```bash
SHOTS=DIR godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/curly_walrus_what_shuts_a_sidewalk.gd
```
