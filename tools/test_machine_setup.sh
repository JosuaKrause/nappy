#!/usr/bin/env bash
# Exercises tools/machine-setup.sh against a throwaway HOME, a throwaway clone and a PATH of stub
# programs, so it never reads or writes a real machine: nothing here touches the real ~/.claude,
# ~/.config or ~/godot, and no program is really installed or downloaded.
#
#   tools/test_machine_setup.sh
#
# Asserts:
#   - a first run on the Linux branch asks apt-get (never brew) for what the stubs lack, takes uv from
#     the installer script and Godot from the release page (checked against the published checksum,
#     named godot-bin), writes ~/.config/nappy/machine.env, installs the status line and the helper
#     functions (the clone's path in place of the placeholder), merges the settings pieces, and lists
#     the missing role keys and sign-ins by name without creating them
#   - the same run on the faked macOS branch asks brew (never apt-get) and the macOS Godot download, and
#     names macOS's own Godot path under /Applications
#   - --dry-run leaves the whole throwaway tree byte for byte as it was, runs no installer, and exits
#     3 when something would change; a second real run changes nothing (the same tree, exit 0, no backup)
#   - machine.env's own key, the player's own settings keys, an own statusLine, an own autoMode line and
#     a status line file of their own all survive, byte for byte where the file is not ours
#   - with no terminal and no --permissions the permission entries are not written and are listed as
#     left to the player; with the flag they are, replacing a changed autoMode line in place and saving
#     the old settings.json once
#   - a settings.json that is not JSON stops the step and is left as it was; a download that fails its
#     checksum is never unpacked; a Godot of another version is reported and not replaced; --no-install
#     installs nothing and still writes the user setup; another package manager is named unsupported
#   - GODOT_VERSION in tools/web-template/pins.env and in .github/workflows/ci.yml agree
#
# Needs nothing but bash, git, jq and python3. Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

usage() {
    cat <<'EOF'
usage: tools/test_machine_setup.sh [--help|-h]

Runs tools/machine-setup.sh against a throwaway HOME, clone and stub programs and checks what it
installs, writes, keeps and refuses. Takes no other argument.

  tools/test_machine_setup.sh
EOF
}
case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    "") ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
checks=0
failures=0
ok() { checks=$((checks + 1)); echo "ok   $1"; }
fail() { checks=$((checks + 1)); failures=$((failures + 1)); echo "FAIL $1" >&2; }
check_that() { if eval "$2"; then ok "$1"; else fail "$1"; fi; }
mine() { grep -qF -- "$2" "$1"; }

