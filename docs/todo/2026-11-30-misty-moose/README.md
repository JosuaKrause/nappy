priority: later

# misty-moose — The deploy's wait for CI and the release tags' root test · filed 2026-11-30

**Two defects of the deploy workflow's neighbors, filed from the review of pull request 1816.**

- The deploy's 1500 s wait for CI spans CI's whole run (12 to 18.5 minutes), and it fired when CI sat queued for runners past it: deploy run 46222107843, 2026-11-29, failed that way. The next deploy (run 46223045364, pull request 1826) succeeded, so the site was only late. The wait is to be bounded by CI's start and not by its whole run, or to wait on the run's own end.
- `tools/release-tags.py` decides "root moved" against the parent commit, not against the last deployed commit, so two merges in a row can hide a move of the root from the second.

**Proposed, not asked for:** the band `later` (no route decision is touched), the filer's.
