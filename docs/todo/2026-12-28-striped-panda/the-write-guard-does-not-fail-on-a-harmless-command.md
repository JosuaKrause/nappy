# The write guard does not fail on a harmless command

**What is seen:** when the own jq program of the write guard (`.claude/hooks/github-write-guard.sh`) fails on a command, a command that only reads, a `grep` or a `sed` of a source file, is denied. Three helpers met it on 2026-12-27. The denial holds the flag "(the guard's own jq program failed on this command, so it could not be checked)", but inside the ordinary message, "This command writes to GitHub (...) outside any agent identity", so a harmless command is called a write.

**What stays:** the guard refuses when it cannot decide. The record dappled-owl: "The guard fails closed, and passes no long text as an argument." The hook's header: "Every failure of the guard's own machinery denies (fails closed)", the program's failure among them, and tests force each failure.

**Done when:** the program does not fail on the harmless commands it failed on, each of them a case of the guard's tests; and a denial for the program's own failure says that and does not call the command a write. The failing commands are not kept anywhere, so finding one is the first step.

minty-walrus, tools that leave stale pictures or classes, holds another way the guard refuses everything, a full temporary volume.
