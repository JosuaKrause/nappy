# The bake imports when the class cache is stale

**What happens:** `tools/bake-atlases.sh` runs Godot's import pass (`tools/lib_godot_import.sh`) only when `.godot/global_script_class_cache.cfg` is missing. A cache that is present but stale, one built before a `class_name` was added, makes the bake's Godot run fail partway with a cascade of parse errors and leave some pages unbaked, and the script then reports "pages no group names" for pages whose groups exist. Seen in a checkout whose cache predated new classes; running the import pass and then the bake fixed it.

**What it should do:** the bake also runs the import pass when the cache is older than any script that declares a `class_name`, or when its own Godot run fails with that cascade, and says in one line that it did. The pass stays silent unless it fails, as the script's header says of it, and a bake with a fresh cache starts no pass.

**Files:** `tools/bake-atlases.sh` (the check before the bake, and its header comment, which says the pass runs only when the cache is missing), and `tools/test_bake_atlases.sh` or whichever test holds the script's checks, if there is one. **Waits for:** nothing, beyond the entry's note on when it may be built. **Not looked into yet:** whether the age check (a script newer than the cache, found with `find -newer`) is enough, or whether the failed run should also retry once after the pass, which the second half of "or" in the paragraph above asks; the builder says which and why.

**Check:** a checkout with a cache older than a new `class_name` script bakes every page with no cascade and reports no orphan pages; one with a fresh cache starts no import pass; one with no cache behaves as it does today. **cli-tools** and **using-tools** govern the file; the tool keeps its `--help`.
