#!/usr/bin/env bash
# Sourced by tools/agent-setup.sh, tools/prune-merged.sh, tools/telemetry.sh and tools/stats.sh:
# where a checkout's `user://` folder is.
#
# The player's game and editor write to Godot's default folder for this project (`Nappy`): logs/,
# telemetry/, save.json. An agent's Godot runs must never write there, or they would rotate the
# player's logs away and could touch their save. A worktree made by tools/agent-setup.sh therefore
# carries a git-ignored `override.cfg` (Godot reads it over project.godot) that turns on
# `application/config/use_custom_user_dir` and names a folder of its own,
# `Nappy-agent-<worktree name>`. Godot puts a custom folder directly under the platform's user-data
# base (`~/Library/Application Support/` on macOS, `$XDG_DATA_HOME` or `~/.local/share/` elsewhere),
# beside the default `Godot/app_userdata/` one, not inside it. The editor's recovery-mode lock stays
# in the default folder. project.godot never sets these keys (tools/lint.sh fails when it does).
#
# Bash 3.2-safe, like the rest of tools/.

# Every agent's folder name starts with this, and nothing else the tools delete does.
AGENT_USER_DIR_PREFIX="Nappy-agent-"

# The platform's user-data base, the folder a custom user:// folder is made in.
godot_user_data_base() {
    case "$(uname -s)" in
        Darwin) printf '%s\n' "$HOME/Library/Application Support" ;;
        *)      printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}" ;;
    esac
}

# The custom folder name checkout $1's override.cfg sets, or nothing when it sets none.
agent_user_dir_name() {
    local cfg="$1/override.cfg" name
    [[ -f "$cfg" ]] || return 0
    grep -qx 'config/use_custom_user_dir=true' "$cfg" || return 0
    name="$(sed -n 's/^config\/custom_user_dir_name="\(.*\)"$/\1/p' "$cfg" | head -1)"
    printf '%s\n' "$name"
}

# The folder `user://` is in checkout $1 (a worktree's own, or the default one the player's runs
# use for a checkout with no override.cfg).
godot_user_dir() {
    local name
    name="$(agent_user_dir_name "$1")"
    if [[ -n "$name" ]]; then
        printf '%s/%s\n' "$(godot_user_data_base)" "$name"
    else
        case "$(uname -s)" in
            Darwin) printf '%s\n' "$HOME/Library/Application Support/Godot/app_userdata/Nappy" ;;
            *)      printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/Nappy" ;;
        esac
    fi
}

# Writes worktree $1's override.cfg, naming the folder for worktree name $2. Overwrites one that is
# there, so it is also the repair for a worktree made before the file existed.
write_agent_override() {
    printf '%s\n' \
        '; Written by tools/agent-setup.sh, never committed: this worktree'"'"'s Godot runs keep their' \
        '; own user:// folder, apart from the player'"'"'s.' \
        '[application]' \
        '' \
        'config/use_custom_user_dir=true' \
        "config/custom_user_dir_name=\"$AGENT_USER_DIR_PREFIX$2\"" > "$1/override.cfg"
}

# Removes the agent folder of worktree $2 when $1, the name its override.cfg holds (what
# agent_user_dir_name read before the worktree went), is exactly `Nappy-agent-<$2>`: the delete
# takes its target from the worktree's own name and only checks the file agrees, so a copied or
# hand-edited override.cfg can never aim it at the player's folder or at another agent's.
# Prints what it removed.
remove_agent_user_dir() {
    local name="$1" worktree_name="$2" dir
    [[ "$worktree_name" =~ ^[a-z0-9][a-z0-9._-]*$ ]] || return 0
    [[ "$name" == "$AGENT_USER_DIR_PREFIX$worktree_name" ]] || return 0
    dir="$(godot_user_data_base)/$name"
    [[ -d "$dir" ]] || return 0
    rm -rf "$dir" && echo "removed user:// folder $dir"
}
