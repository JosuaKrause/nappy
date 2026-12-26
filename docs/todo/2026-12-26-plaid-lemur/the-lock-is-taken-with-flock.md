# The lock is taken with flock

**What there is:** `tools/build-web-template.sh` takes its lock with `mkdir`, so that two builds of one template do not run at once. The `mkdir` on this machine (uutils coreutils) can succeed for two processes that ask at the same moment for the same folder: of 300 tries of two at once, both succeeded in 98 in one run (in 30 in another, the builder's).

**Proposed, not asked for:** the lock is taken with `flock`.

**Built when:** two builds started at once leave one running and one refused, tried many times over.
