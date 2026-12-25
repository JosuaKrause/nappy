# The write guard reads its program from a file

**Seen:** with the temporary volume full, the write guard (`.claude/hooks/github-write-guard.sh`) refuses every command. Its jq program is a here-document larger than a pipe holds, so the shell writes it to a temporary file first (pull request #2722 found this and left the guard as it was).

**What it takes:** the program stands in a file of its own beside the hook and is read with `jq -f`. On bash 3.2 (macOS) every here-document and here-string uses a temporary file, so the few others in the guard are looked at with it.

**What is judged:** an ordinary command passes the guard with no file able to be written in the temporary directory, and `tools/test_rules_hooks.sh` passes.
