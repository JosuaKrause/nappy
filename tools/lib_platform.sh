#!/usr/bin/env bash
# The platform layer: every answer that differs between macOS and Linux (WSL included) lives here,
# and a tool asks this file instead of testing `uname` or typing a macOS path itself. Not a
# script of its own -- `source` it:
#
#   source "$(dirname "${BASH_SOURCE[0]}")/lib_platform.sh"
#   GODOT="$(platform_godot)"
#
# **macOS keeps exactly the answers it always had.** Linux gets the equivalents. A host that is
# neither (a BSD) is answered as Linux, which is what every `case` in tools/ did before this file.
# tools/lib_platform.py is the Python half, for the few answers a Python tool needs (the Godot
# binary, the environment a process it starts gets, the memory pressure of tools/machine-quiet.py);
# tools/test_lib_platform.py checks that the two read machine.env alike.
#
# What it answers:
#
#   platform_name                    darwin, or linux
#   platform_godot                   the Godot binary: $GODOT, else machine.env's GODOT, else the
#                                    platform's own default (below)
#   platform_godot_default           that default alone
#   platform_godot_data_dir          where Godot keeps its data (export templates, app_userdata)
#   platform_user_data_base          the folder a custom user:// folder is made in
#   platform_machine_setting KEY     one key of machine.env (below), failing when it is not set
#   platform_export_machine_env      exports each environment key machine.env sets (below); sourcing
#                                    this file calls it, so a tool needs no call of its own
#   platform_sed_inplace ARGS... FILE   sed -i, whose argument differs (BSD wants a suffix)
#   platform_file_mtime FILE         seconds since the epoch
#   platform_file_size FILE          bytes
#   platform_mem_total_mb, platform_mem_free_mb     the machine's memory, MiB; "free" is what can be
#                                    taken without paging (macOS: free + inactive + speculative
#                                    pages from vm_stat; Linux: MemAvailable)
#   platform_swap_mb                 "<used> <total>" MiB of swap
#   platform_rss_mb PID              a process's resident size, MiB
#   platform_ancestor_pid NAME       the nearest ancestor process whose command is NAME
#   platform_disk_free_mb PATH       the space free on the volume holding PATH, MiB
#
# **The one per-machine file.** What cannot be derived (where this machine's Godot is installed)
# is read from one optional, untracked file, never committed:
#
#   $NAPPY_MACHINE_ENV, else ${XDG_CONFIG_HOME:-$HOME/.config}/nappy/machine.env
#
# Plain `KEY=value` lines, `#` comments, an optional `export `, a value in single or double
# quotes or bare (the rest of the line, no trailing comment), a leading `~/` or `$HOME/` expanded,
# the last assignment of a key wins. It is parsed, never sourced, so a line that is not an
# assignment of a key below does nothing. The keys it reads (PLATFORM_MACHINE_KEYS):
#
#   GODOT    the path of the Godot binary (what `GODOT=/path tools/check.sh` says per run)
#
# and the environment keys (PLATFORM_ENV_KEYS), which a machine may need before Godot renders on
# its graphics hardware: a driver choice, a library path. Sourcing this file exports each of them
# that machine.env sets, so every process a tool starts has them:
#
#   GALLIUM_DRIVER, LD_LIBRARY_PATH, MESA_D3D12_DEFAULT_ADAPTER_NAME, MESA_LOADER_DRIVER_OVERRIDE,
#   LIBGL_ALWAYS_SOFTWARE
#
# A variable a person sets in the environment wins over the file, and the file over the default;
# for an environment key, "sets" means a non-empty value. Each machine keeps its own file, so the
# values one machine needs stay on it. A file looks like:
#
#   GODOT=~/godot/Godot_v4.7.2-stable_linux.x86_64
#   LIBGL_ALWAYS_SOFTWARE=1
#
# A tool that starts Godot sources this file (a shell tool) or takes `lib_platform.machine_environment()`
# as the `env` of the process it starts (a Python tool).
#
# Environment for tests and for faking another platform: NAPPY_PLATFORM (darwin, or anything else
# for Linux), NAPPY_MACHINE_ENV (the file), PLATFORM_MEMINFO (a /proc/meminfo stand-in).
#
# Bash 3.2-safe, like the rest of tools/.

