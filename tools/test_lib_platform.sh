#!/usr/bin/env bash
# Exercises tools/lib_platform.sh, the one place the macOS and Linux answers live, and
# tools/machine-figures.sh, which prints the machine's memory and storage through it.
#
#   tools/test_lib_platform.sh
#
# What it asserts, on any host (CI's ubuntu runner and a Mac alike), by faking the platform with
# a stub uname, NAPPY_PLATFORM and stub commands on PATH that record the arguments they get:
#   - platform_name follows uname, NAPPY_PLATFORM wins, and an unknown host is answered as Linux
#   - the Godot binary: the environment's GODOT wins over machine.env, which wins over the
#     platform's default; macOS's default is the application bundle; Linux's is godot, godot4 or
#     Godot on PATH, then ~/.local/bin, then the bare word; machine.env is parsed in each form it
#     documents and never sourced; a key it does not read is refused
#   - in-place sed, a file's size and modification time, and the memory figures ask each platform
#     for its own commands (the argument lists are asserted), and the host's own branch is also
#     run for real
#   - tools/machine-figures.sh prints the five figures for each platform and refuses what it does
#     not understand
#   - no tool outside the layer names macOS's Godot path, calls BSD's stat or sed -i, or branches
#     on Darwin itself
#
# Needs nothing but bash and the scripts under test. Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

usage() {
    cat <<'EOF'
usage: tools/test_lib_platform.sh [--help|-h]

Exercises tools/lib_platform.sh (the platform layer: Godot, in-place sed, stat, memory, disk) for
macOS and for Linux with stub commands, and tools/machine-figures.sh. Takes no arguments besides
--help/-h.

  tools/test_lib_platform.sh
EOF
}

for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
        *)
            echo "unknown option: $arg" >&2
            echo >&2
            usage >&2
            exit 2
            ;;
    esac
done

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# The host's own PATH after the stubs, minus any godot a developer has installed.
base_path="/usr/bin:/bin:/usr/sbin:/sbin"
checks=0
failures=0
ok() { checks=$((checks + 1)); echo "ok   $1"; }
fail() { checks=$((checks + 1)); failures=$((failures + 1)); echo "FAIL $1" >&2; }
# same LABEL EXPECTED ACTUAL
same() {
    if [[ "$2" == "$3" ]]; then ok "$1"; else fail "$1: expected [$2], got [$3]"; fi
}
# A function of the layer in a subshell of its own, with the variables given as NAME=value words.
# lay NAME=value... -- function args...
lay() {
    local assignments=() assignment
    while [[ "$1" != -- ]]; do assignments+=("$1"); shift; done
    shift
    (
        for assignment in ${assignments[@]+"${assignments[@]}"}; do export "$assignment"; done
        source "$root/tools/lib_platform.sh"
        "$@"
    )
}

# A stub that records its own arguments, one line, '|' after each, in $dir/$name.args.
recorder() {
    local dir="$work/$1" name="$2"
    mkdir -p "$dir"
    printf '#!/bin/sh\nfor a in "$@"; do printf "%%s|" "$a"; done > "%s/%s.args"\n' "$dir" "$name" > "$dir/$name"
    chmod +x "$dir/$name"
}

# --- platform_name -------------------------------------------------------------------------------
for host in Darwin Linux FreeBSD; do
    mkdir -p "$work/uname-$host"
    printf '#!/bin/sh\necho %s\n' "$host" > "$work/uname-$host/uname"
    chmod +x "$work/uname-$host/uname"
done
same "platform_name follows uname: Darwin" darwin "$(lay PATH="$work/uname-Darwin:$base_path" -- platform_name)"
same "platform_name follows uname: Linux" linux "$(lay PATH="$work/uname-Linux:$base_path" -- platform_name)"
same "platform_name answers an unknown host as Linux" linux "$(lay PATH="$work/uname-FreeBSD:$base_path" -- platform_name)"
same "NAPPY_PLATFORM=darwin wins over uname" darwin "$(lay PATH="$work/uname-Linux:$base_path" NAPPY_PLATFORM=darwin -- platform_name)"
same "NAPPY_PLATFORM=linux wins over uname" linux "$(lay PATH="$work/uname-Darwin:$base_path" NAPPY_PLATFORM=linux -- platform_name)"

# --- the Godot binary -----------------------------------------------------------------------------
no_env="$work/no-machine.env"
mac_godot="/Applications/Godot.app/Contents/MacOS/Godot"
same "macOS's default is the application bundle" "$mac_godot" \
    "$(lay NAPPY_PLATFORM=darwin NAPPY_MACHINE_ENV="$no_env" GODOT= -- platform_godot)"
same "GODOT in the environment wins" /env/godot \
    "$(lay NAPPY_PLATFORM=darwin NAPPY_MACHINE_ENV="$no_env" GODOT=/env/godot -- platform_godot)"

