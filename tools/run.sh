#!/usr/bin/env bash
# Play the game. Everything you pass is forwarded to the game as a dev flag.
#
#   tools/run.sh                        # a fresh run
#   tools/run.sh --seed 12345           # a specific city
#   tools/run.sh --day 9 --overview     # look at act III from above
#
# See README.md for the full flag list and what each flag means. --help/-h prints the shape of
# every flag this accepts and exits before anything else happens; an unknown flag, one missing
# its value, or a stray word is rejected the same way, on stderr, before Godot is launched.
set -euo pipefail

# shellcheck source=tools/lib_platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib_platform.sh"
GODOT="$(platform_godot)"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/lib_dev_flags.sh
source "$PROJECT_DIR/tools/lib_dev_flags.sh"
# shellcheck source=tools/lib_disk_headroom.sh
source "$PROJECT_DIR/tools/lib_disk_headroom.sh"
# shellcheck source=tools/lib_quiet_machine.sh
source "$PROJECT_DIR/tools/lib_quiet_machine.sh"

usage() {
    cat <<EOF
usage: tools/run.sh [--help|-h] [dev flags...]

Play the game. Everything after the script name is forwarded to the game as a dev flag --
gated behind a debug build, so it does nothing at all in an exported release. See README.md's
"Dev flags" section for what each one means; the shapes below are read live out of
src/dev/dev_flags.gd's own DEV_FLAG_TABLE, so this list cannot go stale on its own.

  tools/run.sh --seed 12345
  tools/run.sh --day 9 --overview
  tools/run.sh -- --debug --spikes    # a bare -- as the first argument is accepted and dropped

flags:
$(dev_flag_usage_lines)
EOF
}

for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
    esac
done

