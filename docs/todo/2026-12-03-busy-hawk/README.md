priority: later

# busy-hawk — The Godot crash of 2026-12-03 · filed 2026-12-03

The player, 2026-12-03 ([merry-ibis](../../playtests/2026-12-03-merry-ibis.md), inbox #1978):

> crash

> I didn't start godot. maybe an agent did

**Read as:** a Godot process crashed on the machine while the player was not running Godot, and probably one of the agents' runs did it (the player's "maybe"); find which run and what it did, and say whether the engine crash can recur in the tools (answered in the record).

**What is known** (the record busy-hawk, `tools/decisions.sh busy-hawk`): an agent's headless `tools/test.sh` run, whose test code called a script-defined method on a node freed during an `await`, segfaulted the engine; the crash report macOS opened is that run's. It reproduces in a short probe and is fixed in the test code that met it. What is left is the item beside this file, the upstream report.
