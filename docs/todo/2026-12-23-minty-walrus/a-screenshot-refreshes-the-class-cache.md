# A screenshot refreshes the class cache after a pull

**Seen:** after a pull that adds a `class_name`, `tools/shot.sh` starts the game with the old class cache and every script that names the new class fails to parse. `tools/run.sh` finds the missing classes and rebuilds first.

**The cause:** `tools/shot.sh` asks only whether the atlas pages are stale.

**What it takes:** `shot.sh` asks what `run.sh` asks (`godot_missing_classes`, `tools/lib_godot_import.sh`, and the textures not yet imported), from one place both use.

**What is judged:** a capture on a tree with a new class and current atlas pages writes its picture, held by a case in `tools/test_cli_help.sh`.
