# A torn line is reported once

**What is seen:** `tools/agent-stats.py`, the counter of helpers' runs, keeps every torn line of its log and reports each one on every call, so a log with many of them prints a long note before each answer (third review of #3022).

**Done when:** a torn line is reported once.
