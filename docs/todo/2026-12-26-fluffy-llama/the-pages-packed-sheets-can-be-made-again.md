# The page's packed sheets count as made again

**What there is.** `tools/page-files.py`, which comes with the new game's page (pull request #2970), keeps every picture sheet it has packed in `build/page-sheets/`, by the sheet's own checksum, and packs a missing one again. The folder is not on the list of ignored folders that can be made again, so a worktree that has built the page is kept from being removed.

The list is `REGENERABLE_IGNORED` in `tools/lib_regenerable_ignored.sh`. Two scripts read it: `tools/agent-setup.sh --remove`, which removes a detached checkout, and `tools/prune-merged.sh`, which retires a merged branch and prints the list in its `--help`.

**Built when:** `build/page-sheets/` is on the list, and the tests of both scripts hold it as they do the other folders.