env_file="$work/machine.env"
godot_from_file() {
    printf '%s\n' "$1" > "$env_file"
    lay NAPPY_PLATFORM=darwin NAPPY_MACHINE_ENV="$env_file" GODOT= HOME=/home/someone -- platform_godot
}
same "machine.env: a bare value" /m/godot "$(godot_from_file 'GODOT=/m/godot')"
same "machine.env: export and double quotes keep a space" "/m/with space/godot" "$(godot_from_file 'export GODOT="/m/with space/godot"')"
same "machine.env: single quotes" /m/godot "$(godot_from_file "GODOT='/m/godot'")"
same "machine.env: a leading ~/ is the home" /home/someone/g/Godot "$(godot_from_file 'GODOT=~/g/Godot')"
same "machine.env: a leading HOME variable is the home" /home/someone/g/Godot "$(godot_from_file 'GODOT=$HOME/g/Godot')"
same "machine.env: an empty value is no value" "$mac_godot" "$(godot_from_file 'GODOT=')"
same "machine.env: a comment names nothing" "$mac_godot" "$(godot_from_file '# GODOT=/m/godot')"
same "machine.env: another key is not read" "$mac_godot" "$(godot_from_file 'OTHER=/m/godot')"
printf '%s\n' 'GODOT=/first' '# note' 'GODOT=/last' > "$env_file"
same "machine.env: the last assignment wins" /last \
    "$(lay NAPPY_PLATFORM=darwin NAPPY_MACHINE_ENV="$env_file" GODOT= -- platform_godot)"
printf '%s\n' 'GODOT=/from/file' > "$env_file"
same "machine.env: GODOT in the environment still wins" /env/godot \
    "$(lay NAPPY_PLATFORM=darwin NAPPY_MACHINE_ENV="$env_file" GODOT=/env/godot -- platform_godot)"
printf '%s\n' 'GODOT=$(touch '"$work"'/executed)' > "$env_file"
lay NAPPY_MACHINE_ENV="$env_file" GODOT= -- platform_godot > /dev/null
if [[ ! -e "$work/executed" ]]; then ok "machine.env is parsed, never executed"; else fail "machine.env was executed"; fi
lay NAPPY_MACHINE_ENV="$env_file" -- platform_machine_setting NOT_A_KEY > /dev/null 2>&1
same "machine.env: a key the layer does not read is refused (exit 2)" 2 "$?"
same "the default file is under XDG_CONFIG_HOME" "$work/xdg/nappy/machine.env" \
    "$(lay XDG_CONFIG_HOME="$work/xdg" NAPPY_MACHINE_ENV= -- platform_machine_env_file)"
same "the default file is under ~/.config without XDG_CONFIG_HOME" "$work/home/.config/nappy/machine.env" \
    "$(lay HOME="$work/home" XDG_CONFIG_HOME= NAPPY_MACHINE_ENV= -- platform_machine_env_file)"

mkdir -p "$work/home-empty" "$work/path-godot" "$work/path-godot4" "$work/home-local/.local/bin"
printf '#!/bin/sh\n' > "$work/path-godot/godot"; chmod +x "$work/path-godot/godot"
printf '#!/bin/sh\n' > "$work/path-godot4/godot4"; chmod +x "$work/path-godot4/godot4"
printf '#!/bin/sh\n' > "$work/home-local/.local/bin/godot"; chmod +x "$work/home-local/.local/bin/godot"
linux="NAPPY_PLATFORM=linux"
same "Linux's default is godot on PATH" "$work/path-godot/godot" \
    "$(lay $linux HOME="$work/home-empty" PATH="$work/path-godot:$base_path" -- platform_godot_default)"
same "Linux's default is godot4 on PATH" "$work/path-godot4/godot4" \
    "$(lay $linux HOME="$work/home-empty" PATH="$work/path-godot4:$base_path" -- platform_godot_default)"
same "Linux's default is ~/.local/bin when PATH has none" "$work/home-local/.local/bin/godot" \
    "$(lay $linux HOME="$work/home-local" PATH="$base_path" -- platform_godot_default)"
same "Linux's default is the bare word godot when nothing is found" godot \
    "$(lay $linux HOME="$work/home-empty" PATH="$base_path" -- platform_godot_default)"

