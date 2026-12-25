#!/usr/bin/env bash
# One command brings a fresh clone on a Mac or a Linux machine (WSL included) to a working state:
# the programs the tools need, the per-machine file, the clone's Python environment and the common
# Claude Code user setup. What only the player can do (secrets, sign-ins) is listed at the end, with
# its command, and never created. Every Mac-or-Linux answer is lib_platform.sh's; the settings merge
# is lib_machine_setup.py's. tools/test_machine_setup.sh runs the whole thing against a throwaway HOME
# and stub programs, so it never touches a real machine.
#
# Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/lib_platform.sh
source "$root/tools/lib_platform.sh"

usage() {
    cat <<'EOF'
usage: tools/machine-setup.sh [--help|-h] [--dry-run] [--permissions] [--no-install]

Brings this clone to a working state, once per machine, and says what is left to you. Five steps,
each printed as lines of ok, would install, installed, missing, yours (and kept, yours):

  1  the programs: git, uv, gh, ripgrep, jq, python3, curl, unzip, ffmpeg, ffprobe and Godot (the
     version tools/web-template/pins.env pins), checked with command -v; node and the web export
     templates are reported and never installed. macOS: Homebrew, and Godot downloaded into
     /Applications when missing. Linux (WSL included): apt-get with sudo shown before it runs, uv from
     its official installer, Godot into ~/godot/ checked against the release's published checksum.
  2  ~/.config/nappy/machine.env: a key it lacks is added with the value found (the Godot binary's
     path, when it is not where the platform layer looks); a key already there is never rewritten.
     The file may also carry the graphics environment keys tools/lib_platform.sh lists
     (PLATFORM_ENV_KEYS); this step never writes them, since what a machine needs there is yours to say
  3  uv sync in this clone (Godot is not run: tools/check.sh is your first command)
  4  the Claude Code user setup from tools/user-setup/: ~/.claude/statusline.sh,
     ~/.claude/nappy-orchestrator-helpers.js (this clone's path in place of the placeholder) and the
     statusLine, permission rules and autoMode line merged into ~/.claude/settings.json. A file that
     differs from its template is kept, never overwritten. The permission rules and the autoMode line
     are a consent: written only on your yes at the prompt, or with --permissions
  5  what is left to you: the GitHub App keys, the clone's .env and the sign-ins; never created

  --dry-run      run every check and print every line and the settings diff, change nothing (no
                 install, download, file, backup or uv sync); exit 0 when nothing needs doing, 3 when
                 something would change
  --permissions  give the yes for the permission entries in advance, for a run with no terminal
  --no-install   install no program; steps 2 to 5 still run

Running it twice changes nothing more. Exit 1 when a required program is still missing or a settings
file does not parse. For tests and other homes: NAPPY_AGENTS_DIR (the role files, default
~/.config/nappy-agents), NAPPY_GODOT_APP_DIR (where macOS's Godot.app goes, default /Applications),
NAPPY_PLATFORM and NAPPY_MACHINE_ENV (lib_platform.sh).

  tools/machine-setup.sh --dry-run
  tools/machine-setup.sh
  tools/machine-setup.sh --permissions --no-install
EOF
}

dry=0 grant=0 no_install=0
for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
        --dry-run) dry=1 ;;
        --permissions) grant=1 ;;
        --no-install) no_install=1 ;;
        *)
            echo "tools/machine-setup.sh: unknown argument: $arg" >&2
            echo >&2
            usage >&2
            exit 2
            ;;
    esac
done

# A scratch folder for what a check needs written (read-only checks are pointed here, never at the home folder).
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
# The host python writes no bytecode cache into the home folder (macOS's /usr/bin/python3 keeps one under
# ~/Library/Caches); anything it must keep goes to the scratch folder.
py() { PYTHONDONTWRITEBYTECODE=1 PYTHONPYCACHEPREFIX="$scratch/pycache" python3 "$@"; }

would_change=0   # a --dry-run run exits 3 when this is 1
blocked=0        # a required thing that stays missing: exit 1
left=()          # what step 5 lists beyond the secrets

