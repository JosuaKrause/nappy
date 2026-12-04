# crisp-newt — The import pass's editor re-saved the files open in the player's script editor, so no tool puts a file back · 2026-12-03 · not from an entry

**What was asked.** The player asked for the root of the rewrite of `docs/ARCHITECTURE.md` instead of
another note about it (GitHub Issue 1969). Every tool that runs Godot on the project armed
`tools/lib_import_restore.sh`, which reverted `docs/ARCHITECTURE.md` when its change was
whitespace-only and `project.godot` when only `;` comments and the `window/stretch/aspect` key were
stripped, and printed "reverted ..." about once a week. Its header said the writer was never
identified: an `--import` against a clean tree had not reproduced it.

**The cause.** `godot --headless --import` starts the editor, and the editor restores the script
editor's open tabs from the project's `.godot/editor/editor_layout.cfg` (`open_scripts`). The
player's checkout lists `res://docs/ARCHITECTURE.md` there. A tab opens a path, so `docs/.gdignore`
(which exists, and keeps Godot's file system out of `docs/`) does not matter. On the way out the editor
saves the open files, and with `text_editor/behavior/files/convert_indent_on_save` on (the default)
and `text_editor/behavior/indent/type` set to tabs (the player's setting) every leading run of spaces
becomes tabs: 297 lines of the file tree. The layout file is written by the player's own editor session,
so a clean clone and CI have no such tab, which is why the first try on a clean tree saw nothing.

**The reproduction** (a scratch copy of the project with the main checkout's `.godot/editor` copied
in, and a temporary `HOME` holding a copy of the player's editor settings; nothing in the main
checkout or the player's settings was touched). `--import` with the layout: 297 changed lines in
`docs/ARCHITECTURE.md`. Without `editor_layout.cfg` and `script_editor_cache.cfg`: none. With only
`editor_layout.cfg`: 297. With the layout's `open_scripts` entry for `ARCHITECTURE.md` removed: none.
With `--recovery-mode`: 297. With an `.editorconfig` (`indent_style = space`, for `*`, `*.md` and
`docs/**`): 297, the script editor does not read it for this save. With `convert_indent_on_save =
false` in the editor settings: none. With the indent type set to spaces: 504 changed lines, the other
direction. `--export-pack` with the layout, and the game's own runs: none, so `--import` is the one pass
the tools run that loads the layout. The transcripts' notices follow `check.sh`, `test.sh` and
`export-web.sh` runs, which all import. `project.godot` was byte-identical after every pass.

**What was built.** `tools/lib_godot_import.sh`'s `godot_import GODOT PROJECT_DIR` runs the import pass
with an editor-settings directory of its own (under `$HOME` on macOS, `$XDG_CONFIG_HOME` elsewhere,
for that one process) that holds only `convert_indent_on_save = false`, made for the call and removed
after it. `check.sh`, `test.sh`, `cost-table.sh` and `bake-atlases.sh` use it, and
`tools/test_cli_help.sh` fails a tool that runs a bare `--import`. `check.sh` in the scratch copy with
the player's layout leaves `docs/ARCHITECTURE.md` as it was. `tools/lib_import_restore.sh`, its arming
and EXIT-trap calls in ten tools, its tests and the sentences naming it are gone, so no tool prints
"reverted ..." again. `docs/ARCHITECTURE.md` leaves the files under `docs/` that make a pull request
not docs-only (`tools/ci_classify.py`): it was there so that `check.sh` would watch it for this rewrite,
and nothing else reads it.

**The half not reproduced.** `project.godot` losing its `;` comments and `window/stretch/aspect` was
seen in the main checkout in the first days of the net, and the header's cause was the editor
re-saving project settings. No pass reproduced it, the transcripts hold no "reverted project.godot"
from a real run (only from tests with a stand-in binary), and the net's other half is the one that
fired. The net is retired whole rather than kept for a rewrite nothing has shown since; if the file is
found stripped again, the cause is looked for then, with the editor state of that checkout.

**Rejected.** A `docs/.gdignore` (present already, and irrelevant to a tab). An `.editorconfig` (not read
by this save). Committing `docs/ARCHITECTURE.md` in the form Godot writes, tabs: it renders with the
tree's columns at the viewer's tab width. Editing the main checkout's layout or the player's editor
settings: not ours to touch; closing the file's tab in the editor would also stop it, until a Markdown
file is opened there again.

**A crash that was not this work's.** A Godot process (pid 15222, launched from Terminal at 21:43:32
-0500, the player's session, crashed 21:45:51 with EXC_BAD_ACCESS at 0x70, a null pointer on the main
thread; report copy under `.claude/briefs/designs/crash-2026-12-03/`) was asked about. It was not one of
this work's runs: every Godot run of the reproduction was headless (`--headless --import`,
`--export-pack`, and `tools/check.sh`'s import and boot), started from the agent's shell between 21:17
and 21:35 -0500 (02:17 and 02:35 UTC), and none ran after 21:35; the editor (`-e`) was never started.
The headless `--import` with the player's copied layout restored the open tabs and exited 0 every time
(about twenty runs), so it does not reproduce a crash.
