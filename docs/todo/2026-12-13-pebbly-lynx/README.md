priority: now

# pebbly-lynx — Machine setup: one tool brings a fresh clone to a working state · filed 2026-12-13

**Where this comes from.** The player's note of 2026-12-13, made in the orchestrating session while planning to move the
work from the Mac to WSL on Windows ([2026-12-13-pebbly-bunny](../../playtests/2026-12-13-pebbly-bunny.md), statements 1 to 3).
It asked for the move to be easy and for nothing Mac-specific to be lost:

> "When you say rewrite the Mac paths can we do it in a way that moving becomes easier? And we don't lose Mac specific stuff" (inbox #2174 in pebbly-bunny)

> "Or at least have a common set of stuff" (inbox #2174 in pebbly-bunny)

> "Yes let's get everything ready for later" (inbox #2174 in pebbly-bunny), said to the question "Should I queue the setup
> tool as a follow-up after the platform-layer PR?", where the setup tool installs and links the common set (the repo
> tools' per-machine file and the Claude Code user setup with its paths made home- and project-relative) on a new Mac or
> Linux machine, so that a move is clone, run one tool, sign in.

**Read as:** two pieces of tooling, in order. The first, **the platform layer**, is already being built on branch
`tooling-platform-layer` (brief `tooling-platform-layer`) and is **not** filed here: every tool asks one helper for its
Mac or Linux answer, the Mac's answers unchanged, per-machine values in an untracked `~/.config/nappy/machine.env`, and
one tool prints the memory and storage figures. **The second, this entry's one item, builds on it**: a machine-setup
tool that brings a fresh clone on a Mac or Linux machine (WSL included) to a working state. "Ready for later" reads as: both
merged before the move, so the move uses them.

*Not asked for:* the band `now` is the filer's reading, stated as a reading and not asked: "ready for later" answered a question about
queueing the setup tool after the platform-layer pull request, in a conversation about moving to WSL that afternoon, so
"later" means ready for that move, and the work belongs ahead of the entries that do not serve it. The note carried the label
`queue_now`, which the orchestrator set by mistake at capture (the appended comment on the note says so); the player named
no band. The tool's whole shape is
the filer's proposal too and is marked as such in the item, together with the one choice the player's words leave open.

**Items.** [machine-setup-tool](machine-setup-tool.md).
