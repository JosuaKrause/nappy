"""The platform layer, Python half: what a Python tool needs that differs between macOS and Linux.

`tools/lib_platform.sh` is the shell half and holds the whole story (what is answered, the one
optional per-machine file `machine.env`, the keys it reads, the variables that fake a platform);
this module answers only what a Python tool asks: the environment of a process it
starts (`machine_environment`), and the memory pressure and the process listing of
`tools/machine-quiet.py`. macOS keeps exactly the answers it had; a host
that is not macOS is answered as Linux. `tools/test_lib_platform.py` checks that both halves read
`machine.env` alike.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
from collections.abc import Mapping
from pathlib import Path

# The environment keys machine.env may set for every process a tool starts (PLATFORM_ENV_KEYS in the shell half).
ENV_KEYS = (
    "GALLIUM_DRIVER",
    "LD_LIBRARY_PATH",
    "MESA_D3D12_DEFAULT_ADAPTER_NAME",
    "MESA_LOADER_DRIVER_OVERRIDE",
    "LIBGL_ALWAYS_SOFTWARE",
)
# Linux's MemAvailable as a share of MemTotal, under which memory pressure reads as macOS's
# warning (2) and critical (4) levels; above both it is normal (1).
LINUX_WARNING_PERCENT = 15
LINUX_CRITICAL_PERCENT = 5


def platform_name() -> str:
    """`darwin`, or `linux` for everything else. NAPPY_PLATFORM fakes it (darwin, or any other word)."""
    name = os.environ.get("NAPPY_PLATFORM") or sys.platform
    return "darwin" if name.lower() == "darwin" else "linux"


def machine_env_path() -> Path:
    """The per-machine file: $NAPPY_MACHINE_ENV, else $XDG_CONFIG_HOME (or ~/.config)/nappy/machine.env."""
    override = os.environ.get("NAPPY_MACHINE_ENV")
    if override:
        return Path(override)
    config = os.environ.get("XDG_CONFIG_HOME") or str(Path.home() / ".config")
    return Path(config) / "nappy" / "machine.env"


def machine_setting(key: str) -> str | None:
    """One key of machine.env, read as lib_platform.sh reads it; None when the file or key is absent."""
    if key not in ENV_KEYS:
        raise KeyError(f"machine.env holds no key {key} (it reads: {' '.join(ENV_KEYS)})")
    try:
        lines = machine_env_path().read_text().splitlines()
    except OSError:
        return None
    found = ""
    for raw in lines:
        line = raw.strip()
        if line.startswith("export "):
            line = line[len("export ") :].strip()
        if not line.startswith(key + "="):
            continue
        value = line[len(key) + 1 :].rstrip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
            value = value[1:-1]
        found = value
    if not found:
        return None
    home = str(Path.home())
    if found.startswith("~/"):
        found = home + "/" + found[2:]
    elif found.startswith("$HOME/"):
        found = home + "/" + found[len("$HOME/") :]
    return found


def machine_environment(base: Mapping[str, str] | None = None) -> dict[str, str]:
    """`base` (default: os.environ) plus each ENV_KEYS key machine.env sets and `base` does not (non-empty).

    What sourcing lib_platform.sh exports in a shell tool; pass it as `env=` where a Python tool starts a browser.
    """
    environment = dict(os.environ if base is None else base)
    for key in ENV_KEYS:
        if environment.get(key):
            continue
        value = machine_setting(key)
        if value:
            environment[key] = value
    return environment


def _meminfo_kb(field: str) -> int | None:
    path = os.environ.get("PLATFORM_MEMINFO", "/proc/meminfo")
    try:
        text = Path(path).read_text()
    except OSError:
        return None
    match = re.search(rf"^{field}:\s+(\d+)", text, re.MULTILINE)
    return int(match.group(1)) if match else None


def run_command(*command: str) -> str | None:
    """What a command prints, or None when it cannot run or fails."""
    try:
        done = subprocess.run(command, capture_output=True, text=True, timeout=20, check=False)
    except OSError, subprocess.SubprocessError:
        return None
    return done.stdout if done.returncode == 0 else None


def parse_free_percent(text: str) -> int | None:
    """The free percentage macOS's `memory_pressure` prints."""
    match = re.search(r"free percentage:\s*(\d+)%", text)
    return int(match.group(1)) if match else None


def memory_free_percent() -> int | None:
    """Memory free, in percent: macOS's `memory_pressure`, Linux's MemAvailable over MemTotal."""
    if platform_name() == "darwin":
        text = run_command("memory_pressure")
        return parse_free_percent(text) if text else None
    total, available = _meminfo_kb("MemTotal"), _meminfo_kb("MemAvailable")
    if not total or available is None:
        return None
    return available * 100 // total


def memory_pressure_level() -> int | None:
    """1 normal, 2 warning, 4 critical, None when unknown. macOS reports its own level; Linux has none,
    so it is read off the free share: under LINUX_WARNING_PERCENT is warning, under LINUX_CRITICAL_PERCENT critical."""
    if platform_name() == "darwin":
        text = run_command("sysctl", "-n", "kern.memorystatus_vm_pressure_level")
        return int(text.strip()) if text and text.strip().isdigit() else None
    free = memory_free_percent()
    if free is None:
        return None
    if free < LINUX_CRITICAL_PERCENT:
        return 4
    return 2 if free < LINUX_WARNING_PERCENT else 1


def busiest_processes_command() -> list[str]:
    """`ps` listing CPU percent, pid and command, busiest first (BSD's -r is Linux's 'running only')."""
    if platform_name() == "darwin":
        return ["ps", "-Ao", "pcpu=,pid=,comm=", "-r"]
    return ["ps", "-Ao", "pcpu=,pid=,comm=", "--sort=-pcpu"]