# ----------------------------------------------------------------------------- the fixtures ---
# The real programs a case may use, as links in one folder: nothing else is on its PATH but its stubs.
real="$work/real"
mkdir -p "$real" "$work/lib" "$work/tmp"
for name in bash env sh git jq awk sed grep cat mkdir mv cp rm ls chmod date dirname basename tr sort head tail wc \
    cmp diff mktemp tee cut xargs find readlink sleep touch uniq printf sha512sum shasum df; do
    found="$(command -v "$name" 2>/dev/null || true)"
    if [[ -n "$found" && "$found" == /* ]]; then ln -s "$found" "$real/$name"; fi
done
real_python="$(command -v python3)"
printf '#!/bin/sh\nexec "%s" "$@"\n' "$real_python" > "$real/python3"
chmod +x "$real/python3"

# Stub programs live in $work/lib and are copied to a case's PATH when "installed"; each records its
# own arguments in the case's log (NAPPY_TEST_LOG).
stub() { printf '#!/usr/bin/env bash\n%s\n' "$2" > "$work/lib/$1"; chmod +x "$work/lib/$1"; }
recording='echo "$(basename "$0") $*" >> "$NAPPY_TEST_LOG"'
for name in rg ffmpeg ffprobe node; do stub "$name" "$recording"; done
stub uname 'case "$1" in -m) echo x86_64 ;; *) echo "${FAKE_UNAME:-Linux}" ;; esac'
stub id 'echo 1000'
stub sudo "$recording"'
exec "$@"'
stub apt-cache "$recording"'
[[ "$*" == "show gh" && "${APT_HAS_GH:-1}" == 1 ]]'
stub gh "$recording"'
if [[ "$1 $2" == "auth status" ]]; then
    # a real gh writes state under the home folder unless it is pointed elsewhere
    [[ -n "${XDG_STATE_HOME:-}" ]] || mkdir -p "$HOME/.local/state/gh"
    exit "${GH_AUTH_STATUS:-1}"
fi
exit 0'
stub uv "$recording"'
case "$1 $2" in
    "sync --check")
        # a real uv writes its cache under the home folder unless it is pointed elsewhere, and downloads
        # a Python into it when it finds none unless it is told not to
        [[ -n "${UV_CACHE_DIR:-}" ]] || mkdir -p "$HOME/.cache/uv"
        [[ "${UV_PYTHON_DOWNLOADS:-}" == never ]] || mkdir -p "$HOME/.local/share/uv/python"
        [[ -d .venv ]]; exit $? ;;
    "python find") [[ "${UV_PYTHON_DOWNLOADS:-}" == never ]] || mkdir -p "$HOME/.local/share/uv/python"; exit 1 ;;
    "sync ") mkdir -p .venv; exit 0 ;;
esac
exit 0'
stub godot-fake '[[ "$1" == --version ]] && echo "${NAPPY_TEST_GODOT_VERSION:-4.7.2}.stable.official.abcdef"; exit 0'
stub curl "$recording"'
out="" url=""
while [[ $# -gt 0 ]]; do
    case "$1" in -o) out="$2"; shift 2 ;; --retry) shift 2 ;; -*) shift ;; *) url="$1"; shift ;; esac
done
hash_of() { if command -v sha512sum >/dev/null 2>&1; then printf "%s" "$1" | sha512sum | cut -d" " -f1; else printf "%s" "$1" | shasum -a 512 | cut -d" " -f1; fi; }
case "$url" in
    */install.sh)
        printf "#!/bin/sh\nmkdir -p \"\$HOME/.local/bin\"\ncp \"%s/uv\" \"\$HOME/.local/bin/uv\"\necho uv-installer >> \"%s\"\n" "$NAPPY_TEST_LIB" "$NAPPY_TEST_LOG" > "$out" ;;
    */SHA512-SUMS.txt)
        tag="${url%/*}"; tag="${tag##*/}"; v="${tag%-stable}"
        : > "$out"
        for asset in "Godot_v${v}-stable_linux.x86_64.zip" "Godot_v${v}-stable_linux.arm64.zip" "Godot_v${v}-stable_macos.universal.zip"; do
            sum="$(hash_of "FAKEZIP:$asset")"
            [[ "${BAD_SUM:-0}" == 1 ]] && sum=deadbeef
            printf "%s  %s\n" "$sum" "$asset" >> "$out"
        done ;;
    *.zip) printf "FAKEZIP:%s" "${url##*/}" > "$out" ;;
esac
exit 0'
stub unzip "$recording"'
zip="" dir=""
while [[ $# -gt 0 ]]; do
    case "$1" in -q|-o) shift ;; -d) dir="$2"; shift 2 ;; *) zip="$1"; shift ;; esac
done
name="$(cat "$zip")"; name="${name#FAKEZIP:}"
case "$name" in
    *macos*) mkdir -p "$dir/Godot.app/Contents/MacOS"; cp "$NAPPY_TEST_LIB/godot-fake" "$dir/Godot.app/Contents/MacOS/Godot" ;;
    *) mkdir -p "$dir"; cp "$NAPPY_TEST_LIB/godot-fake" "$dir/${name%.zip}" ;;
