# Runs Godot's import pass on a project without letting the editor rewrite files the player has open
# in the script editor. Not a script of its own -- `source` it, then
#
#   godot_import GODOT PROJECT_DIR     # `GODOT --headless --import --path PROJECT_DIR`; Godot's own exit status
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
# and removed after it; Godot looks for it under `$HOME` on macOS and under `$XDG_CONFIG_HOME`
# elsewhere, so only that variable is changed, for the one process.
#
# Bash 3.2-safe, like the rest of tools/.

# shellcheck source=tools/lib_platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib_platform.sh"

godot_import() {
    local godot="$1" project="$2" tmp_root scratch version settings_dir status
    tmp_root="${TMPDIR:-/tmp}"
    # No trailing slash: a `//` in the path Godot derives its user directory from makes it print an ERROR line.
    scratch="$(mktemp -d "${tmp_root%/}/godot-import-config.XXXXXX")" || return 1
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
    status=$?
    rm -rf -- "$scratch"
    return "$status"
}