# A bare `--` as the first argument -- the end-of-options marker Godot's own command line uses
# (`godot --path . -- --seed 1`) and the form the docs quote -- is accepted and dropped, so a
# habit carried over from launching the engine by hand is not an "unknown dev flag". It means
# what it means everywhere else: everything after it is a forwarded flag, so it is only legal
# here at the front, and a `--` anywhere later is rejected like any other unknown word. Godot
# gets exactly one `--`, the one this script puts in front of the flags.
if [[ $# -gt 0 && "$1" == "--" ]]; then
    shift
fi

if [[ $# -gt 0 ]] && ! validate_dev_flags "$@"; then
    echo >&2
    usage >&2
    exit 1
fi

if ! reject_route_with_screenshot "$@"; then
    exit 1
fi

if ! reject_input_flag_without_carrier live "$@"; then
    exit 1
fi

if [[ ! -x "$GODOT" ]]; then
    echo "godot not found at $GODOT" >&2
    echo "install Godot 4.7, or point GODOT at your binary:" >&2
    echo "  GODOT=/path/to/Godot tools/run.sh" >&2
    exit 127
fi

# This execs the binary straight at the project with no import pass of its own, so a checkout
# whose .godot/global_script_class_cache.cfg predates a pulled class_name boots straight into
# 'Identifier "X" not declared in the current scope' -- that cache is how Godot knows a global
# class exists at all, and playing the game (unlike tools/check.sh's own --import) never rebuilds
# it. It is reachable from every `git pull` that adds a class_name, and from no gate: CI and
# check.sh both import from clean, which is exactly why check.sh is green on a tree that will not
# run.
#
# **So detect it here and fix it here, rather than printing an instruction.** The detection is
# cheap enough to pay on every run and the repair only happens when it is actually needed, so the
# common path is unchanged and the rare one just starts. check.sh imports through godot_import
# (tools/lib_godot_import.sh), which is what makes calling it from here safe.
#
# **The test is which classes are cached, not which files are newer.** A modification time says
# only that a script changed, which is what every ordinary edit does -- rebuilding on that would
# make "edit a script, play it" cost a full import every time. What actually breaks the boot is a
# `class_name` the cache has never heard of, and that is exactly checkable: every name declared in
# the tree must appear in the cache's own `"class": &"Name"` list. Costs a couple of greps and has
# no false positives.
CACHE="$PROJECT_DIR/.godot/global_script_class_cache.cfg"

# Names declared in the tree that the cache has never heard of, one per line; empty when the cache
# is current. A missing cache file counts as every name missing, which is the fresh-clone case.
missing_classes() {
    local declared
    declared=$(grep -rhE '^class_name [A-Za-z_][A-Za-z0-9_]*' \
            --include='*.gd' "$PROJECT_DIR/src" "$PROJECT_DIR/tests" \
        | awk '{print $2}' | sort -u)
    if [[ ! -f "$CACHE" ]]; then
        echo "$declared"
        return
    fi
    comm -23 <(echo "$declared") \
        <(grep -oE '"class": &"[A-Za-z_][A-Za-z0-9_]*"' "$CACHE" \
            | sed 's/.*&"//; s/"$//' | sort -u)
}

# The same shape for textures. Every `.import` sidecar in the tree is a repository file that
# names the imported copy it stands for under `.godot/imported/`, and that copy is exactly what a
# `git pull` cannot bring with it -- so a checkout whose classes all resolve can still fail to
# preload a texture, and a failed preload takes down every script that depends on the one that
# preloads it. Checked by listing what the sidecars promise against what is on disk, not by mtime,
# for the same reason as above: the question is whether a file exists, not whether it is new.
#
# Only the trees the game loads from, plus the project icon at the root. docs/evidence/ carries
# sidecars too and nothing preloads from it, so a pulled screenshot is not worth an import pass.
missing_imports() {
    grep -rhoE '^dest_files=\[.*\]' --include='*.import' "$PROJECT_DIR"/*.import \
            "$PROJECT_DIR/assets" "$PROJECT_DIR/src" "$PROJECT_DIR/scenes" 2>/dev/null \
        | grep -oE 'res://[^"]+' \
        | sort -u \
        | while read -r res; do
            [[ -e "$PROJECT_DIR/${res#res://}" ]] || echo "${res#res://.godot/imported/}"
        done
}

# The same shape again for the baked atlas pages, and for the same reason: a `git pull` that
# changes a picture leaves the pages on disk standing for the tree before it, and playing the
# game (unlike tools/check.sh) never rebakes them. `--check` answers out of the recorded source
# hashes in a fraction of a second and starts nothing, so the common path pays a hash sweep and
# the rare one repairs in place -- check.sh below bakes and then imports what the bake wrote.
atlases_stale=""
if ! "$PROJECT_DIR/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
    atlases_stale="yes"
fi

missing=$(missing_classes)
unimported=$(missing_imports)
if [[ -n "$missing" || -n "$unimported" || -n "$atlases_stale" ]]; then
    if [[ -n "$atlases_stale" ]]; then
        # `--check` exits non-zero by design; this reprint is the reason, not a failure.
        "$PROJECT_DIR/tools/bake-atlases.sh" --check >&2 || true
    fi
    if [[ -n "$missing" && -f "$CACHE" ]]; then
        echo "stale class cache: ${missing//$'\n'/, }" >&2
        echo "  declared in the tree but absent from ${CACHE#"$PROJECT_DIR"/}," >&2
        echo "  so every reference to them would fail to parse" >&2
    elif [[ -n "$missing" ]]; then
        echo "no class cache at ${CACHE#"$PROJECT_DIR"/}, so no global class resolves" >&2
    fi
    if [[ -n "$unimported" ]]; then
        echo "unimported textures: ${unimported//$'\n'/, }" >&2
        echo "  their .import sidecars are in the tree and the imported copies are not," >&2
        echo "  so every script that preloads one would fail to compile" >&2
    fi
    # The repair is the one batch this script writes; a run itself allocates only the game's own
    # telemetry, which is bounded per day.
    headroom_preflight tools/run.sh "$PROJECT_DIR/.godot" "" import || exit 1
    echo "rebuilding with tools/check.sh -- this takes a few seconds" >&2
    if ! "$PROJECT_DIR/tools/check.sh" >/dev/null; then
        echo "tools/check.sh failed; run it directly to see why" >&2
        exit 1
    fi
    missing=$(missing_classes)
    if [[ -n "$missing" ]]; then
        echo "still absent after the rebuild: ${missing//$'\n'/, }" >&2
        echo "the import pass ran and did not register them, so this is not a stale cache" >&2
        exit 1
    fi
    unimported=$(missing_imports)
    if [[ -n "$unimported" ]]; then
        echo "still unimported after the rebuild: ${unimported//$'\n'/, }" >&2
        echo "the import pass ran and did not produce them, so this is not a stale checkout" >&2
        exit 1
    fi
    if ! "$PROJECT_DIR/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
        # `--check` exits non-zero by design; this reprint is the reason, not a failure.
        "$PROJECT_DIR/tools/bake-atlases.sh" --check >&2 || true
        echo "the bake ran and the pages are still stale, so this is not a stale checkout" >&2
        exit 1
    fi
    echo "import cache rebuilt" >&2
fi

# `--` separates Godot's own arguments from the game's.
#
# M195: a rig flag (the same set `RunConfig.runs_as_a_rig()` reads, see `rig_flag_present()` in
# lib_dev_flags.sh) gets the same lockdown tools/shot.sh always carries -- `--disable-vsync`, since
# an unfocused or covered window otherwise throttles the whole main loop to about once a second on
# this Mac (docs/DECISIONS.md, M195), and the external kill that backstops the in-game wall-clock
# timer for "always closes". A person's own flagless (or `--seed`/`--day`/etc.-only) session is
# unchanged: the same `exec` it always was, vsync on, no supervision, no limit.
if rig_flag_present "$@"; then
    KILL_AFTER="$(rig_kill_after_seconds "$@")"
    # A frame-timing run reads the machine's load and memory pressure first and again after, warns
    # when either is high and carries on, and keeps both beside the record (lib_quiet_machine.sh).
    if measuring_flag_present "$@"; then
        quiet_machine_before "$PROJECT_DIR"
    fi
    # M198: same as tools/shot.sh -- note whoever was frontmost before Godot's own launch below,
    # so a watcher can hand focus straight back the moment macOS makes Godot the active app; see
    # lib_dev_flags.sh's own doc comment above rig_focus_note for why launch-side alone cannot
    # stop the jump, and rig_focus_guard_available for where this is a no-op.
    FOCUS_NOTED="$(rig_focus_note)"
    # A measuring run's output goes through tee into a log, where the game names the record it wrote.
    if [[ -n "${QUIET_MACHINE_GAME_LOG:-}" ]]; then
        "$GODOT" --path "$PROJECT_DIR" --disable-vsync -- "$@" > >(tee "$QUIET_MACHINE_GAME_LOG") &
    else
        "$GODOT" --path "$PROJECT_DIR" --disable-vsync -- "$@" &
    fi
    GODOT_PID=$!
    FOCUS_WATCHER_PID="$(rig_focus_watch_start "$GODOT_PID" "$FOCUS_NOTED")"
    # Dies with the rig on every exit path: stopped explicitly once Godot is done with, and this
    # trap catches every other way this script itself stops running first (a kill from outside
    # included).
    trap 'rig_focus_watch_stop "$FOCUS_WATCHER_PID"' EXIT
    if ! wait_or_kill "$GODOT_PID" "$KILL_AFTER"; then
        echo "run.sh: killed Godot after ${KILL_AFTER}s -- it did not quit on its own" >&2
        exit 1
    fi
    rig_focus_watch_stop "$FOCUS_WATCHER_PID"
    wait "$GODOT_PID"
    if measuring_flag_present "$@"; then
        quiet_machine_after "$PROJECT_DIR"
    fi
else
    exec "$GODOT" --path "$PROJECT_DIR" -- "$@"
fi