esac'
# The package managers install by copying the stub of each program the package provides.
provide='
for package in "$@"; do
    case "$package" in
        -y) ;;
        ripgrep) cp "$NAPPY_TEST_LIB/rg" "$NAPPY_TEST_STUBS/rg" ;;
        ffmpeg) cp "$NAPPY_TEST_LIB/ffmpeg" "$NAPPY_TEST_STUBS/ffmpeg"; cp "$NAPPY_TEST_LIB/ffprobe" "$NAPPY_TEST_STUBS/ffprobe" ;;
        python) ;;
        *) if [[ -f "$NAPPY_TEST_LIB/$package" ]]; then cp "$NAPPY_TEST_LIB/$package" "$NAPPY_TEST_STUBS/$package"; fi ;;
    esac
done'
stub apt-get "$recording"'
if [[ "$1" == install ]]; then shift'"$provide"'; fi'
stub brew "$recording"'
if [[ "$1" == install ]]; then shift'"$provide"'; fi'
stub dnf "$recording"

# A template clone of the files the tool reads; a case copies it into its own HOME.
template="$work/template"
mkdir -p "$template/tools/web-template"
git init -q "$template"
cp tools/machine-setup.sh tools/lib_platform.sh tools/lib_machine_setup.py "$template/tools/"
cp -R tools/user-setup "$template/tools/user-setup"
cp tools/web-template/pins.env "$template/tools/web-template/pins.env"

tree_hash() {
    python3 - "$@" <<'PY'
import hashlib, os, sys

rows = []
for top in sys.argv[1:]:
    for directory, names, files in os.walk(top):
        names.sort()
        for name in sorted(names + files):
            path = os.path.join(directory, name)
            info = os.lstat(path)
            digest = ""
            if os.path.isfile(path) and not os.path.islink(path):
                digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
            rows.append("%s %d %d %s" % (os.path.relpath(path, top), info.st_size, info.st_mtime_ns, digest))
print(hashlib.sha256("\n".join(rows).encode()).hexdigest())
PY
}

case_n=0
# new_case: a fresh HOME, a fresh clone inside it, an empty stub folder and an empty log.
new_case() {
    case_n=$((case_n + 1))
    base="$work/case$case_n"
    home="$base/home"
    stubs="$base/stubs"
    clone="$home/src/clone"
    log="$base/calls.log"
    mkdir -p "$home/src" "$stubs"
    cp -R "$template" "$clone"
    add uname id
    : > "$log"
    FAKE_UNAME=Linux
    plat=linux
    extra_env=()
}
add() { for name in "$@"; do cp "$work/lib/$name" "$stubs/$name"; done; }
run_setup() {
    out="$base/out.txt"
    env -i HOME="$home" PATH="$stubs:$real" TMPDIR="$work/tmp" FAKE_UNAME="$FAKE_UNAME" NAPPY_PLATFORM="$plat" \
        NAPPY_TEST_LOG="$log" NAPPY_TEST_LIB="$work/lib" NAPPY_TEST_STUBS="$stubs" \
        ${extra_env[@]+"${extra_env[@]}"} "$clone/tools/machine-setup.sh" "$@" > "$out" 2>&1
    rc=$?
    if [[ -n "${NAPPY_TEST_VERBOSE:-}" ]]; then echo "--- machine-setup $* (exit $rc)"; cat "$out"; fi
}
state() { tree_hash "$home" "$base/stubs"; }

# ---------------------------------------------------------------- the two pins agree on Godot ---
pinned="$(sed -n 's/^GODOT_VERSION=//p' tools/web-template/pins.env)"
in_ci="$(sed -n 's/^  GODOT_VERSION: *//p' .github/workflows/ci.yml | head -n 1)"
check_that "GODOT_VERSION is pinned (tools/web-template/pins.env: $pinned)" '[[ -n "$pinned" ]]'
check_that "GODOT_VERSION in pins.env and in ci.yml agree ($pinned, $in_ci)" '[[ "$pinned" == "$in_ci" ]]'

