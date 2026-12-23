# Her door shuts as soon as she is out

**What it shows.** Her street door at a day's start, before and now (record gray-puffin). Every
picture is one physics tick. In both, the door stands open for half a second with nobody in it.
Before, she appears with the door open and it shuts 0.6 seconds later; now the first picture she is
in has the door shut behind her.

- `door-before-and-now.webp`: day 3, the doorway at three times its size, before on the left and now
  on the right, at the game's speed.
- `day-1-and-sealed-door.png`: now, the last picture of the open beat and the next one, for day 1's
  opening shot (top) and for day 11's sealed door (bottom). The bottom row's second picture is
  darker all over because the day begins in it, with its own light.

**Limits.** One city (seed 4242), a windowed run at 1280x720. A skipped opening shot was not
captured; `tests/test_opening_shot.gd` and `tests/test_door_opening.gd` hold what it does.

**Source.** Now: 9fc342fa78a7766ea1956384ba834d8712e76454 (`refs/pull/2683/head` holds it). Before:
074cf19a2c7ad3b3c5a91ad7bbf2be901d59be19, with that commit's `src/` and the newer
`tests/probes/misty_llama_door_burst.gd`.

**How.** Each burst, with `DOOR_BURST_DAY` 3, 1 and 11 (the last with `DOOR_BURST_SEALED=1`):

```
DOOR_BURST_OUTPUT=<burst> DOOR_BURST_DAY=3 godot --path . --resolution 1280x720 --fixed-fps 60 \
  --disable-vsync res://tests/probes/misty_llama_door_burst.tscn -- --no-save
uv run python docs/evidence/door-shuts-as-she-appears-2026-12-22/cut.py clip <before> <now> <out.webp>
uv run python docs/evidence/door-shuts-as-she-appears-2026-12-22/cut.py sheet <out.png> <day 1> <sealed>
```