say() { printf '%-15s %-26s %s\n' "$1" "$2" "${3:-}"; }
shown() { echo "+ $*"; "$@"; }
have() { command -v "$1" >/dev/null 2>&1; }
tilde() { case "$1" in "$HOME"/*) printf '~/%s\n' "${1#"$HOME"/}" ;; *) printf '%s\n' "$1" ;; esac; }
pin() { sed -n "s/^$1=//p" "$root/tools/web-template/pins.env" | head -n 1; }

# The main checkout of the clone this runs in (never a worktree): the git directory's parent.
main_repo="$(cd "$root" && cd "$(git rev-parse --git-common-dir 2>/dev/null)/.." 2>/dev/null && pwd -P)" || main_repo=""
[[ -n "$main_repo" ]] || main_repo="$root"

# A uv an installer put in the home folder's bin is used though the shell's PATH does not name it yet.
path_note=""
if ! have uv; then
    for bin_dir in "$HOME/.local/bin" "$HOME/.cargo/bin"; do
        if [[ -x "$bin_dir/uv" ]]; then
            PATH="$bin_dir:$PATH"
            path_note="$(tilde "$bin_dir") holds uv but is not on your PATH: add it to your shell's profile"
            break
        fi
    done
fi

platform="$(platform_name)"
note_dry=""
(( dry )) && note_dry=" (--dry-run: nothing is changed)"
echo "machine-setup: $platform, clone $root$note_dry"
if { [[ -n "${WSL_DISTRO_NAME:-}" ]] || grep -qi microsoft "${NAPPY_PROC_VERSION:-/proc/version}" 2>/dev/null; } &&
    [[ "$root" == /mnt/* ]]; then
    say note "WSL" "this clone is on the Windows file system ($root): the Godot import and the test runs are slow there; clone into the Linux home instead (nothing is moved)"
fi

# ------------------------------------------------------------------------------ 1. the programs ---
echo
echo "1. programs"

# The package manager the platform uses: brew on macOS; apt-get on Linux; anything else is named.
manager=none
if [[ "$platform" == darwin ]]; then
    have brew && manager=brew
else
    if have apt-get; then
        manager=apt
    else
        for other in dnf pacman zypper apk yum; do
            have "$other" && { manager="unsupported:$other"; break; }
        done
    fi
fi

brew_package() { case "$1" in rg) echo ripgrep ;; python3) echo python ;; ffprobe) echo ffmpeg ;; *) echo "$1" ;; esac; }
apt_package() { case "$1" in rg) echo ripgrep ;; ffprobe) echo ffmpeg ;; *) echo "$1" ;; esac; }

want=()
for program in git uv gh rg jq python3 curl unzip ffmpeg ffprobe; do
    if have "$program"; then
        say ok "$program" "$(command -v "$program")"
    else
        want+=("$program")
    fi
done

# Every missing program is either installed in one batch or named as the player's.
cannot() { say "missing, yours" "$1" "$2"; blocked=1; }
apt_repo_lines() {
    cat <<'EOF'
                  The GitHub CLI is not in this apt archive. Add its repository, then install gh:
                    sudo mkdir -p -m 755 /etc/apt/keyrings
                    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null
                    sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
                    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
                    sudo apt-get update && sudo apt-get install -y gh
EOF
}

install_programs() {
    local program package packages="" uv_by_script=0 gh_by_repo=0 sudo_cmd=()
    if (( no_install )); then
        for program in "${want[@]}"; do cannot "$program" "not installed: --no-install"; done
        return
    fi
    case "$manager" in
        brew)
            for program in "${want[@]}"; do
                package="$(brew_package "$program")"
                case " $packages " in *" $package "*) ;; *) packages="$packages $package" ;; esac
            done
            packages="${packages# }"
            if (( dry )); then
                for program in "${want[@]}"; do say "would install" "$program" "brew install $(brew_package "$program")"; done
                would_change=1
                return
            fi
            shown brew install $packages || true
            ;;
        apt)
            if [[ "$(id -u 2>/dev/null)" != 0 ]]; then
                if have sudo; then
                    sudo_cmd=(sudo)
                else
                    for program in "${want[@]}"; do cannot "$program" "needs root to install and sudo is not here"; done
                    return
                fi
            fi
            # The package lists are fetched first, so that gh is looked for in a current archive.
            if (( ! dry )) && [[ "${want[*]}" != uv ]]; then
                shown ${sudo_cmd[@]+"${sudo_cmd[@]}"} apt-get update || true
            fi
            for program in "${want[@]}"; do
                case "$program" in
                    uv) uv_by_script=1; continue ;;
                    gh) if (( dry )) || { have apt-cache && apt-cache show gh >/dev/null 2>&1; }; then :; else gh_by_repo=1; continue; fi ;;
                esac
                package="$(apt_package "$program")"
                case " $packages " in *" $package "*) ;; *) packages="$packages $package" ;; esac
            done
            packages="${packages# }"
            if (( dry )); then
                for program in "${want[@]}"; do
                    case "$program" in
                        uv) say "would install" uv "the official installer script, into ~/.local/bin" ;;
                        gh)
                            say "would install" gh "sudo apt-get install -y gh, if the archive has it once its lists are updated; else its repository lines are printed"
                            ;;
                        *) say "would install" "$program" "sudo apt-get install -y $(apt_package "$program")" ;;
                    esac
                done
                would_change=1
                return
            fi
            if [[ -n "$packages" ]]; then
                shown ${sudo_cmd[@]+"${sudo_cmd[@]}"} apt-get install -y $packages || true
            fi
            if (( uv_by_script )); then
                local download
                download="$(mktemp -d "$scratch/uv.XXXXXX")"
                echo "+ curl -LsSf https://astral.sh/uv/install.sh -o <scratch>/uv-install.sh && sh <scratch>/uv-install.sh"
                if curl -LsSf https://astral.sh/uv/install.sh -o "$download/uv-install.sh"; then sh "$download/uv-install.sh" || true; fi
                rm -rf "$download"
                PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
                export PATH
                hash -r
                path_note="uv went into $(tilde "$HOME/.local/bin"): add it to your PATH if your shell does not name it"
            fi
            ;;
        unsupported:*)
            for program in "${want[@]}"; do cannot "$program" "${manager#unsupported:} is not supported by this tool: install it yourself"; done
            return
            ;;
        *)
            local why="no package manager found"
            [[ "$platform" == darwin ]] && why="Homebrew is not installed (https://brew.sh), then rerun"
            for program in "${want[@]}"; do cannot "$program" "$why"; done
            return
            ;;
    esac
    for program in "${want[@]}"; do
        if have "$program"; then
            say installed "$program" "$(command -v "$program")"
        elif [[ "$program" == gh && "$gh_by_repo" -eq 1 ]]; then
            cannot gh "not in this apt archive"
            apt_repo_lines
        else
            cannot "$program" "the install did not provide it"
        fi
    done
}
if (( ${#want[@]} )); then install_programs; fi

# Godot: the version the pins file names; a binary at the wrong version is reported, never replaced.
godot_version="$(pin GODOT_VERSION)"
godot_path=""
godot_asset() {
    if [[ "$platform" == darwin ]]; then
        echo "Godot_v${godot_version}-stable_macos.universal.zip"
        return
    fi
    case "$(uname -m 2>/dev/null)" in
        x86_64) echo "Godot_v${godot_version}-stable_linux.x86_64.zip" ;;
        aarch64|arm64) echo "Godot_v${godot_version}-stable_linux.arm64.zip" ;;
        *) return 1 ;;
    esac
}
sha512_of() { if have sha512sum; then sha512sum "$1" | awk '{ print $1 }'; else shasum -a 512 "$1" | awk '{ print $1 }'; fi; }
godot_target() {
    if [[ "$platform" == darwin ]]; then
        echo "${NAPPY_GODOT_APP_DIR:-/Applications}/Godot.app/Contents/MacOS/Godot"
    else
        echo "$HOME/godot/godot-bin"
    fi
}
install_godot() {
    local asset base download expected target
    asset="$(godot_asset)" || { cannot "godot $godot_version" "no Godot download for this CPU: $(uname -m)"; return; }
    target="$(godot_target)"
    if (( no_install )); then cannot "godot $godot_version" "not installed: --no-install"; return; fi
    if (( dry )); then
        say "would install" "godot $godot_version" "$asset, to $(tilde "$target")"
        would_change=1
        godot_path="$target"
        return
    fi
    if ! have curl || ! have unzip; then cannot "godot $godot_version" "needs curl and unzip first"; return; fi
    download="$(mktemp -d "$scratch/godot.XXXXXX")"
    base="https://github.com/godotengine/godot/releases/download/${godot_version}-stable"
    echo "+ curl -fL $base/$asset"
    if ! curl -fL --retry 3 -o "$download/$asset" "$base/$asset" || ! curl -fsSL --retry 3 -o "$download/SHA512-SUMS.txt" "$base/SHA512-SUMS.txt"; then
        rm -rf "$download"; cannot "godot $godot_version" "the download failed"; return
    fi
    expected="$(awk -v name="$asset" '$2 == name || $2 == "*" name { print $1 }' "$download/SHA512-SUMS.txt")"
    if [[ -z "$expected" || "$expected" != "$(sha512_of "$download/$asset")" ]]; then
        rm -rf "$download"; cannot "godot $godot_version" "the download does not match the release's checksum: nothing unpacked"; return
    fi
    if [[ "$platform" == darwin ]]; then
        local app_dir="${NAPPY_GODOT_APP_DIR:-/Applications}"
        mkdir -p "$app_dir" && shown unzip -q -o "$download/$asset" -d "$app_dir"
    else
        mkdir -p "$HOME/godot" && shown unzip -q -o "$download/$asset" -d "$HOME/godot" &&
            mv -f "$HOME/godot/${asset%.zip}" "$target" && chmod +x "$target"
    fi
    rm -rf "$download"
    if [[ -x "$target" ]]; then
        say installed "godot $godot_version" "$(tilde "$target")"
        godot_path="$target"
    else
        cannot "godot $godot_version" "unpacking left no binary at $target"
    fi
}
godot_bin="$(platform_godot)"
godot_resolved=""
if [[ "$godot_bin" == */* ]]; then
    [[ -x "$godot_bin" ]] && godot_resolved="$godot_bin"