# --------------------------------------------------------------------- a first run on Linux ---
new_case
add apt-get sudo apt-cache
run_setup --permissions
clone_real="$(cd "$clone" && pwd -P)"
check_that "linux first run: exit 0" '[[ $rc -eq 0 ]]'
check_that "linux: apt-get installs what is missing, with sudo, in one batch" \
    'mine "$log" "apt-get install -y" && mine "$log" "ripgrep" && mine "$log" "ffmpeg" && mine "$log" "unzip" && mine "$log" "sudo apt-get update" && [[ "$(grep -c "^apt-get install" "$log")" -eq 1 ]]'
check_that "linux: sudo is shown before it runs" 'mine "$out" "+ sudo apt-get install -y"'
check_that "linux: brew is never asked" '! mine "$log" "brew"'
check_that "linux: uv comes from the installer script, which is run" 'mine "$log" "astral.sh/uv/install.sh" && mine "$log" "uv-installer"'
check_that "linux: gh comes from apt when the archive has it" 'mine "$log" " gh" && mine "$log" "apt-get install -y"'
check_that "linux: Godot is the pinned version from the release page, checked against its checksum" \
    'mine "$log" "download/${pinned}-stable/Godot_v${pinned}-stable_linux.x86_64.zip" && mine "$log" "SHA512-SUMS.txt"'
check_that "linux: Godot is named godot-bin in ~/godot" '[[ -x "$home/godot/godot-bin" ]]'
check_that "linux: machine.env gets the Godot path, home-relative" 'mine "$home/.config/nappy/machine.env" "GODOT=~/godot/godot-bin"'
check_that "linux: uv sync runs in the clone" 'mine "$log" "uv sync" && [[ -d "$clone/.venv" ]]'
check_that "linux: the status line is installed" '[[ -f "$home/.claude/statusline.sh" ]] && cmp -s "$home/.claude/statusline.sh" tools/user-setup/statusline.sh'
check_that "linux: the helpers have the clone's path and no placeholder" \
    'mine "$home/.claude/nappy-orchestrator-helpers.js" "globalThis.R = '"'"'$clone_real'"'"'" && ! mine "$home/.claude/nappy-orchestrator-helpers.js" "@NAPPY_REPO@"'
check_that "linux: settings.json holds the status line, the three rules and the autoMode line with the clone ~-relative" \
    '[[ "$(jq -r ".statusLine.command" "$home/.claude/settings.json")" == "bash ~/.claude/statusline.sh" ]] && [[ "$(jq ".permissions.allow | length" "$home/.claude/settings.json")" -eq 3 ]] && jq -r ".autoMode.environment[1]" "$home/.claude/settings.json" | grep -qF "**PR review in nappy (~/src/clone)**"'
check_that "linux: a settings file with no autoMode list gets [\"\$defaults\", the line], so the built-in entries stay" \
    '[[ "$(jq -r ".autoMode.environment[0]" "$home/.claude/settings.json")" == "\$defaults" ]] && [[ "$(jq ".autoMode.environment | length" "$home/.claude/settings.json")" -eq 2 ]]'
check_that "linux: the package lists are fetched before gh is looked for" \
    '[[ "$(grep -n "^sudo apt-get update" "$log" | head -n 1 | cut -d: -f1)" -lt "$(grep -n "^apt-cache show gh" "$log" | head -n 1 | cut -d: -f1)" ]]'
check_that "linux: a first settings.json is made with no backup" '[[ -z "$(ls "$home/.claude" | grep "bak-")" ]]'
check_that "linux: a missing role key is named and none is created" \
    'mine "$out" "claude-coder key" && mine "$out" "agent-identity.py create claude-coder claude-orchestrator claude-reviewer" && [[ ! -e "$home/.config/nappy-agents" ]]'
check_that "linux: .env and the sign-ins are listed as the player's" 'mine "$out" ".env" && mine "$out" "gh auth login" && mine "$out" "/login"'
check_that "linux: it never ran Godot's editor or a test" '! mine "$log" "check.sh"'
first_state="$(state)"

