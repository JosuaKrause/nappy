# The recurring check of helpers runs into its limit

**What is seen:** `tools/agents-to-reassess.py`, which says which running helpers to look at, reads every transcript of the session whole at each run. A long session's transcripts come to gigabytes and the read takes minutes, so the orchestrating session's recurring check runs into its time limit.

**Done when:** it measures only the transcripts written within `--recent`, or all of them with `--all`, since an older one that is not running is not printed anyway, and a helper that is running and quiet for longer is still found, by the last lines of its transcript.
