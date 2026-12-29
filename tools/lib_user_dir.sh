#!/usr/bin/env bash
# Sourced by tools/agent-setup.sh and tools/prune-merged.sh: the folder in the person's own user data that a
# worktree from the time of the game in Godot has, so that it goes with the worktree.
#
# Such a worktree carries a git-ignored `override.cfg` that named a folder of its own for what Godot wrote,
# `Nappy-agent-<worktree name>`, directly under the platform's user-data base (`~/Library/Application Support/`
# on macOS, `$XDG_DATA_HOME` or `~/.local/share/` elsewhere), so that an agent's run never touched the player's
# save or logs. Nothing makes one any more, and a worktree without that file has no such folder.
#
# Bash 3.2-safe, like the rest of tools/.

# shellcheck source=tools/lib_platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib_platform.sh"

# Every such folder's name starts with this, and nothing else the tools delete does.
AGENT_USER_DIR_PREFIX="Nappy-agent-"

# The folder's name as checkout $1's override.cfg has it, or nothing when it has none.
agent_user_dir_name() {
    local cfg="$1/override.cfg" name
    [[ -f "$cfg" ]] || return 0
    grep -qx 'config/use_custom_user_dir=true' "$cfg" || return 0
    name="$(sed -n 's/^config\/custom_user_dir_name="\(.*\)"$/\1/p' "$cfg" | head -1)"
    printf '%s\n' "$name"
}

# Removes the folder of worktree $2 when $1, the name its override.cfg holds (what
# agent_user_dir_name read before the worktree went), is exactly `Nappy-agent-<$2>`: the delete
# takes its target from the worktree's own name and only checks the file agrees, so a copied or
# hand-edited override.cfg can never aim it at the player's folder or at another agent's.
# Prints what it removed.
remove_agent_user_dir() {
    local name="$1" worktree_name="$2" dir
    [[ "$worktree_name" =~ ^[a-z0-9][a-z0-9._-]*$ ]] || return 0
    [[ "$name" == "$AGENT_USER_DIR_PREFIX$worktree_name" ]] || return 0
    dir="$(platform_user_data_base)/$name"
    [[ -d "$dir" ]] || return 0
    rm -rf "$dir" && echo "removed user:// folder $dir"
}