# ------------------------------------------------------------------------- a second run ---
run_setup --permissions
check_that "second run: exit 0" '[[ $rc -eq 0 ]]'
check_that "second run: changes nothing (the tree, mtimes included, is as it was)" '[[ "$(state)" == "$first_state" ]]'
check_that "second run: every program and file line is ok" '! grep -E "^(installed|would install|ran) " "$out" >/dev/null'
check_that "second run: no backup" '[[ -z "$(ls "$home/.claude" | grep "bak-")" ]]'

# ---------------------------------------------------------------------------- a dry run ---
new_case
add apt-get sudo apt-cache
before="$(state)"
run_setup --dry-run --permissions
check_that "dry run: exit 3, something would change" '[[ $rc -eq 3 ]]'
check_that "dry run: the whole tree is byte for byte as it was" '[[ "$(state)" == "$before" ]]'
check_that "dry run: nothing is installed, downloaded or run" '! mine "$log" "apt-get install" && ! mine "$log" "curl" && ! mine "$log" "uv sync"'
check_that "dry run: says what it would do, the settings diff included" \
    'mine "$out" "would install" && mine "$out" "sudo apt-get install -y" && mine "$out" "+ statusLine" && mine "$out" "+ permissions.allow" && mine "$out" "autoMode.environment"'
check_that "dry run: the home folder has no .claude and no .config" '[[ ! -e "$home/.claude" && ! -e "$home/.config" && ! -e "$home/godot" ]]'
run_setup --dry-run
check_that "dry run with no terminal and no flag: the permission entries are listed as the player's" \
    'mine "$out" "entries not written"'

# A dry run on a new home folder writes nothing there, not even what uv and gh keep for themselves.
new_case
add apt-get sudo apt-cache uv gh rg ffmpeg ffprobe curl unzip node
# the host's python keeps a bytecode cache under the home folder unless it is told not to (macOS does)
printf '#!/bin/sh\n[ -n "${PYTHONDONTWRITEBYTECODE:-}" ] || mkdir -p "$HOME/Library/Caches/pycache"\nexec "%s" "$@"\n' "$real_python" > "$stubs/python3"
chmod +x "$stubs/python3"
before="$(state)"
run_setup --dry-run --permissions
check_that "dry run: the entry that keeps Claude Code's built-in autoMode entries is listed too" \
    'mine "$out" "+ autoMode.environment: \$defaults"'
check_that "dry run: a missing Python is reported, not downloaded" 'mine "$out" "would download it"'
check_that "dry run with uv and gh present: nothing is created under the home folder (no cache, no state)" \
    '[[ "$(state)" == "$before" ]] && [[ ! -e "$home/.cache" && ! -e "$home/.local" && ! -e "$home/.config" ]]'
check_that "dry run: the entries it would ask about are listed, not counted" \
    'mine "$out" "+ permissions.allow: Bash(uv run python tools/agent-identity.py run claude-reviewer -- gh pr review *)"'

# A warning on the host python's stderr is not read as "nothing to do".
new_case
add apt-get sudo apt-cache uv gh rg ffmpeg ffprobe curl unzip node
printf '#!/bin/sh\necho "python warning" >&2\nexec "%s" "$@"\n' "$real_python" > "$stubs/python3"
chmod +x "$stubs/python3"
cp "$work/lib/godot-fake" "$home/own-godot"
extra_env=(GODOT="$home/own-godot")
run_setup --permissions
check_that "a stderr warning from python does not turn the settings step into ok" \
    '! mine "$out" "every piece is already merged" && [[ "$(jq -r .statusLine.command "$home/.claude/settings.json")" == "bash ~/.claude/statusline.sh" ]]'

# --------------------------------------------------------------------- a first run on macOS ---
new_case
FAKE_UNAME=Darwin
plat=darwin
add brew
mkdir -p "$base/apps"
extra_env=(NAPPY_GODOT_APP_DIR="$base/apps")
run_setup --dry-run
check_that "macOS dry run: brew is the installer" 'mine "$out" "machine-setup: darwin" && mine "$out" "brew install"'
# macOS's Godot path is fixed, so a Mac that has Godot installed answers ok and downloads nothing: the
# download cases are held only where /Applications has none (CI, a clean machine).
mac_has_godot=0
mac_godot="$(NAPPY_PLATFORM=darwin bash -c 'source tools/lib_platform.sh; platform_godot_default')"
[[ -x "$mac_godot" ]] && mac_has_godot=1
if (( mac_has_godot )); then
    ok "(skipped: this Mac has Godot at macOS's own path, so the macOS download is not reached)"