# --- in-place sed, stat -----------------------------------------------------------------------------
recorder sed-rec sed
lay NAPPY_PLATFORM=darwin PATH="$work/sed-rec:$base_path" -- platform_sed_inplace 's/a/b/' f.txt
same "macOS's in-place sed takes an empty suffix argument" '-i||s/a/b/|f.txt|' "$(cat "$work/sed-rec/sed.args")"
lay NAPPY_PLATFORM=linux PATH="$work/sed-rec:$base_path" -- platform_sed_inplace 's/a/b/' f.txt
same "Linux's in-place sed takes no suffix argument" '-i|s/a/b/|f.txt|' "$(cat "$work/sed-rec/sed.args")"
printf 'alpha\n' > "$work/edit.txt"
lay -- platform_sed_inplace 's/alpha/beta/' "$work/edit.txt"
same "the host's in-place sed edits the file" beta "$(cat "$work/edit.txt")"
same "the host's in-place sed leaves no backup beside it" 1 "$(ls "$work" | grep -c '^edit.txt')"

recorder stat-rec stat
lay NAPPY_PLATFORM=darwin PATH="$work/stat-rec:$base_path" -- platform_file_mtime f
same "macOS's mtime is stat -f %m" '-f|%m|f|' "$(cat "$work/stat-rec/stat.args")"
lay NAPPY_PLATFORM=linux PATH="$work/stat-rec:$base_path" -- platform_file_mtime f
same "Linux's mtime is stat -c %Y" '-c|%Y|f|' "$(cat "$work/stat-rec/stat.args")"
lay NAPPY_PLATFORM=darwin PATH="$work/stat-rec:$base_path" -- platform_file_size f
same "macOS's size is stat -f %z" '-f|%z|f|' "$(cat "$work/stat-rec/stat.args")"
lay NAPPY_PLATFORM=linux PATH="$work/stat-rec:$base_path" -- platform_file_size f
same "Linux's size is stat -c %s" '-c|%s|f|' "$(cat "$work/stat-rec/stat.args")"
printf 'five\n' > "$work/sized.txt"
TZ=UTC touch -t 200001010000 "$work/sized.txt"
same "the host's file size" 5 "$(lay -- platform_file_size "$work/sized.txt")"
same "the host's file mtime" 946684800 "$(lay -- platform_file_mtime "$work/sized.txt")"

# --- memory, swap, disk ------------------------------------------------------------------------------
meminfo="$work/meminfo"
printf '%s\n' 'MemTotal:       16384000 kB' 'MemFree:         1024000 kB' 'MemAvailable:    8192000 kB' \
    'SwapTotal:       4194304 kB' 'SwapFree:        3145728 kB' > "$meminfo"
same "Linux's total memory is MemTotal" 16000 "$(lay $linux PLATFORM_MEMINFO="$meminfo" -- platform_mem_total_mb)"
same "Linux's free memory is MemAvailable" 8000 "$(lay $linux PLATFORM_MEMINFO="$meminfo" -- platform_mem_free_mb)"
same "Linux's swap is SwapTotal less SwapFree, then SwapTotal" "1024 4096" "$(lay $linux PLATFORM_MEMINFO="$meminfo" -- platform_swap_mb)"
lay $linux PLATFORM_MEMINFO="$work/no-such-meminfo" -- platform_mem_free_mb > /dev/null 2>&1
same "Linux with no /proc/meminfo has no figure (exit 1)" 1 "$?"

mkdir -p "$work/mac-mem"
printf '%s\n' 'Mach Virtual Memory Statistics: (page size of 16384 bytes)' 'Pages free:                               1024.' \
    'Pages active:                             5000.' 'Pages inactive:                           2048.' \
    'Pages speculative:                        1024.' > "$work/mac-mem/vm_stat.out"
printf '#!/bin/sh\ncat "%s/vm_stat.out"\n' "$work/mac-mem" > "$work/mac-mem/vm_stat"
cat > "$work/mac-mem/sysctl" <<'EOF'
#!/bin/sh
case "$2" in
    hw.memsize) echo 17179869184 ;;
    vm.swapusage) echo "total = 2048.00M  used = 1024.50M  free = 1023.50M  (encrypted)" ;;
    *) exit 1 ;;
esac
EOF
chmod +x "$work/mac-mem/vm_stat" "$work/mac-mem/sysctl"
mac="NAPPY_PLATFORM=darwin PATH=$work/mac-mem:$base_path"
same "macOS's free memory is free + inactive + speculative pages" 64 "$(lay $mac -- platform_mem_free_mb)"
same "macOS's total memory is hw.memsize" 16384 "$(lay $mac -- platform_mem_total_mb)"
same "macOS's swap is vm.swapusage" "1024 2048" "$(lay $mac -- platform_swap_mb)"

rss="$(lay -- platform_rss_mb $$)"
if [[ "$rss" =~ ^[0-9]+$ && "$rss" -gt 0 ]]; then ok "the host's resident size of this shell is a positive number ($rss MiB)"; else fail "rss was [$rss]"; fi
lay -- platform_rss_mb 999999 > /dev/null 2>&1
same "a process that is not there has no resident size (exit 1)" 1 "$?"
disk="$(lay -- platform_disk_free_mb "$work")"
if [[ "$disk" =~ ^[0-9]+$ && "$disk" -gt 0 ]]; then ok "the host's free disk is a positive number ($disk MiB)"; else fail "disk was [$disk]"; fi

