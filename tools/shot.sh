#!/usr/bin/env bash
# Render the game to a PNG so the drawing can actually be checked.
#   RESOLUTION=WxH tools/shot.sh out.png [seconds-to-wait] [dev flags...]
#
# Anything after the wait is passed straight through to the game, so the flags that exist for
# looking at things -- --seed, --day, --spawn, --follow, --meters, --walk, --touch -- work here
# too. They did not until M22, and the failure was silent: the extra arguments were simply
# dropped, and a screenshot taken to look at one specific event was of the doorstep instead.
#
#   tools/shot.sh out.png 8 --seed 4242 --spawn arterial --walk north
#
# Since M27 the game only really happens when the player is moving, so --walk is usually the
# difference between photographing the game and photographing a woman standing on a pavement.
#
# RESOLUTION defaults to 1280x720, the landscape window every screen is authored against. The
# rotated presentation (see src/ui/screen_orientation.gd) only engages for a touch device in a
# portrait window, so looking at it needs both halves of that on purpose:
#   RESOLUTION=720x1280 tools/shot.sh out.png 4 --touch --walk 3s
set -euo pipefail

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESOLUTION="${RESOLUTION:-1280x720}"
# shellcheck source=tools/lib_dev_flags.sh
source "$PROJECT_DIR/tools/lib_dev_flags.sh"
# shellcheck source=tools/lib_disk_headroom.sh
source "$PROJECT_DIR/tools/lib_disk_headroom.sh"
# shellcheck source=tools/lib_quiet_machine.sh
source "$PROJECT_DIR/tools/lib_quiet_machine.sh"

usage() {
    cat <<EOF
usage: RESOLUTION=WxH tools/shot.sh [--help|-h] out.png [seconds-to-wait] [dev flags...]

Render the game to a PNG. RESOLUTION defaults to 1280x720. seconds-to-wait defaults to 1.5.
Anything after that is forwarded to the game as a dev flag -- gated behind a debug build -- so
--seed, --day, --spawn, --walk and the rest all work here too. See README.md's "Dev flags"
section for what each one means; the shapes below are read live out of src/dev/dev_flags.gd's
own DEV_FLAG_TABLE, so this list cannot go stale on its own.

  tools/shot.sh out.png 8 --seed 4242 --spawn arterial --walk north

flags:
$(dev_flag_usage_lines)
EOF
}

for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
    esac
done