else
    check_that "macOS dry run: Godot would be the universal download" 'mine "$out" "Godot_v${pinned}-stable_macos.universal.zip"'
fi
run_setup --permissions
check_that "macOS: brew installs, apt-get is never asked" 'mine "$log" "brew install" && ! mine "$log" "apt-get" && ! mine "$log" "sudo"'
check_that "macOS: brew gets the formulas of what is missing" 'mine "$log" "ripgrep" && mine "$log" "ffmpeg" && mine "$log" " uv" && mine "$log" " gh"'
if (( ! mac_has_godot )); then
    check_that "macOS: Godot is the universal download, unpacked as an application bundle" \
        'mine "$log" "Godot_v${pinned}-stable_macos.universal.zip" && [[ -x "$base/apps/Godot.app/Contents/MacOS/Godot" ]]'
fi
check_that "macOS: exit 0" '[[ $rc -eq 0 ]]'
run_setup
check_that "macOS: a second run is all ok and exits 0 (Godot found at the key it wrote)" '[[ $rc -eq 0 ]] && ! grep -E "^(installed|would install) " "$out" >/dev/null'
new_case
FAKE_UNAME=Darwin
plat=darwin
add brew
run_setup --dry-run
check_that "macOS: Godot is looked for, and would go, at macOS's own place" 'mine "$out" "/Applications/Godot.app/Contents/MacOS/Godot"'

# ------------------------------------------------ what the player already has is kept ---
new_case
add apt-get sudo apt-cache uv gh rg ffmpeg ffprobe curl unzip node
mkdir -p "$home/own" "$home/.config/nappy" "$home/.claude"
cp "$work/lib/godot-fake" "$home/own/godot"
printf '# my machine\nGODOT=%s/own/godot\nOTHER=1' "$home" > "$home/.config/nappy/machine.env"
own_env="$(cat "$home/.config/nappy/machine.env")"
printf '#!/bin/bash\necho my own status line\n' > "$home/.claude/statusline.sh"
own_statusline="$(cat "$home/.claude/statusline.sh")"
cat > "$home/.claude/settings.json" <<'EOF'
{
  "model": "their-model",
  "env": {"A": "1"},
  "permissions": {"allow": ["Bash(ls)"], "defaultMode": "auto"},
  "statusLine": {"type": "command", "command": "their-own.sh"},
  "autoMode": {"environment": ["**Primary use of Claude Code**: their own words", "**PR review in nappy (~/old/place)**: an older text"]},
  "tui": "fullscreen"
}
EOF
run_setup --permissions
check_that "kept: exit 0" '[[ $rc -eq 0 ]]'
check_that "kept: machine.env, key and comment, is byte for byte as it was" '[[ "$(cat "$home/.config/nappy/machine.env")" == "$own_env" ]]'
check_that "kept: Godot named in machine.env is used, not downloaded" '! mine "$log" "curl" && [[ ! -e "$home/godot" ]]'
check_that "kept: a status line file of their own is left, and said to be theirs" \
    '[[ "$(cat "$home/.claude/statusline.sh")" == "$own_statusline" ]] && grep -E "^kept, yours +statusline.sh" "$out" >/dev/null'
settings="$home/.claude/settings.json"
check_that "kept: their keys and their order survive" \
    '[[ "$(jq -c "keys_unsorted" "$settings")" == "[\"model\",\"env\",\"permissions\",\"statusLine\",\"autoMode\",\"tui\"]" ]] && [[ "$(jq -r .model "$settings")" == their-model ]] && [[ "$(jq -r .permissions.defaultMode "$settings")" == auto ]]'
