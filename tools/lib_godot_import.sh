# Runs Godot's import pass on a project without letting the editor rewrite files the player has open
# in the script editor, and says when the class cache that pass writes is behind the tree. Not a
# script of its own -- `source` it, then
#
#   godot_import GODOT PROJECT_DIR     # `GODOT --headless --import --path PROJECT_DIR`; Godot's own exit status
#   godot_missing_classes PROJECT_DIR  # every `class_name` the cache does not hold, one per line
#
# **What is asked of the cache is which classes it holds, not which files are newer.** A
# modification time says only that a script changed, which every ordinary edit does, so asking it
# would start an import pass after any edit. A `class_name` the cache has never heard of is what
# stops a script resolving, and it is exactly checkable: every name declared under src/ and tests/
# must appear in the cache's own `"class": &"Name"` list. It costs a couple of greps.
#
# **Why it exists.** `--import` starts the editor headless. The editor reopens the script editor's tabs
# from `.godot/editor/editor_layout.cfg` (a text file such as `docs/ARCHITECTURE.md`, whatever
# `docs/.gdignore` says, since a tab opens a path) and saves them on the way out; with
# `text_editor/behavior/files/convert_indent_on_save` on and the indent type set to tabs, that rewrites
# the file's leading spaces as tabs. Only a checkout whose editor was used has such a layout. The other
# passes the tools run do not load it. The record is `tools/decisions.sh crisp-newt`.
#
# **What it does.** Runs the import pass with an editor-settings directory of its own, holding one
# setting, `convert_indent_on_save = false`, so the save leaves a file's indentation as it found it.
# The player's own editor settings are neither read nor written. The directory is made for the call
# and removed on every way out of it (the function's body is a subshell, so its traps are its own and
# the caller's stay as they are); Godot looks for it under `$HOME` on macOS and under `$XDG_CONFIG_HOME`
# elsewhere, so only that variable is changed, for the one process.
#
# Bash 3.2-safe, like the rest of tools/.

# shellcheck source=tools/lib_platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib_platform.sh"

godot_missing_classes() {
    local project="$1" cache declared
    cache="$project/.godot/global_script_class_cache.cfg"
    declared=$(grep -rhE '^class_name [A-Za-z_][A-Za-z0-9_]*' \
            --include='*.gd' "$project/src" "$project/tests" 2>/dev/null \
        | awk '{print $2}' | sort -u)
    # A missing cache file counts as every name missing, which is the fresh-clone case.
    if [[ ! -f "$cache" ]]; then
        echo "$declared"
        return
    fi
    comm -23 <(echo "$declared") \
        <(grep -oE '"class": &"[A-Za-z_][A-Za-z0-9_]*"' "$cache" \
            | sed 's/.*&"//; s/"$//' | sort -u)
}

godot_import() (
    godot="$1" project="$2"
    tmp_root="${TMPDIR:-/tmp}"
    # No trailing slash: a `//` in the path Godot derives its user directory from makes it print an ERROR line.
    scratch="$(mktemp -d "${tmp_root%/}/godot-import-config.XXXXXX")" || exit 1
    trap 'rm -rf -- "$scratch"' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
    version="$("$godot" --version 2>/dev/null | sed -E 's/^([0-9]+\.[0-9]+).*/\1/')"
    case "$(platform_name)" in
        darwin) settings_dir="$scratch/Library/Application Support/Godot" ;;
        *) settings_dir="$scratch/godot" ;;
    esac
    mkdir -p "$settings_dir/app_userdata"
    printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\ntext_editor/behavior/files/convert_indent_on_save = false\n' \
        > "$settings_dir/editor_settings-${version:-4}.tres"
    case "$(platform_name)" in
        darwin) HOME="$scratch" "$godot" --headless --import --path "$project" ;;
        *) XDG_CONFIG_HOME="$scratch" "$godot" --headless --import --path "$project" ;;
    esac
)
