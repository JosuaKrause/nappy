# silky-swan — machine.env carries the graphics environment keys a machine needs before Godot renders · 2026-12-13 · not from an entry

The player's request of 2026-12-13, made in the session and not in the inbox: let `machine.env` carry environment variables a machine needs before Godot renders on its graphics hardware. This record extends quiet-elk, which says `GODOT` is the only key `machine.env` reads.

**Built.** `machine.env` still holds `GODOT`, and may now also set five environment keys, the allowlist `PLATFORM_ENV_KEYS` in `tools/lib_platform.sh` (`ENV_KEYS` in `tools/lib_platform.py`): `GALLIUM_DRIVER`, `LD_LIBRARY_PATH`, `MESA_D3D12_DEFAULT_ADAPTER_NAME`, `MESA_LOADER_DRIVER_OVERRIDE` and `LIBGL_ALWAYS_SOFTWARE`. A machine can need a graphics-driver choice or a library path in the environment before Godot renders on its GPU, and every tool that starts Godot has to give it the value, so it reaches every process such a tool starts.

- Sourcing `tools/lib_platform.sh` exports each allowlisted key the file sets, unless the environment already holds a non-empty value: the environment wins, as it does for `GODOT`. Every shell tool that starts Godot already sources the file; `tools/measure-ground-frames.sh`, which did not, now does.
- `tools/lib_platform.py`'s `machine_environment()` returns the environment mapping with the same keys added; the Python tools that start Godot (`lib_measure_native.py`, `split-scenes.py`, `field_to_method.py`) pass it as `env`.
- A key outside the allowlist does nothing, since the file is parsed and never sourced, with the same parser and quoting rules as `GODOT`.
- `tools/machine-setup.sh` never writes these keys: what a machine needs there is its owner's to say.
- `tools/test_lib_platform.py` holds the export, the environment winning, an unknown key ignored, and the two halves agreeing.

**Tried and rejected.** A separate parser for the new keys, which would let the two halves drift. Exporting from `platform_godot`, which a tool may never call. Letting any key through, which makes the file a way to set `PATH` or `LD_PRELOAD` by accident.