check_that "kept: their own statusLine is left and said to be theirs" \
    '[[ "$(jq -r .statusLine.command "$settings")" == their-own.sh ]] && grep -E "^kept, yours +settings.json: statusLine" "$out" >/dev/null'
check_that "kept: their allow rule stays and ours are added" '[[ "$(jq ".permissions.allow | length" "$settings")" -eq 4 ]] && [[ "$(jq -r ".permissions.allow[0]" "$settings")" == "Bash(ls)" ]]'
check_that "kept: the changed autoMode line is replaced in place, their own line stays first" \
    '[[ "$(jq ".autoMode.environment | length" "$settings")" -eq 2 ]] && jq -r ".autoMode.environment[0]" "$settings" | grep -qF "their own words" && jq -r ".autoMode.environment[1]" "$settings" | grep -qF "(~/src/clone)"'
check_that "kept: the line being replaced is shown beside its new text" \
    'mine "$out" "- autoMode.environment: **PR review in nappy (~/old/place)**: an older text" && mine "$out" "+ autoMode.environment: **PR review in nappy (~/src/clone)**"'
check_that "kept: their own autoMode list is left alone but for the one line (no defaults token added)" \
    '! jq -e ".autoMode.environment | index(\"\$defaults\")" "$settings" >/dev/null'
check_that "kept: the old settings.json is saved once" '[[ "$(ls "$home/.claude" | grep -c "settings.json.bak-")" -eq 1 ]] && grep -qF "their-own.sh" "$home/.claude/"settings.json.bak-*'
check_that "kept: nothing under ~/.config/nappy-agents is created" '[[ ! -e "$home/.config/nappy-agents" ]]'
after_state="$(state)"
run_setup --permissions
check_that "kept: a second run changes nothing and makes no second backup" '[[ "$(state)" == "$after_state" ]] && [[ $rc -eq 0 ]]'

# ------------------------------------------------------ the permissions are the player's yes ---
new_case
add apt-get sudo apt-cache uv gh rg ffmpeg ffprobe curl unzip node
mkdir -p "$home/.claude"
printf '{\n  "model": "m"\n}\n' > "$home/.claude/settings.json"
cp "$work/lib/godot-fake" "$home/own-godot"
extra_env=(GODOT="$home/own-godot")
run_setup
settings="$home/.claude/settings.json"
check_that "no yes: the status line is written, no permission entry is" \
    '[[ "$(jq -r .statusLine.command "$settings")" == "bash ~/.claude/statusline.sh" ]] && [[ "$(jq ".permissions // {} | .allow // [] | length" "$settings")" -eq 0 ]] && [[ "$(jq "has(\"autoMode\")" "$settings")" == false ]]'
check_that "no yes: each permission entry is listed, and what to run" \
    'mine "$out" "+ permissions.allow" && mine "$out" "autoMode.environment" && mine "$out" "tools/machine-setup.sh --permissions"'
check_that "no yes: exit 0" '[[ $rc -eq 0 ]]'
check_that "no yes: the first write saved the old file once" '[[ "$(ls "$home/.claude" | grep -c "settings.json.bak-")" -eq 1 ]]'
rm -f "$home/.claude/"settings.json.bak-*
run_setup --permissions
check_that "with --permissions: the rules and the line are written" \
    '[[ "$(jq ".permissions.allow | length" "$settings")" -eq 3 ]] && [[ "$(jq ".autoMode.environment | length" "$settings")" -eq 2 ]]'
check_that "with --permissions: a change saves the old file" '[[ "$(ls "$home/.claude" | grep -c "settings.json.bak-")" -eq 1 ]]'