else
    godot_resolved="$(command -v "$godot_bin" 2>/dev/null || true)"
fi
if [[ -n "$godot_resolved" ]]; then
    found_version="$("$godot_resolved" --version 2>/dev/null | head -n 1)"
    case "$found_version" in
        "$godot_version"|"$godot_version".*) say ok "godot $godot_version" "$godot_resolved"; godot_path="$godot_resolved" ;;
        *) cannot "godot $godot_version" "$godot_resolved is ${found_version:-of unknown version}: not replaced" ;;
    esac
elif [[ -n "${GODOT:-}" ]] || platform_machine_setting GODOT >/dev/null 2>&1; then
    cannot "godot $godot_version" "$godot_bin, named by GODOT or machine.env, is not there: fix or remove that line"
else
    install_godot
fi

# What the tools only mention: reported, never installed.
if have node; then say ok "node (optional)" "$(command -v node)"; else say "missing, optional" "node" "tools/web-template/ browser check only"; fi
templates="$(platform_godot_data_dir)/export_templates/${godot_version}.stable"
if [[ -d "$templates" ]]; then
    say ok "web export templates" "$(tilde "$templates")"
else
    say "missing, optional" "web export templates" "tools/export-web.sh: $(tilde "$templates")"
fi

# ------------------------------------------------------------------- 2. the per-machine file ---
echo
echo "2. per-machine file"
machine_env="$(platform_machine_env_file)"
if [[ -n "$godot_path" && -z "${GODOT:-}" && "$godot_path" != "$(platform_godot_default)" ]] &&
    ! platform_machine_setting GODOT >/dev/null 2>&1; then
    if (( dry )); then
        say "would install" "machine.env: GODOT" "$(tilde "$godot_path") into $(tilde "$machine_env")"
        would_change=1
    else
        mkdir -p "$(dirname "$machine_env")"
        if [[ ! -e "$machine_env" ]]; then
            printf '%s\n' "# Written by tools/machine-setup.sh. One KEY=value per line; tools/lib_platform.sh lists the keys it reads." > "$machine_env"
        elif [[ -s "$machine_env" && -n "$(tail -c 1 "$machine_env")" ]]; then
            echo >> "$machine_env"
        fi
        printf 'GODOT=%s\n' "$(tilde "$godot_path")" >> "$machine_env"
        say installed "machine.env: GODOT" "$(tilde "$godot_path") in $(tilde "$machine_env")"
    fi
