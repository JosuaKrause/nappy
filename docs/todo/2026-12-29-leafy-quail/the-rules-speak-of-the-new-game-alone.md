# The rules for working here speak of the new game alone

**What it is:** `CLAUDE.md` and the skills still name `src/`, `tests/` and tools that went with the old game's code (`tools/check.sh`, `tools/test.sh`,
`tools/shot.sh`, `tools/run.sh`). Draft pull request #3074 has their words ready but for what its description and the one of #3118 list, and #3073 those of the skills about the
game itself.

**With them:** `WAITING` in `tools/check_doc_paths.py`, which leaves those files out of the check for as long as they name what is gone, comes out.

**Done when** `./tools/lint.sh` passes without `WAITING`, and no skill sends anybody to a file or a command that is not there.
