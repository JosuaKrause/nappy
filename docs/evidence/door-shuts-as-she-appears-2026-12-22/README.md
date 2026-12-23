# Her door shuts as soon as she is out

**What it shows.** Her street door at a day's start, before and now (record pebbly-marmot). Every
picture is one drawn frame, sixty to a second of the game. In both, the door stands open for half a
second with nobody in it, and she appears with it open behind her. Before, it stays open for
0.6 seconds more; now it is shut in the very next picture.

- `door-before-and-now.webp`: day 3, the doorway at three times its size, before on the left and now
  on the right, at the game's speed.
- `day-1-and-sealed-door.png`: now, the first picture she is in and the next one, for day 1's opening
  shot (top) and for day 11's sealed door (bottom). The bottom row is darker because the day begins
  in its first picture, with its own light.

**Limits.** One city (seed 4242), a windowed run at 1280x720 with a fixed sixty frames a second.
Other frame and tick rates, a press between two ticks and a skipped opening shot were not captured;
`tests/test_door_opening.gd` reads the rule picture by picture at several rates.

**Source.** Now: f1690be6d509bb3cc2b7674ad5a7e714808dca1a (`refs/pull/2683/head` holds it). Before:
af67463d0bbd9adc86d218f8cc600f6ebae633ed, with that commit's `src/` and the newer
`tests/probes/misty_llama_door_burst.gd`.

**How.** Each burst, with `DOOR_BURST_DAY` 3, 1 and 11 (the last with `DOOR_BURST_SEALED=1`):

```
DOOR_BURST_OUTPUT=<burst> DOOR_BURST_DAY=3 godot --path . --resolution 1280x720 --fixed-fps 60 \
  --disable-vsync res://tests/probes/misty_llama_door_burst.tscn -- --no-save
uv run python docs/evidence/door-shuts-as-she-appears-2026-12-22/cut.py clip <before> <now> <out.webp>
uv run python docs/evidence/door-shuts-as-she-appears-2026-12-22/cut.py sheet <out.png> <day 1> <sealed>
```