else
    say ok "machine.env" "$(tilde "$machine_env"): nothing to add"
fi

# ------------------------------------------------------------------- 3. the repository's setup ---
echo
echo "3. repository"
if have uv; then
    # The check never downloads a Python (uv would put one under ~/.local/share/uv): a missing one is reported.
    uv_quiet() { (cd "$root" && UV_PYTHON_DOWNLOADS=never UV_CACHE_DIR="$scratch/uv-cache" uv "$@" >/dev/null 2>&1); }
    if uv_quiet sync --check; then
        say ok "uv sync" ".venv is in step with uv.lock"
    elif (( dry )); then
        if uv_quiet python find; then
            say "would run" "uv sync" "in $root"
        else
            say "would run" "uv sync" "in $root; the Python it asks for is not installed, so uv would download it"
        fi
        would_change=1
    elif (cd "$root" && shown uv sync); then
        say ran "uv sync" "in $root"
    else
        say "missing, yours" "uv sync" "failed: read its output above"
        blocked=1
    fi
elif (( dry )); then
    say "would run" "uv sync" "once uv is installed"
    would_change=1
else
    say "missing, yours" "uv sync" "uv is not here"
    blocked=1
fi

# ------------------------------------------------------------------------ 4. Claude Code setup ---
echo
echo "4. Claude Code user setup"
claude_dir="$HOME/.claude"
helper="$root/tools/lib_machine_setup.py"
templates_dir="$root/tools/user-setup"