if [[ $# -lt 1 ]]; then
    echo "usage: shot.sh out.png [seconds] [dev flags...]" >&2
    exit 1
fi

# An unknown flag in the output's place is a rejected argument, not a file named after it.
if [[ "$1" == -* ]]; then
    echo "shot.sh: expected the output PNG first, got '$1'" >&2
    echo >&2
    usage >&2
    exit 1
fi

OUT="$1"
shift
# The seconds-to-wait positional is optional, so a caller who skips it and goes straight to dev
# flags (`shot.sh out.png --seed 4242`) must not have "--seed" swallowed into it.
SECONDS_TO_WAIT="1.5"
if [[ $# -gt 0 && "$1" != --* ]]; then
    SECONDS_TO_WAIT="$1"
    shift
    if ! [[ "$SECONDS_TO_WAIT" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        echo "seconds-to-wait must be a non-negative number, got '$SECONDS_TO_WAIT'" >&2
        echo >&2
        usage >&2
        exit 1
    fi
fi

# A bare `--` right after the two positionals -- the end-of-options marker Godot's own command
# line uses and the form the docs quote -- is accepted and dropped: everything after it is a
# forwarded flag, so it is only legal at the front of the flags, and a `--` anywhere later is
# rejected like any other unknown word. Godot gets exactly one `--`, the script's own.
if [[ $# -gt 0 && "$1" == "--" ]]; then
    shift
fi

if [[ $# -gt 0 ]] && ! validate_dev_flags "$@"; then
    echo >&2
    usage >&2
    exit 1
fi

# shot.sh always takes a screenshot itself, so the trailing "--screenshot" here stands for the one
# this script adds below -- the literal word never appears in "$@", the caller's own forwarded flags.
if ! reject_route_with_screenshot "$@" --screenshot; then
    exit 1
fi

if [[ ! -x "$GODOT" ]]; then
    echo "godot not found at $GODOT" >&2
    echo "install Godot 4.7, or point GODOT at your binary:" >&2
    echo "  GODOT=/path/to/Godot tools/shot.sh" >&2
    exit 127
fi

# Relative paths would resolve against the project dir inside Godot, not the caller's cwd.
case "$OUT" in /*) ;; *) OUT="$PWD/$OUT" ;; esac

# The still, against the volume it goes to, and the import below when the pages are stale, against
# the volume .godot/ is on, both before either is written.
atlases_stale=""
"$PROJECT_DIR/tools/bake-atlases.sh" --check >/dev/null 2>&1 || atlases_stale=yes
headroom_preflight tools/shot.sh "$(dirname "$OUT")" "" shot || exit 1
if [[ -n "$atlases_stale" ]]; then
    headroom_preflight tools/shot.sh "$PROJECT_DIR/.godot" "" import || exit 1
fi

# The baked atlas pages, in the same shape tools/run.sh checks its import cache in: a picture
# that has changed since the last bake leaves the pages standing for the tree before it, and a
# capture is the one thing that would then be photographing yesterday's artwork with nothing on
# screen to say so. `--check` compares the recorded source hashes without starting the engine,
# so the common path pays a fraction of a second and the rare one repairs before the window
# opens.
#
# **The repair is tools/check.sh rather than a bake on its own**, because a freshly baked page
# is a file the engine has not imported yet, and a windowed run does no import pass of its own —
# check.sh bakes, imports, and reverts a rewrite of project.godot or docs/ARCHITECTURE.md found
# afterwards (tools/lib_import_restore.sh), which a bare `--import` here would leave in the
# working tree.
if [[ -n "$atlases_stale" ]]; then
    # `--check` exits non-zero by design; this reprint is the reason, not a failure.
    "$PROJECT_DIR/tools/bake-atlases.sh" --check >&2 || true
    echo "rebuilding with tools/check.sh -- this takes a few seconds" >&2
    if ! "$PROJECT_DIR/tools/check.sh" >/dev/null; then
        echo "tools/check.sh failed; run it directly to see why" >&2
        exit 1
    fi
    if ! "$PROJECT_DIR/tools/bake-atlases.sh" --check >/dev/null 2>&1; then
        # `--check` exits non-zero by design; this reprint is the reason, not a failure.
        "$PROJECT_DIR/tools/bake-atlases.sh" --check >&2 || true
        echo "the bake ran and the pages are still stale, so this is not a stale checkout" >&2
        exit 1
    fi
    echo "atlases rebuilt" >&2
fi

# M195: every shot.sh run is a rig by definition, so both halves of the lockdown apply
# unconditionally, no flag needed. `--disable-vsync` is Godot's own engine flag (before the `--`),
# not a game one: an unfocused or covered window throttles the whole main loop -- not only drawing
# -- to about once a second on this Mac, which is what let `--after` run for minutes without
# firing; disabling vsync keeps the loop running at its own pace regardless of focus or occlusion.
# Running is not drawing: a covered window is still not drawn, so the capture draws its own frame
# on demand (`DrawnFrame.wait()`, src/drawn_frame.gd).
# See docs/DECISIONS.md, M195, "a rig's window takes no focus, hears no stray key, and always
# closes" for the reproduction this fixes.
#
# The external kill below is the outer half of the "always closes" guarantee -- the game's own
# wall-clock timer (`RunConfig.rig_quit_seconds()`, `RigLock._process()`) is the inner half, and this
# is what fires if that one somehow does not.
KILL_AFTER="$(rig_kill_after_seconds --after "$SECONDS_TO_WAIT" "$@")"
rm -f "$OUT"
# M198: macOS still makes Godot the active app once its own startup calls
# activateIgnoringOtherApps: -- nothing launch-side can gate that call (see lib_dev_flags.sh's own
# doc comment above rig_focus_note). Note whoever was frontmost before Godot's own launch below so
# a watcher can hand focus straight back the moment it happens; a no-op everywhere this cannot run
# cleanly (see rig_focus_guard_available).
FOCUS_NOTED="$(rig_focus_note)"
# A frame-timing flag forwarded here (--frame-record, --frame-trace) reads the machine before and
# after, warns when it is busy and carries on (tools/lib_quiet_machine.sh).
if measuring_flag_present "$@"; then
    quiet_machine_before "$PROJECT_DIR"
fi
# project.godot and docs/ARCHITECTURE.md have been found rewritten after tools that run Godot; this
# reverts such a rewrite on exit and keeps a deliberate edit (tools/lib_import_restore.sh).
# shellcheck source=tools/lib_import_restore.sh
source "$PROJECT_DIR/tools/lib_import_restore.sh"
import_restore_arm "$PROJECT_DIR"
# The watcher dies with the rig on every exit path below, including a signal from outside: it is
# stopped explicitly the moment Godot is done with, and this trap catches every other way this
# script itself stops running first. Set right after arming, with no watcher yet, so no failure
# between the launch and the watcher's start leaves the restore unrun.
FOCUS_WATCHER_PID=""
trap 'rig_focus_watch_stop "$FOCUS_WATCHER_PID"; import_restore_run' EXIT
# A measuring run's output goes through tee into a log, where the game names the record it wrote.
if [[ -n "${QUIET_MACHINE_GAME_LOG:-}" ]]; then
	"$GODOT" --path "$PROJECT_DIR" --resolution "$RESOLUTION" --disable-vsync \
		-- --screenshot "$OUT" --after "$SECONDS_TO_WAIT" "$@" > >(tee "$QUIET_MACHINE_GAME_LOG") &
else
	"$GODOT" --path "$PROJECT_DIR" --resolution "$RESOLUTION" --disable-vsync \
		-- --screenshot "$OUT" --after "$SECONDS_TO_WAIT" "$@" &
fi
GODOT_PID=$!
FOCUS_WATCHER_PID="$(rig_focus_watch_start "$GODOT_PID" "$FOCUS_NOTED")"
if ! wait_or_kill "$GODOT_PID" "$KILL_AFTER"; then
    echo "shot.sh: killed Godot after ${KILL_AFTER}s -- it did not quit on its own" >&2
    exit 1
fi
rig_focus_watch_stop "$FOCUS_WATCHER_PID"
if measuring_flag_present "$@"; then
    quiet_machine_after "$PROJECT_DIR"
fi
# A capture is checked, not assumed: Godot exiting 0 is not by itself proof the
# picture exists (`--route` racing its own quit against `--after` is one way it would not, before
# `reject_route_with_screenshot` above closed that specific combination off; a display fallen back
# to headless mid-run, per `AutoScreenshot._capture()`'s headless guard, is another). Checked here rather than
# left to whoever opens $OUT next.
if [[ "$WAIT_OR_KILL_STATUS" -ne 0 ]]; then
    echo "shot.sh: Godot exited $WAIT_OR_KILL_STATUS -- no picture written" >&2
    exit "$WAIT_OR_KILL_STATUS"
fi
if [[ ! -f "$OUT" ]]; then
    echo "shot.sh: Godot exited 0 but $OUT was never written" >&2
    exit 1
fi
echo "wrote $OUT"
# No edit hook sees a picture being written, so the tool that writes one names its rules.
echo "The rules for a frame kept as evidence: .claude/skills/session-captures/SKILL.md" >&2