PLATFORM_ENV_KEYS="GALLIUM_DRIVER LD_LIBRARY_PATH MESA_D3D12_DEFAULT_ADAPTER_NAME MESA_LOADER_DRIVER_OVERRIDE LIBGL_ALWAYS_SOFTWARE"
PLATFORM_MACHINE_KEYS="GODOT $PLATFORM_ENV_KEYS"
PLATFORM_DARWIN_GODOT="/Applications/Godot.app/Contents/MacOS/Godot"

platform_name() {
    case "${NAPPY_PLATFORM:-$(uname -s 2>/dev/null)}" in
        Darwin|darwin) printf '%s\n' darwin ;;
        *)             printf '%s\n' linux ;;
    esac
}

platform_machine_env_file() {
    printf '%s\n' "${NAPPY_MACHINE_ENV:-${XDG_CONFIG_HOME:-${HOME:-}/.config}/nappy/machine.env}"
}

# The value machine.env gives KEY, or exit 1 when the file or the key is not there.
platform_machine_setting() {
    local key="$1" file line value found=""
    case " $PLATFORM_MACHINE_KEYS " in
        *" $key "*) ;;
        *) echo "lib_platform: machine.env holds no key $key (it reads: $PLATFORM_MACHINE_KEYS)" >&2; return 2 ;;
    esac
    file="$(platform_machine_env_file)"
    [[ -f "$file" ]] || return 1
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line#export }"
        line="${line#"${line%%[![:space:]]*}"}"
        [[ "$line" == "$key="* ]] || continue
        value="${line#"$key="}"
        value="${value%"${value##*[![:space:]]}"}"
        case "$value" in
            \"*\") value="${value#\"}"; value="${value%\"}" ;;
            \'*\') value="${value#\'}"; value="${value%\'}" ;;
        esac
        found="$value"
    done < "$file"
    [[ -n "$found" ]] || return 1
    case "$found" in
        "~/"*)     found="$HOME/${found#\~/}" ;;
        '$HOME/'*) found="$HOME/${found#'$HOME/'}" ;;
    esac
    printf '%s\n' "$found"
}

# Exports each PLATFORM_ENV_KEYS key machine.env sets and the environment does not.
platform_export_machine_env() {
    local key value
    for key in $PLATFORM_ENV_KEYS; do
        [[ -z "${!key:-}" ]] || continue
        if value="$(platform_machine_setting "$key")"; then
            export "$key=$value"
        fi
    done
    return 0
}
platform_export_machine_env

# macOS: the application bundle, whether or not it is installed. Linux: godot, godot4 or Godot on
# PATH, else one in ~/.local/bin, else the bare word godot, which the tool's own "not found" names.
platform_godot_default() {
    local name found
    if [[ "$(platform_name)" == darwin ]]; then
        printf '%s\n' "$PLATFORM_DARWIN_GODOT"
        return 0
    fi
    for name in godot godot4 Godot; do
        if found="$(command -v "$name" 2>/dev/null)" && [[ -n "$found" ]]; then
            printf '%s\n' "$found"
            return 0
        fi
    done
    for name in godot godot4 Godot; do
        if [[ -x "$HOME/.local/bin/$name" ]]; then
            printf '%s\n' "$HOME/.local/bin/$name"
            return 0
        fi
    done
    printf '%s\n' godot
}

platform_godot() {
    local value
    if [[ -n "${GODOT:-}" ]]; then
        printf '%s\n' "$GODOT"
    elif value="$(platform_machine_setting GODOT)"; then
        printf '%s\n' "$value"
    else
        platform_godot_default
    fi
}

