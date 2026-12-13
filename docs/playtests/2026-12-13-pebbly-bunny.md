# Playtest pebbly-bunny — Making moving machines easy

2026-12-13. Said in the orchestrating session while planning to move the work from the Mac to WSL on Windows. The note is the player's (captured as inbox #2174); the three quote blocks are their words, in the order they were said.

## #2174

1. **The note.**

   > When you say rewrite the Mac paths can we do it in a way that moving becomes easier? And we don't lose Mac specific stuff

2. **The player's words.**

   > Or at least have a common set of stuff

3. **The player's words.**

   > Yes let's get everything ready for later

4. **Context** (the assistant's):

   Said in the orchestrating session on 2026-12-13, while planning to move the work from the Mac to WSL on Windows that afternoon. The first two lines answer my plan to rewrite the Mac-only paths in the copied files at move time. The third answers my question "Should I queue the setup tool as a follow-up after the platform-layer PR?", where the setup tool installs and links the common set (repo tools' per-machine file, the Claude Code user setup with its paths made home- and project-relative) on a new Mac or Linux machine, so a move is clone, run one tool, sign in.

5. **Read as:** (the assistant's interpretation, not the player's words)

   Two pieces of tooling, in order. First, the platform layer: every tool asks one helper for its Mac or Linux answer, Mac answers unchanged, per-machine values in an untracked ~/.config/nappy/machine.env; already being built on branch tooling-platform-layer. Second, a machine-setup tool that brings a new machine (Mac or Linux) to a working state from a clone: it checks or installs the programs, writes the per-machine file, and installs the common Claude Code user setup with no hard-coded home path, leaving secrets and sign-ins to the player. "Ready for later" reads as: both merged before the move, so the move uses them.

6. **Note** (the assistant's):

   The queue_now label on this note is the orchestrator's, not the player's: the player named no band. It was set by mistake at capture; read it as the filer's proposal.
