# Playtest striped-badger — Find what rewrites docs/ARCHITECTURE.md into tabs and fix it at the root

2026-12-03.

## #1969

1. **The note.**

   > yeah let's get to the root of this instead of random notes like this

2. **Context** (the assistant's):

   Said in the chat on 2026-12-04, after the player pasted two lines a tool printed ("The rules for an atlas page: .claude/skills/illustrated-png/SKILL.md" from tools/bake-atlases.sh, and "reverted docs/ARCHITECTURE.md (its change matched the known rewrite; ...)" from tools/lib_import_restore.sh) and asked whether the space-to-tab rewrite of docs/ARCHITECTURE.md ever happened again. It has: transcripts show the revert firing on 2026-11-03, -07, -08, -15, -17, -19, -24 and in the player's run on 2026-12-04, with older matches back to 2026-09-09. The writer is unidentified (tools/lib_import_restore.sh's header; record polite-tapir-velvet-goose). Lead found: the Godot editor's own state has docs/ARCHITECTURE.md open in its script editor (.godot/editor/editor_layout.cfg open_scripts, script_editor_cache.cfg), and the editor's indent type is tabs (editor_settings-4.7.tres text_editor/behavior/indent/type = 0).

3. **Read as:** (the assistant's interpretation, not the player's words)

   Find what rewrites docs/ARCHITECTURE.md's spaces into tabs and stop it at the source, then retire the safety net that reverts it and the message it prints, rather than keep reverting and noting it.
