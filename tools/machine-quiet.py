#!/usr/bin/env python3
"""Is the machine quiet enough for a frame-timing measurement?

A frame time moves with what else the machine is doing: the tick-frame mean of a measured walk moved
about 4 ms with the load alone (docs/decisions/2026-11-28-coral-yak.md), so a reading taken while
the machine is busy is not comparable with one taken while it is quiet. This reads the machine's
state and says which it is.

What it reads, and why that and not something else:

* **CPU load**: the 1-minute load average divided by the logical core count. The 1-minute figure is
  the one that still shows the work of a few seconds ago (a sibling's Godot run that has just
  ended), and the core count turns it into a number that means the same on any machine.
* **Memory pressure**: macOS's own level from `sysctl -n kern.memorystatus_vm_pressure_level` (1 normal,
  2 warning, 4 critical), the figure the system's Memory Pressure graph is drawn from. The free
  percentage of `memory_pressure` is printed beside it and judged by nothing, since it falls
  with the file cache on a healthy machine. A host with no such sysctl reads as unknown and is not
  called busy for it.
* **The top CPU processes** (`ps`), the Godot ones marked: a sibling agent's engine run is the
  commonest thing that makes a measurement unfair, and it is the one a person can wait out.

It never blocks a measurement (the player was not sure it should outright block one, inbox #1829 in misty-bison):
the exit status is 0 whatever the load, with a WARNING on stderr when the machine is busy, and only
--strict makes busy exit 1, for a caller that wants that. A usage error exits 2.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import time
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any, NoReturn

# Load per logical core above which the machine is busy. A measured walk is one busy main thread
# plus the renderer's, so about a quarter of an eight-core machine is the walk itself and nothing
# else should be asking for more: 0.25 is a load of 2.0 on 8 cores, below the 2.5 to 3.6 at which
# the 4 ms shift of the tick-frame mean was seen.
DEFAULT_MAX_LOAD_PER_CORE = 0.25
# macOS's levels: 1 normal, 2 warning, 4 critical. Anything above normal means the system is
# already compressing or paging, which a frame time would show.
DEFAULT_MAX_MEMORY_LEVEL = 1
DEFAULT_TIMEOUT_SECONDS = 300.0
DEFAULT_INTERVAL_SECONDS = 10.0
TOP_PROCESSES = 5
MEMORY_LEVEL_NAMES = {1: "normal", 2: "warning", 4: "critical"}


@dataclass
class Process:
    cpu_percent: float
    pid: int
    name: str
    godot: bool


@dataclass
class Reading:
    load_1min: float
    cores: int
    memory_level: int | None
    memory_free_percent: int | None
    processes: list[Process] = field(default_factory=list)
    taken_at: float = 0.0

    @property
    def load_per_core(self) -> float:
        return self.load_1min / max(self.cores, 1)

    @property
    def godot_cpu_percent(self) -> float:
        return sum(p.cpu_percent for p in self.processes if p.godot)


@dataclass
class Thresholds:
    max_load_per_core: float = DEFAULT_MAX_LOAD_PER_CORE
    max_memory_level: int = DEFAULT_MAX_MEMORY_LEVEL


def reasons_busy(reading: Reading, limits: Thresholds) -> list[str]:
    """Why the machine is busy; empty when it is quiet."""
    reasons: list[str] = []
    if reading.load_per_core > limits.max_load_per_core:
        reasons.append(
            f"CPU load {reading.load_1min:.2f} on {reading.cores} cores is "
            f"{reading.load_per_core:.2f} per core, above {limits.max_load_per_core:.2f}"
        )
    if reading.memory_level is not None and reading.memory_level > limits.max_memory_level:
        name = MEMORY_LEVEL_NAMES.get(reading.memory_level, str(reading.memory_level))
        reasons.append(
            f"memory pressure is {name} (level {reading.memory_level}), above level {limits.max_memory_level}"
        )
    return reasons


def parse_processes(text: str, limit: int = TOP_PROCESSES) -> list[Process]:
    """The first lines of `ps -Ao pcpu=,pid=,comm= -r` (busiest first)."""
    found: list[Process] = []
    for line in text.splitlines():
        match = re.match(r"\s*([0-9.]+)\s+(\d+)\s+(.+?)\s*$", line)
        if match is None:
            continue
        name = match.group(3).rsplit("/", 1)[-1]
        found.append(Process(float(match.group(1)), int(match.group(2)), name, "godot" in name.lower()))
        if len(found) == limit:
            break
    return found


def parse_free_percent(text: str) -> int | None:
    match = re.search(r"free percentage:\s*(\d+)%", text)
    return int(match.group(1)) if match else None


def _run(*command: str) -> str | None:
    try:
        done = subprocess.run(command, capture_output=True, text=True, timeout=20, check=False)
    except OSError, subprocess.SubprocessError:
        return None
    return done.stdout if done.returncode == 0 else None


def take_reading() -> Reading:
    level_text = _run("sysctl", "-n", "kern.memorystatus_vm_pressure_level")
    level = int(level_text.strip()) if level_text and level_text.strip().isdigit() else None
    free_text = _run("memory_pressure")
    ps_text = _run("ps", "-Ao", "pcpu=,pid=,comm=", "-r") or ""
    return Reading(
        load_1min=os.getloadavg()[0],
        cores=os.cpu_count() or 1,
        memory_level=level,
        memory_free_percent=parse_free_percent(free_text) if free_text else None,
        processes=parse_processes(ps_text),
        taken_at=time.time(),
    )


def describe(reading: Reading, busy: list[str]) -> str:
    level = reading.memory_level
    memory = "unknown (no sysctl)" if level is None else MEMORY_LEVEL_NAMES.get(level, str(level))
    if reading.memory_free_percent is not None:
        memory += f", {reading.memory_free_percent}% free"
    lines = [
        f"load {reading.load_1min:.2f} on {reading.cores} cores "
        f"({reading.load_per_core:.2f} per core); memory pressure {memory}",
        "top CPU: "
        + (
            ", ".join(f"{p.name}{' [godot]' if p.godot else ''} {p.cpu_percent:.0f}%" for p in reading.processes)
            or "unavailable"
        ),
    ]
    if reading.godot_cpu_percent > 0:
        lines.append(f"Godot processes in the top: {reading.godot_cpu_percent:.0f}% CPU together")
    lines.append("BUSY: " + "; ".join(busy) if busy else "quiet")
    return "\n".join(lines)


def to_json(reading: Reading, limits: Thresholds, busy: list[str]) -> dict[str, Any]:
    return {
        **asdict(reading),
        "load_per_core": round(reading.load_per_core, 3),
        "max_load_per_core": limits.max_load_per_core,
        "max_memory_level": limits.max_memory_level,
        "quiet": not busy,
        "busy_reasons": busy,
    }


USAGE_EXAMPLE = "tools/machine-quiet.py --wait --timeout 600 --record run.machine.json"


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="tools/machine-quiet.py",
        description=(
            "Report the machine's CPU load and memory pressure and say whether it is quiet "
            "enough for a frame-timing measurement. Warns when busy and exits 0 unless --strict; "
            "usage errors exit 2."
        ),
        epilog="example: " + USAGE_EXAMPLE,
    )
    parser.add_argument(
        "--wait",
        action="store_true",
        help="wait until the machine is quiet, up to --timeout, then carry on with the warning",
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=DEFAULT_TIMEOUT_SECONDS,
        metavar="SECONDS",
        help=f"how long --wait waits before giving up (default {DEFAULT_TIMEOUT_SECONDS:.0f})",
    )
    parser.add_argument(
        "--interval",
        type=float,
        default=DEFAULT_INTERVAL_SECONDS,
        metavar="SECONDS",
        help=f"seconds between readings under --wait (default {DEFAULT_INTERVAL_SECONDS:.0f})",
    )
    parser.add_argument(
        "--max-load-per-core",
        type=float,
        default=DEFAULT_MAX_LOAD_PER_CORE,
        metavar="N",
        help=(
            "busy above this 1-minute load average per logical core "
            f"(default {DEFAULT_MAX_LOAD_PER_CORE}: a load of 2.0 on 8 cores)"
        ),
    )
    parser.add_argument(
        "--max-memory-level",
        type=int,
        choices=(1, 2, 4),
        default=DEFAULT_MAX_MEMORY_LEVEL,
        metavar="LEVEL",
        help="busy above this macOS memory pressure level: 1 normal, 2 warning, 4 critical "
        f"(default {DEFAULT_MAX_MEMORY_LEVEL})",
    )
    parser.add_argument("--strict", action="store_true", help="exit 1 when the machine is busy (default: exit 0)")
    parser.add_argument("--json", action="store_true", help="print the reading as one JSON object")
    parser.add_argument(
        "--record",
        type=Path,
        metavar="FILE",
        help="also write the final reading as JSON to FILE, to sit beside a measurement's numbers",
    )
    return parser


class _Parser(argparse.ArgumentParser):
    def error(self, message: str) -> NoReturn:
        self.print_usage(sys.stderr)
        sys.stderr.write(f"{self.prog}: error: {message}\n")
        raise SystemExit(2)


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    parser.__class__ = _Parser  # usage errors exit 2, which is also what the help test expects
    args = parser.parse_args(argv)
    if args.timeout < 0 or args.interval <= 0 or args.max_load_per_core <= 0:
        parser.error("--timeout must be >= 0, --interval and --max-load-per-core above 0")
    limits = Thresholds(args.max_load_per_core, args.max_memory_level)
    deadline = time.monotonic() + args.timeout
    while True:
        reading = take_reading()
        busy = reasons_busy(reading, limits)
        if not busy or not args.wait or time.monotonic() + args.interval > deadline:
            break
        sys.stderr.write(f"machine-quiet: busy, waiting: {'; '.join(busy)}\n")
        time.sleep(args.interval)
    if args.json:
        print(json.dumps(to_json(reading, limits, busy)))
    else:
        print(describe(reading, busy))
    if args.record is not None:
        args.record.write_text(json.dumps(to_json(reading, limits, busy), indent=2) + "\n")
    if busy:
        waited = f" after waiting {args.timeout:.0f}s" if args.wait else ""
        sys.stderr.write(
            f"machine-quiet: WARNING: the machine is busy{waited} ({'; '.join(busy)}); a "
            "measurement taken now is not comparable with one taken quiet\n"
        )
    return 1 if busy and args.strict else 0


if __name__ == "__main__":
    sys.exit(main())
