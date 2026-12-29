---
name: cli-tools
description: What every command-line entry point owes — help on --help and -h, rejection of anything it does not understand before any work starts, and one place the flag list lives. Load this BEFORE adding or changing anything under tools/, or the game's own dev flags.
---

# Command-line entry points

- **`--help` and `-h` print the usage and exit 0**, and nothing else happens on that path.
- **An unknown flag, a missing value or a stray word is rejected** before any work starts.
- **The flag list lives in one place per tool.**
- **A new tool ships with a test of both paths**, in `tools/test_cli_help.sh` or `tools/test_cli_help.py`.
- **A new tool adds its row to the using-tools catalogue in the same commit.**

**Everything reachable from a shell prints help and refuses what it does not understand**
(M100-small-real-and-nobodys-every-command-line-entry-point-owes-help). That is every script in
`tools/`, shell or Python, and the game's own dev-flag surface behind `tools/game.sh serve`, `shot` and `burst`
and the page's address.

Three obligations, each checked before the tool does anything else:

- **`--help` and `-h` print the usage and exit 0.** The usage names every flag, what it takes, and
  one example. Nothing else happens on that path — no build, no server, no browser, no file written.
- **An unknown flag, a flag missing its value, or a stray word is rejected**: the usage on stderr,
  a non-zero exit, and again nothing else happens. A tool that forwards arguments to something
  else validates them first; forwarding is not a reason to accept anything.
- **The flag list lives in one place per tool.** A script that forwards dev flags to the game
  reads its list from where the game declares them, or the two drift within a milestone. `README.md`'s
  flag section is documentation of that list, not a second copy of it.

**Why it is a rule and not a nicety.** A tool that ignores what it does not know turns a typo into
the wrong run — a screenshot rig on the wrong day, a game launched when the player asked what the
flags were — and the failure is silent until somebody reads the log. On this project a window that
opens also takes the player's own screen, so the wrong run costs more than a wasted second.

**A new tool ships with a test of both paths**: run it with `--help` and with a flag it does not
know, and assert that neither did the work. `tools/test_cli_help.sh` holds the shell tools' cases
and checks that `README.md`'s flag section agrees with the game's own table; `tools/test_cli_help.py`
holds the Python tools' cases and runs under `tools/pycheck.sh`. A new tool adds its two cases to the
one that matches.

**A new tool also adds its row to the using-tools catalogue**, in the same commit — see
`.claude/skills/using-tools/SKILL.md`, which `tools/test_cli_help.sh` checks against every
`tools/*.sh` and `tools/*.py` entry point.

**The dev-flag list is the game's, read live.** `game/crates/rows/src/dev_flags.rs` declares every flag
and its arity in one table; `tools/game_run.py` reads it for `tools/game.sh serve`, `shot` and `burst`, so a flag
added to the game is accepted without a second edit and a flag the game does not know is rejected before
any work starts. Which of those flags the page does nothing with is that script's `NOT_YET`: it refuses
them, and a change that makes the root act on one takes its name out.

**A feature is tied to a flag the environment informs, never to the environment itself**, and the override
stays, so that for one the telemetry can be had when it is needed (PLAYTEST-25 1). The platform is the
flag's default and the flag is what the code reads: a branch that only the browser or a touchscreen can
enter is one no test and nobody at a desk can look at.
