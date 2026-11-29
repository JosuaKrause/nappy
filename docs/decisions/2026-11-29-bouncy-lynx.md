# bouncy-lynx — A measurement reads the machine's load and memory pressure and warns, never blocks · 2026-11-29 · not from an entry

**The words.** The player: "maybe check the general cpu load ands memory pressure before doing a measurement" (inbox #1829 in misty-bison), and on the same note, after the first reading of it as a check that waits or refuses: "not sure if it should outright block a measurement, though" (inbox #1829 in misty-bison).

**Why.** The tick-frame mean of a measured walk moved about 4 ms with the machine's load alone (coral-yak), and the numbers had been tied to their load by hand, in `.load` files. At the note the load average was 6.0 on 8 cores, from a Chrome renderer, two agents' Godot runs and the window server. A measurement is only comparable with another taken in the same state, so the state is read and kept with the number.

**Built.** `tools/machine-quiet.py` reads the 1-minute load average per logical core, macOS's memory pressure level and the five busiest processes (Godot ones marked). It warns on stderr when either is high and exits 0; `--strict` makes busy exit 1 for a caller that wants that; `--wait` (with `--timeout` and `--interval`) waits a bounded time for a quiet machine and then carries on with the warning; `--record FILE` writes the reading as JSON. `tools/run.sh` and `tools/shot.sh` read before and after a `--frame-record` or `--frame-trace` run (`tools/lib_quiet_machine.sh`) and keep both beside the record the run wrote; `tools/measure-ground-frames.sh` writes one before each capture. **verify**'s windowed-capture reference says to read the warning and the recorded load when comparing runs.

**Choices.**
- **The memory verdict is the kernel's pressure level** (`sysctl -n kern.memorystatus_vm_pressure_level`: 1 normal, 2 warning, 4 critical), which is what the system's own Memory Pressure graph shows. `memory_pressure`'s free percentage is printed and judged by nothing: it falls with the file cache on a healthy machine (59% free at a load of 6.0, and nothing wrong with the memory).
- **The load default is 0.25 per core**, a load of 2.0 on 8 cores, below the 2.5 to 3.6 at which the 4 ms shift was seen. A measured walk is about a quarter of such a machine, so anything above it is somebody else's work.
- **It never blocks by default**, the player's second statement; waiting is the opt-in `--wait`, and the wired-in entry points wait only when `QUIET_MACHINE_WAIT=SECONDS` is set.
- **Probes run by `tools/test.sh probes/...` are not gated**: most print counts, and a test run is not a measurement. A probe whose time is the result runs the tool by hand before and after.

**Rejected.** A refusal or a hold on a busy machine (the player's second statement); the free-memory percentage as the verdict (above); a `.load` file written by hand.

**Not done.** The web build's `?framerecord=1` page measurement has no machine to read. Sidecars are written for the desktop's record folders only.
