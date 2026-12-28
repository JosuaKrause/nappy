# The write guard lets a read pass when it cannot check it

**What is seen:** when the jq program of the write guard (`.claude/hooks/github-write-guard.sh`) fails on a command, the guard denies it as one it could not check, a command that only reads or stays on this computer included. Three helpers met it on 2026-12-27, on a `grep` and on a `sed` of a source file.

**Done when:** the guard says that its own program failed, and lets a command pass that holds no verb which writes; a test in the guard's tests feeds it a command its program fails on. That a command without a write verb may pass is the finder's proposal. minty-walrus, tools that leave stale pictures or classes, holds another way the guard refuses everything, a full temporary volume.