install_template() {
    local template="$1" destination="$2" label="$3" mode="$4"
    if [[ ! -e "$destination" ]]; then
        if (( dry )); then
            say "would install" "$label" "$(tilde "$destination")"
            would_change=1
        else
            mkdir -p "$(dirname "$destination")"
            py "$helper" render "$template" --repo "$main_repo" > "$destination.tmp-$$" &&
                chmod "$mode" "$destination.tmp-$$" && mv "$destination.tmp-$$" "$destination"
            say installed "$label" "$(tilde "$destination")"
        fi
    elif cmp -s <(py "$helper" render "$template" --repo "$main_repo") "$destination"; then
        say ok "$label" "$(tilde "$destination")"
    else
        say "kept, yours" "$label" "$(tilde "$destination") differs from tools/user-setup/$(basename "$template"); left as it is"
    fi
}

if ! have python3; then
    say "missing, yours" "user setup" "python3 is needed for the merge: rerun once it is installed"
    (( dry )) && would_change=1
elif ! have jq; then
    say "missing, yours" "user setup" "jq is needed for the diff: rerun once it is installed"
    (( dry )) && would_change=1
else
    install_template "$templates_dir/statusline.sh" "$claude_dir/statusline.sh" "statusline.sh" 755
    install_template "$templates_dir/orchestrator-helpers.js" "$claude_dir/nappy-orchestrator-helpers.js" "orchestrator helpers" 644

    settings="$claude_dir/settings.json"
    merge_args=(--settings "$settings" --pieces "$templates_dir/settings-pieces.json" --repo "$main_repo" --home "$HOME")
    changes="$(py "$helper" merge "${merge_args[@]}" 2>"$scratch/merge.err")"
    status=$?
    if (( status == 0 )) && ! jq -e 'type == "array"' <<<"$changes" >/dev/null 2>&1; then status=1; fi
    if (( status != 0 )); then
        say stopped "settings.json" "$(cat "$scratch/merge.err")$changes"
        blocked=1
    else
        plain_n="$(jq '[.[] | select(.group == "plain" and .action != "keep")] | length' <<<"$changes")"
        perm_n="$(jq '[.[] | select(.group == "permissions")] | length' <<<"$changes")"
        keep_n="$(jq '[.[] | select(.action == "keep")] | length' <<<"$changes")"
        show() {
            jq -r --arg g "$1" '.[] | select(.group == $g) | (if .action == "replace" then "- " + .path + ": " + .old + "\n" else "" end) + (if .action == "add" then "+ " elif .action == "replace" then "+ " else "! " end) + .path + ": " + .text' <<<"$changes" |
                sed 's/^/                  /'
        }
        if (( keep_n )); then
            say "kept, yours" "settings.json: statusLine" "already set to something of your own; left as it is"
        fi
        if (( plain_n && dry )); then
            say "would install" "settings.json: statusLine" "$(tilde "$settings")"
            show plain
        fi
        groups=""
        if (( plain_n )); then groups="plain"; fi
        consent=0
        permissions_shown=0
        entries="$perm_n entries"
        if (( perm_n == 1 )); then entries="1 entry"; fi
        if (( perm_n )); then
            if (( grant )); then
                consent=1
            elif [[ -t 0 && -t 1 ]]; then
                if (( dry )); then
                    consent=1
                    say "would ask" "settings.json: permissions" "$entries, at the prompt:"
                    show permissions
                else
                    say "needs your yes" "settings.json: permissions" "$entries, the standing permissions to review and to merge:"
                    show permissions
                    permissions_shown=1
                    printf '                  Write them into %s? [y/N] ' "$(tilde "$settings")"
                    read -r answer </dev/tty
                    case "$answer" in y|Y|yes|YES) consent=1 ;; esac
                fi
            fi
            if (( consent )); then
                groups="${groups:+$groups,}permissions"
                if (( dry && grant )); then
                    say "would install" "settings.json: permissions" "$entries"
                    show permissions
                fi
            else
                say "missing, yours" "settings.json: permissions" "$entries not written (no yes given): rerun with --permissions, or at a terminal"
                show permissions
                left+=("the permission entries (${perm_n}) of tools/user-setup/settings-pieces.json: tools/machine-setup.sh --permissions")
            fi
        fi
        if [[ -z "$groups" ]]; then
            if (( plain_n == 0 && perm_n == 0 )); then say ok "settings.json" "every piece is already merged"; fi
        elif (( dry )); then
            would_change=1
        elif py "$helper" merge "${merge_args[@]}" --groups "$groups" --write --stamp "$(date +%Y%m%d-%H%M%S)" >/dev/null; then
            say installed "settings.json" "$(tilde "$settings"): $groups"
            if (( plain_n )); then show plain; fi
            if (( consent && ! permissions_shown )); then show permissions; fi
        else
            say stopped "settings.json" "the merge failed"
            blocked=1
        fi
    fi
