priority: later

# misty-moose — The deploy's wait for CI and the release tags' root test · filed 2026-11-30

**Two defects of the deploy workflow's neighbors: the first from the review of pull request 1816, the second the orchestrating session's own reading of `tools/release-tags.py`, not a review's finding.**

- The deploy's 1500 s wait for CI spans CI's whole run (12 to 18.5 minutes), and it fired when CI sat queued for runners past it: deploy run 46222107843, 2026-11-29, failed that way. The next deploy (run 46223045364, pull request 1826) succeeded, so the site was only late. The wait is to be bounded by CI's start and not by its whole run, or to wait on the run's own end.
- `tools/release-tags.py site` sets `root_moved=` by comparing the release `tools/root-release.txt` names at the built commit with the one it names at that commit's first parent (`root_release_at(cwd, "<commit>^1")`). The first parent is the previous commit of main, which is not necessarily the last commit a deploy published, so when the deploy of the previous commit failed or was skipped, a root move made in it is read as no move at the next commit, and a failed build of main would not publish the root alone. Whether that case occurs with the present deploy is not established; the check against the last deployed commit is the alternative.

**Proposed, not asked for:** the band `later` (no route decision is touched), the filer's.
