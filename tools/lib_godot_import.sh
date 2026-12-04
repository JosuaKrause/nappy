# Runs Godot's import pass on a project without letting the editor rewrite files the player has open
# in the script editor. Not a script of its own -- `source` it, then
#
#   godot_import GODOT PROJECT_DIR     # `GODOT --headless --import --path PROJECT_DIR`; Godot's own exit status
#
# **Why it exists.** `--import` starts the editor headless, and the editor restores the script
# editor's open tabs from the project's `.godot/editor/editor_layout.cfg` (`open_scripts`) -- a
# text file such as `docs/ARCHITECTURE.md` among them, whatever `docs/.gdignore` says, since a tab
# opens a path, not a resource. On the way out it saves them, and with the editor setting
# `text_editor/behavior/files/convert_indent_on_save` on (its default) and the indent type set to
# tabs (the player's setting), every leading run of spaces in a file open that way becomes tabs:
# `docs/ARCHITECTURE.md`'s file tree, 297 lines. The layout is written by the player's own editor
# session, so a checkout that was never opened in the editor, a fresh clone and CI included, has no
# such tab and shows nothing. Reproduced by an `--import` in a scratch copy with and without that
# layout: the rewrite follows the `open_scripts` entry and nothing else, and an `.editorconfig`
# with `indent_style = space` does not stop it. Of the passes the tools run, only `--import` loads
# the editor layout; the game's own runs, `--script` runs and `--export-pack` leave the file alone.
#
# **What it does.** Runs the import pass with an editor-settings directory of its own, holding one
# setting, `convert_indent_on_save = false`, so the save leaves a file's indentation as it found it.
# The player's own editor settings are neither read nor written. The directory is made for the call
# and removed after it; Godot looks for it under `$HOME` on macOS and under `$XDG_CONFIG_HOME`
# elsewhere, so only that variable is changed, for the one process.
#
# Bash 3.2-safe, like the rest of tools/.

godot_import() {
    local godot="$1" project="$2" tmp_root scratch version settings_dir status
    tmp_root="${TMPDIR:-/tmp}"
    # No trailing slash: a `//` in the path Godot derives its user directory from makes it print an ERROR line.
    scratch="$(mktemp -d "${tmp_root%/}/godot-import-config.XXXXXX")" || return 1
    version="$("$godot" --version 2>/dev/null | sed -E 's/^([0-9]+\.[0-9]+).*/\1/')"
    case "$(uname -s)" in
        Darwin) settings_dir="$scratch/Library/Application Support/Godot" ;;
        *) settings_dir="$scratch/godot" ;;
    esac
    mkdir -p "$settings_dir/app_userdata"
    printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\ntext_editor/behavior/files/convert_indent_on_save = false\n' \
        > "$settings_dir/editor_settings-${version:-4}.tres"
    case "$(uname -s)" in
        Darwin) HOME="$scratch" "$godot" --headless --import --path "$project" ;;
        *) XDG_CONFIG_HOME="$scratch" "$godot" --headless --import --path "$project" ;;
    esac
    status=$?
    rm -rf -- "$scratch"
    return "$status"
}