fi

# ------------------------------------------------------------------ 5. what is left to the player ---
echo
echo "5. left to you (never created here)"
agents_dir="${NAPPY_AGENTS_DIR:-$HOME/.config/nappy-agents}"
missing_roles=()
for role in claude-coder claude-orchestrator claude-reviewer; do
    if [[ -e "$agents_dir/$role.json" && -e "$agents_dir/$role.pem" ]]; then
        say ok "$role key" "$(tilde "$agents_dir")"
    else
        say "missing, yours" "$role key" "$role.json and $role.pem in $(tilde "$agents_dir")"
        missing_roles+=("$role")
    fi
done
if (( ${#missing_roles[@]} )); then
    echo "                  make them in your browser: uv run python tools/agent-identity.py create ${missing_roles[*]}"
fi
if [[ -f "$root/.env" ]]; then
    say ok ".env" "present in the clone (not read)"
else
    say "missing, yours" ".env" "in the clone: GOATCOUNTER_TOKEN=<token> for tools/goatcounter.sh"
fi
if have gh && GH_NO_UPDATE_NOTIFIER=1 GH_PROMPT_DISABLED=1 XDG_STATE_HOME="$scratch/state" XDG_CACHE_HOME="$scratch/cache" gh auth status >/dev/null 2>&1; then
    say ok "gh sign-in" "gh auth status"
else
    say "missing, yours" "gh sign-in" "gh auth login"
fi
if [[ -n "$path_note" ]]; then say "yours" "PATH" "$path_note"; fi
say "yours" "Claude Code sign-in" "run claude, then /login (this tool cannot read it)"
for item in ${left[@]+"${left[@]}"}; do say "yours" "settings" "$item"; done

echo
echo "next: tools/check.sh (imports the project and boots it headless; the first run is long)"

if (( blocked )); then exit 1; fi
if (( dry && would_change )); then exit 3; fi
exit 0
