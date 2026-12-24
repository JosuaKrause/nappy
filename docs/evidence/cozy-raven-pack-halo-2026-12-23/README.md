# The halo round the schoolchildren's pack, before and now

`pack-before-and-now.png`: one pack of five walking down a sidewalk toward the viewer, at the play
zoom (a 200x280 px cut of a 1280x720 screen each), lit as a pass lights it. Left, the first child
alone is outlined; right, all five. It shows the drawing of a standing pack on a plain sidewalk,
laid by the game's own event, drawer and halo; it is not a frame of a day being played.

- **Before**: `6f12e9db4377d46fa378e4315d93255f8a1fe5b1` of `main`, with the probe added.
- **Now**: `b0555ce451f628f4747a149b46c76b9dd75fec18`.

The command, run once at each revision, which also prints the cost the record
(`docs/decisions/2026-10-03-cozy-raven-gentle-toad.md`) gives:

```
PACK_HALO_OUT=<folder> "$GODOT" --path . --resolution 1280x720 --disable-vsync \
    res://tests/probes/cozy_raven_pack_halo.tscn -- --no-save
```

The probe saves `pack.png`; the two were set side by side with a label each.