# The nearest ancestor by command name: an outer bash runs an inner one, and the inner one asks.
nested="$(bash -c 'echo $$; bash -c "source '"$root"'/tools/lib_platform.sh; platform_ancestor_pid bash"; echo done' | head -2 | tr '\n' ' ')"
set -- $nested
same "the nearest ancestor of a command name is found" "$1" "$2"
lay -- platform_ancestor_pid no-such-command-name > /dev/null 2>&1
same "no ancestor of that name (exit 1)" 1 "$?"

# --- tools/machine-figures.sh -----------------------------------------------------------------------
fig="$root/tools/machine-figures.sh"
out="$("$fig" --help 2>&1)"; status=$?
same "machine-figures.sh --help exits 0" 0 "$status"
if [[ "$out" == *usage:* ]]; then ok "machine-figures.sh --help prints usage"; else fail "machine-figures.sh --help printed no usage"; fi
"$fig" -h > /dev/null 2>&1; same "machine-figures.sh -h exits 0" 0 "$?"
for bad in "--bogus" "stray" "--pid" "--path" "--pid abc" "--path $work/no-such-folder"; do
    # shellcheck disable=SC2086
    out="$("$fig" $bad 2>&1)"; status=$?
    same "machine-figures.sh $bad exits 2" 2 "$status"
    if [[ -n "$out" ]]; then ok "machine-figures.sh $bad says why"; else fail "machine-figures.sh $bad said nothing"; fi
done
lines="$(NAPPY_PLATFORM=linux PLATFORM_MEMINFO="$meminfo" "$fig" --pid $$ --path "$work")"
same "machine-figures.sh on Linux: platform" "platform: linux" "$(sed -n 1p <<<"$lines")"
if [[ "$(sed -n 2p <<<"$lines")" =~ ^session:\ [0-9]+\ MiB\ resident\ \(pid\ $$\)$ ]]; then ok "machine-figures.sh on Linux: session"; else fail "session line: $(sed -n 2p <<<"$lines")"; fi
same "machine-figures.sh on Linux: memory" "memory: 8000 MiB free of 16000 MiB" "$(sed -n 3p <<<"$lines")"
same "machine-figures.sh on Linux: swap" "swap: 1024 MiB used of 4096 MiB" "$(sed -n 4p <<<"$lines")"
if [[ "$(sed -n 5p <<<"$lines")" == "disk: "*" MiB free on the volume of $work" ]]; then ok "machine-figures.sh on Linux: disk"; else fail "disk line: $(sed -n 5p <<<"$lines")"; fi
lines="$(NAPPY_PLATFORM=darwin PATH="$work/mac-mem:$PATH" "$fig" --pid $$ --path "$work")"
same "machine-figures.sh on macOS: platform" "platform: darwin" "$(sed -n 1p <<<"$lines")"
same "machine-figures.sh on macOS: memory" "memory: 64 MiB free of 16384 MiB" "$(sed -n 3p <<<"$lines")"
same "machine-figures.sh on macOS: swap" "swap: 1024 MiB used of 2048 MiB" "$(sed -n 4p <<<"$lines")"
lines="$(NAPPY_PLATFORM=linux PLATFORM_MEMINFO="$work/no-such-meminfo" "$fig" --pid 999999 --path "$work")"; status=$?
same "machine-figures.sh with nothing to read still exits 0" 0 "$status"
same "machine-figures.sh names a missing process" "session: unavailable (no process 999999)" "$(sed -n 2p <<<"$lines")"
same "machine-figures.sh names a missing memory figure" "memory: unavailable" "$(sed -n 3p <<<"$lines")"
same "machine-figures.sh names a missing swap figure" "swap: unavailable" "$(sed -n 4p <<<"$lines")"

# --- nothing outside the layer answers for a platform -----------------------------------------------------
# The tools/ files that are neither the layer nor a test (a test may name a platform's path as its fixture).
outside() { ls tools/*.sh tools/*.py | grep -v -e '^tools/lib_platform\.' -e '^tools/test_'; }
stray="$(outside | xargs grep -nF -e "$mac_godot" || true)"
same "no tool names macOS's Godot path but the layer" "" "$stray"
stray="$(outside | xargs grep -nE -e 'stat -f |sed -i ?'"''" || true)"
same "no tool calls BSD's stat or sed -i itself" "" "$stray"
stray="$(outside | xargs grep -nE -e '^[[:space:]]*Darwin\)' || true)"
same "no tool branches on Darwin itself" "" "$stray"

echo
echo "$checks checks, $failures failed"
[[ "$failures" -eq 0 ]]