# -------------------------------------------------------- a settings.json that is not JSON ---
new_case
add apt-get sudo apt-cache uv gh rg ffmpeg ffprobe curl unzip node
mkdir -p "$home/.claude"
printf '{\n  "model": "m",\n  oops\n}\n' > "$home/.claude/settings.json"
bad="$(cat "$home/.claude/settings.json")"
cp "$work/lib/godot-fake" "$home/own-godot"
extra_env=(GODOT="$home/own-godot")
run_setup --permissions
check_that "bad settings: the step stops with its position, exit 1" '[[ $rc -eq 1 ]] && mine "$out" "line 3"'
check_that "bad settings: the file is as it was and no backup is made" '[[ "$(cat "$home/.claude/settings.json")" == "$bad" ]] && [[ -z "$(ls "$home/.claude" | grep "bak-")" ]]'

# ------------------------------------------------------------- Godot that cannot be trusted ---
new_case
add apt-get sudo apt-cache uv gh rg ffmpeg ffprobe curl unzip
extra_env=(BAD_SUM=1)
run_setup --permissions
check_that "bad checksum: nothing is unpacked, the failure is named, exit 1" \
    '[[ ! -e "$home/godot/godot-bin" ]] && mine "$out" "checksum" && [[ $rc -eq 1 ]] && ! mine "$log" "unzip"'
check_that "bad checksum: no machine.env is written" '[[ ! -e "$home/.config/nappy/machine.env" ]]'
new_case
add apt-get sudo apt-cache uv gh rg ffmpeg ffprobe curl unzip
mkdir -p "$home/.local/bin"
cp "$work/lib/godot-fake" "$home/.local/bin/godot"
extra_env=(NAPPY_TEST_GODOT_VERSION=4.6.0)
run_setup
check_that "wrong version: reported, not replaced, exit 1" \
    '[[ $rc -eq 1 ]] && grep -E "^missing, yours +godot" "$out" >/dev/null && mine "$out" "not replaced" && ! mine "$log" "curl"'
new_case
add apt-get sudo apt-cache uv gh rg ffmpeg ffprobe curl unzip
extra_env=(GODOT="$home/not-there/godot")
run_setup
check_that "a Godot named by GODOT or machine.env that is missing is reported, never replaced by a download" \
    '[[ $rc -eq 1 ]] && mine "$out" "named by" && ! mine "$log" "curl" && [[ ! -e "$home/godot" ]]'

# --------------------------------------------------------- --no-install, another manager ---
new_case
add apt-get sudo apt-cache
run_setup --no-install
check_that "--no-install: nothing is installed and it exits 1 for what is missing" \
    '[[ $rc -eq 1 ]] && ! mine "$log" "apt-get" && ! mine "$log" "curl" && mine "$out" "--no-install"'
check_that "--no-install: steps 4 and 5 still run (the status line, the helpers, the settings piece)" \
    '[[ -f "$home/.claude/statusline.sh" && -f "$home/.claude/nappy-orchestrator-helpers.js" ]] && [[ "$(jq -r .statusLine.command "$home/.claude/settings.json")" == "bash ~/.claude/statusline.sh" ]]'
new_case
add dnf
run_setup
check_that "another package manager is named unsupported and nothing is installed" \
    '[[ $rc -eq 1 ]] && mine "$out" "dnf is not supported" && ! mine "$log" "dnf install"'
new_case
add apt-get sudo
extra_env=(APT_HAS_GH=0)
run_setup
check_that "no gh in the apt archive: the repository lines are printed for the player, nothing else is guessed" \
    '[[ $rc -eq 1 ]] && mine "$out" "cli.github.com/packages" && ! mine "$log" "apt-get install -y gh"'

# -------------------------------------------------------------------- refusals before work ---
new_case
before="$(state)"
run_setup --bogus
check_that "an unknown flag is refused before any work (exit 2, nothing changed)" '[[ $rc -eq 2 ]] && [[ "$(state)" == "$before" ]]'
run_setup stray
check_that "a stray word is refused (exit 2)" '[[ $rc -eq 2 ]]'
run_setup --help
check_that "--help prints the usage and changes nothing" '[[ $rc -eq 0 ]] && mine "$out" "usage: tools/machine-setup.sh" && [[ "$(state)" == "$before" ]]'

echo
echo "$checks checks, $failures failed"
[[ $failures -eq 0 ]]