platform_godot_data_dir() {
    if [[ "$(platform_name)" == darwin ]]; then
        printf '%s\n' "$HOME/Library/Application Support/Godot"
    else
        printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}/godot"
    fi
}

platform_user_data_base() {
    if [[ "$(platform_name)" == darwin ]]; then
        printf '%s\n' "$HOME/Library/Application Support"
    else
        printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}"
    fi
}

# platform_sed_inplace SED_ARGS... FILE: BSD sed takes the backup suffix as a separate argument
# (an empty one for none), GNU sed takes none.
platform_sed_inplace() {
    if [[ "$(platform_name)" == darwin ]]; then
        sed -i '' "$@"
    else
        sed -i "$@"
    fi
}

platform_file_mtime() {
    if [[ "$(platform_name)" == darwin ]]; then
        stat -f %m "$1"
    else
        stat -c %Y "$1"
    fi
}

platform_file_size() {
    if [[ "$(platform_name)" == darwin ]]; then
        stat -f %z "$1"
    else
        stat -c %s "$1"
    fi
}

# What the memory functions read on Linux; PLATFORM_MEMINFO stands in for it in a test.
platform_meminfo_file() {
    printf '%s\n' "${PLATFORM_MEMINFO:-/proc/meminfo}"
}

# platform_meminfo_mb FIELD: a /proc/meminfo field (kB) as MiB.
platform_meminfo_mb() {
    [[ -r "$(platform_meminfo_file)" ]] || return 1
    awk -v field="$1:" '$1 == field { printf "%d\n", $2 / 1024; found = 1 } END { exit found ? 0 : 1 }' \
        "$(platform_meminfo_file)"
}

platform_mem_total_mb() {
    if [[ "$(platform_name)" == darwin ]]; then
        sysctl -n hw.memsize | awk '{ printf "%d\n", $1 / 1048576 }'
    else
        platform_meminfo_mb MemTotal
    fi
}

platform_mem_free_mb() {
    if [[ "$(platform_name)" == darwin ]]; then
        vm_stat | awk '
            /page size of/ { for (i = 1; i <= NF; i++) if ($i == "of") size = $(i + 1) }
            /^Pages (free|inactive|speculative):/ { pages += $NF }
            END { if (!size) exit 1; printf "%d\n", pages * size / 1048576 }'
    else
        platform_meminfo_mb MemAvailable
    fi
}

platform_swap_mb() {
    if [[ "$(platform_name)" == darwin ]]; then
        # "total = 2048.00M  used = 1024.00M  free = 1024.00M  (encrypted)"
        sysctl -n vm.swapusage | awk '{
            for (i = 1; i <= NF; i++) { if ($i == "total") total = $(i + 2); if ($i == "used") used = $(i + 2) }
            printf "%d %d\n", used + 0, total + 0 }'
    else
        local total free
        total="$(platform_meminfo_mb SwapTotal)" || return 1
        free="$(platform_meminfo_mb SwapFree)" || return 1
        printf '%d %d\n' $((total - free)) "$total"
    fi
}

platform_rss_mb() {
    ps -o rss= -p "$1" 2>/dev/null | awk 'NF { printf "%d\n", $1 / 1024; found = 1 } END { exit found ? 0 : 1 }'
}

# The nearest ancestor of this shell whose command's basename is $1, or exit 1.
platform_ancestor_pid() {
    local pid="$$" command
    while [[ -n "$pid" && "$pid" -gt 1 ]]; do
        pid="$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')"
        [[ -n "$pid" && "$pid" -gt 1 ]] || return 1
        command="$(ps -o comm= -p "$pid" 2>/dev/null)"
        if [[ "${command##*/}" == "$1" ]]; then
            printf '%s\n' "$pid"
            return 0
        fi
    done
    return 1
}

platform_disk_free_mb() {
    df -Pk "$1" 2>/dev/null | awk 'NR == 2 { printf "%d\n", $4 / 1024; found = 1 } END { exit found ? 0 : 1 }'
}
