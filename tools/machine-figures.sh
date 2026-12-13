#!/usr/bin/env bash
# The memory and storage figures the orchestrator's periodic machine check reads, as one command
# on macOS and on Linux (WSL included): this session's process memory, the memory free, the swap
# in use and the disk free. Every platform difference is lib_platform.sh's.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/lib_platform.sh
source "$root/tools/lib_platform.sh"

usage() {
    cat <<'EOF'
usage: tools/machine-figures.sh [--help|-h] [--pid PID] [--path DIR]

Prints the machine's memory and storage figures, one line each, in MiB:

  platform  darwin or linux
  session   the resident size of this session's process: the nearest ancestor of this command
            called claude, or --pid PID's
  memory    what is free without paging (macOS: free + inactive + speculative pages; Linux:
            MemAvailable), of the machine's total
  swap      what is in use, of the swap there is
  disk      what is free on the volume holding --path DIR (default: this checkout)

A figure the machine cannot give reads "unavailable" and the tool still exits 0. Which
platform's commands are asked follows lib_platform.sh (NAPPY_PLATFORM fakes the other one).

  tools/machine-figures.sh
  tools/machine-figures.sh --pid 4242 --path ~
EOF
}

pid="" path="$root"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --pid|--path)
            if [[ $# -lt 2 ]]; then
                echo "tools/machine-figures.sh: $1 needs a value" >&2
                echo >&2
                usage >&2
                exit 2
            fi
            if [[ "$1" == --pid ]]; then pid="$2"; else path="$2"; fi
            shift 2
            ;;
        *)
            echo "tools/machine-figures.sh: unrecognized argument: $1" >&2
            echo >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ -n "$pid" && ! "$pid" =~ ^[0-9]+$ ]]; then
    echo "tools/machine-figures.sh: --pid wants a process number, got: $pid" >&2
    exit 2
fi
if [[ ! -d "$path" ]]; then
    echo "tools/machine-figures.sh: --path is not a folder: $path" >&2
    exit 2
fi

echo "platform: $(platform_name)"

[[ -n "$pid" ]] || pid="$(platform_ancestor_pid claude)" || pid=""
if [[ -z "$pid" ]]; then
    echo "session: unavailable (no ancestor process called claude; name one with --pid)"
elif rss="$(platform_rss_mb "$pid")"; then
    echo "session: $rss MiB resident (pid $pid)"
else
    echo "session: unavailable (no process $pid)"
fi

if free="$(platform_mem_free_mb)" && total="$(platform_mem_total_mb)"; then
    echo "memory: $free MiB free of $total MiB"
else
    echo "memory: unavailable"
fi

if swap="$(platform_swap_mb)"; then
    set -- $swap
    echo "swap: $1 MiB used of $2 MiB"
else
    echo "swap: unavailable"
fi

if disk="$(platform_disk_free_mb "$path")"; then
    echo "disk: $disk MiB free on the volume of $path"
else
    echo "disk: unavailable"
fi
