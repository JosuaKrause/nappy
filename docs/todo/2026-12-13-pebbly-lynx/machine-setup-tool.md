# The machine-setup tool: one command brings a fresh clone to a working state

**What it is.** One entry point, `tools/machine-setup.sh`, run once in a fresh clone on a Mac or a Linux machine (WSL
included). When it ends, the clone is ready for `tools/check.sh`, and what is left for the player is a short list of what
only they can do (secrets and sign-ins), each with its command. It builds on the platform layer
(`tools/lib_platform.sh`, the per-machine file `~/.config/nappy/machine.env`, branch `tooling-platform-layer`, brief
`tooling-platform-layer`): it asks that layer which platform it is on and which keys the per-machine file reads, and does
not redo its work. **It cannot be built before that branch has merged**: the builder starts from `origin/main` with the
layer in it, and reads `tools/lib_platform.sh`, its header's list of keys and the layer's tests first.

**Steps, in this order, each printed as one line (`ok`, `would install`, `installed`, `missing, yours`):**

1. **The programs.** Checked with `command -v`, and a version where it matters. Required: **Godot 4.7.2** (the version
   `tools/web-template/pins.env` pins as `GODOT_VERSION` and `.github/workflows/ci.yml` carries as `GODOT_VERSION`; the tool reads
   the first; no test ties the two together today, so the builder adds one, `tools/test_godot_version_pins.sh` or a case in the
   tool's own test, that fails when they differ, and lists it under The tests)), **uv**, **gh**, **git**, **ripgrep** (the tools and the skills name
   `rg`), **jq** (the hooks under `.claude/hooks/` and the status line read JSON with it, and a hook that finds no `jq`
   lets everything through, so a missing `jq` is a failure and not a warning), **python3** (two hooks run `python3 ...`),
   **curl** and **unzip** (the Linux Godot download), **ffmpeg** and **ffprobe** (`tools/clip.sh`, `tools/record.sh`,
   `tools/trailer.sh`, `tools/test_clip.py`, the capture tools). Optional, reported and never installed: **node**
   (`tools/web-template/`'s browser check) and the Godot 4.7.2 web export templates (`tools/export-web.sh` says where they
   go). The builder finds anything this list misses by reading each tool's `--help` and searching `tools/` and
   `.claude/hooks/` for `command -v`.
   - **macOS:** Homebrew (`brew install uv gh git ripgrep jq ffmpeg`); Godot is read from the platform layer's answer
     (`/Applications/Godot.app/Contents/MacOS/Godot` today) and is only checked, never replaced; with Godot missing it is
     downloaded as `Godot_v<version>-stable_macos.universal.zip` into `/Applications`.
   - **Linux (WSL included):** `apt-get` on Debian and Ubuntu, with `sudo` shown before it runs; `uv` from its official
     installer script; `gh` from `apt` when the archive has it and otherwise the GitHub CLI's apt repository lines printed
     for the player to run; Godot as the CI does (`Godot_v<version>-stable_linux.x86_64.zip` from the release page into
     `~/godot/`, named `godot-bin`), checked against the release's published checksum file before it is made executable.
     Another package manager (dnf, pacman) is named in the report as unsupported, and what is missing is listed with
     nothing installed.
   - **WSL:** a clone under `/mnt/` is reported (slow file system, the Godot import and the test runs suffer), and the
     tool says to clone into the Linux home instead; nothing is moved.
2. **The per-machine file.** `~/.config/nappy/machine.env` is written only for keys that are missing and only with values
   the tool found (the Godot binary's path). A key already there is never rewritten, and a file with only the player's own
   keys is left byte for byte as it is.
3. **The repository's own setup.** `uv sync` in the clone (the `.venv`). The tool does **not** run Godot (one Godot run at
   a time is the agents' rule, and a first import is long): its last line names `tools/check.sh` as the player's first
   command.
4. **The common Claude Code user setup**, installed from copies checked in under `tools/user-setup/`, which hold no home
   path and no repo path (the one placeholder, `@NAPPY_REPO@`, is replaced at install by the main checkout of the clone the
   tool runs in, never a worktree). `tools/check_local_paths.py` does not read
   `tools/user-setup/` (its scope is the docs and the queue's files), so the builder adds the check: a case in
   `tools/test_lib_machine_setup.py` that fails when a template holds a home folder's absolute path or a fixed scratch path
   in the system's temp folder (the player's current status line writes its input to such a fixed file, which is what it must
   catch), or extends the checker's scope to the
   folder with its own tests; the pick is the test in `test_lib_machine_setup.py`:
   - `statusline.sh`:
   - `statusline.sh` to `~/.claude/statusline.sh` (a copy of the current status line; it writes its scratch file under
     `${TMPDIR:-/tmp}`, not a fixed path, and needs `jq`);
   - `orchestrator-helpers.js` to `~/.claude/nappy-orchestrator-helpers.js` (the orchestrator's helper functions; the clone's
     path replaces the placeholder, nothing else changes);
   - **the user-settings pieces**, merged into `~/.claude/settings.json` from `tools/user-setup/settings-pieces.json`:
     `statusLine` (command `bash ~/.claude/statusline.sh`), the `permissions.allow` rules that name
     `tools/agent-identity.py run ... prune-merged.sh` and the reviewer's `gh pr review` and `pulls/*/reviews` lines, and the
     `autoMode.environment` lines that carry the player's standing permissions: the pull-request review permission and the
     orchestrating session's permission to merge. **committing**, "Merging", gives the rule, restated here in the entry's own words: Claude Code's auto-mode classifier
     reliably honors a standing permission only when it is in the player's own `~/.claude/settings.json`, so the repository's
     own files and the skills cannot carry it. The player's standing permission to merge as the orchestrating session is
     inbox #1063 in gentle-walrus. The repo path inside an `autoMode` line is written `~`-relative when the
     clone is under the home folder and as the clone's absolute path otherwise.
   - **What it never touches:** the player's other settings (`model`, `env`, `skillOverrides`, hooks, `tui` and the rest),
     `~/.claude/CLAUDE.md`, the memory folder, the repository's own `.claude/settings.json`, and anything Codex (frozen,
     `CLAUDE.md`, "Codex integration is frozen").
   - **The merge is by key and by the identity of the line.** An `allow` rule is added when no equal string is there; an
     `autoMode.environment` line is found by its fixed opening words (`**PR review in nappy`) and replaced when its text
     differs and added when absent; a `statusLine` already set to something else is left and reported, since the player may
     have their own. The file is read and written as JSON with its key order kept, and the old file is saved as
     `settings.json.bak-<timestamp>` beside it only when something changes. A `settings.json` that does not parse stops the
     step with its position, and nothing is written.
   - **The permission entries are written only with the player's yes** (the filer's proposal, open to overturn). The
     entries that grant the orchestrating session its standing permissions to merge and to review (the `allow` rules and the
     `autoMode.environment` lines) are a consent, and the tool does not write one the player did not give in that run. It
     prints the diff of every change it would make to `~/.claude/settings.json`, then asks for a yes at the prompt for the
     permission entries, or takes the explicit flag `--permissions` instead of the prompt. With no terminal and no flag it
     writes none, and lists them under what is left to the player. The other pieces (`statusLine`) are written without a
     prompt.
5. **What is left to the player, named and never created.** Secrets: the GitHub App keys, one `<role>.json` and one
   `<role>.pem` each for `claude-coder`, `claude-orchestrator` and `claude-reviewer` under
   `${NAPPY_AGENTS_DIR:-~/.config/nappy-agents}` (`tools/agent-identity.py` says how a role is made; the tool names the exact
   command), and the clone's `.env` (`GOATCOUNTER_TOKEN` for `tools/goatcounter.sh`). Sign-ins: `gh auth status` not logged
   in, and Claude Code not signed in (the tool cannot read that reliably, so it prints `claude` and `/login` as the step and
   claims no result). The Codex roles are not asked for. A secret is never printed, read, copied or written by the tool; it
   looks at the file names in that folder and no further.

**Flags** (**cli-tools**: `--help` and `-h`, every other flag or argument rejected before any work starts, the flag list in
one place):

- **`--dry-run`** runs every check and prints the lines above, the settings diff included, and changes nothing: no install,
  no download, no file written or created, no backup, no `uv sync`. Its exit code is 0 when nothing needs doing and 3 when
  something would change, so a person or a test can tell.
- **`--permissions`** gives the yes for the permission entries in advance, for a run with no terminal; with `--dry-run` it
  only previews them.
- **`--no-install`** installs no program, and **still performs steps 2 to 5**: it writes `~/.config/nappy/machine.env`, runs
  `uv sync` when `uv` is there, writes `~/.claude/statusline.sh`, `~/.claude/nappy-orchestrator-helpers.js` and the
  non-permission pieces of `~/.claude/settings.json`, and writes the permission entries on a yes. It is cautious for programs
  only; `--dry-run` is the one flag that writes nothing.
- Nothing else; there is no `--force`, because nothing is overwritten that the player may have edited.

**Running it twice changes nothing more.** Every step is "make it so, and say nothing changed when it already is": a program
present is not reinstalled, a file equal to its template is not rewritten (no new mtime, no backup), a settings piece
already merged adds nothing. The second run prints the same list with every line `ok`, and exits 0.

**macOS keeps its own answers.** Where the Mac differs (Homebrew, the Godot path, `sed`, `stat`), the tool asks the platform
layer, and the Mac branch holds exactly the commands the player's Mac runs today; the Linux branch is added beside it, never
in place of it. Run on this Mac with `--dry-run`, the tool prints `ok` for every line it can check there.

**Proposed, not asked for.** The player asked for a common set, per-machine files, the Mac's specifics kept, and the setup
ready for later (inbox #2174 in pebbly-bunny). Everything above that names a mechanism is the filer's proposal and open to
the player's correction: the tool's name and shape (one bash entry point with a small Python module for the settings
merge), the folder `tools/user-setup/`, the placeholder, `apt` and Homebrew as the only installers, the exit code 3, the
`.bak` file, and that the tool writes the player's standing permissions into their settings only on a yes (step 4).

**One open choice, built on the filer's pick and open to the player's overturn.** Whether a plain run (no flag) installs the
missing programs or only reports them. **The pick: it installs.** What a plain run does to the machine: on Linux `sudo apt-get install` (a password prompt), `uv` from a
piped installer script, and a Godot download into `~/godot/`; on the Mac `brew install` (no `sudo`), and a Godot download into
`/Applications` only when Godot is missing. **Its cost** is that a first run changes the machine in ways the player has not
looked at yet, and a download or an installer script runs unreviewed; `--dry-run` shows all of it beforehand, and `sudo` is
shown before it runs. The reason is that "clone, run one tool, sign in" is the player's own picture of a move (inbox #2174 in
pebbly-bunny). The other answer, report only, ends the first run with a list the player types in by hand; it costs the move
one more step per missing program. `--no-install` is cautious for programs only ("Flags"), and `--dry-run` is the only flag
that changes nothing.

**What it must not do while it is built.** The tool and its tests never write the real `~/.claude`, `~/.config` or `~/godot`:
every test runs with a throwaway `HOME` and a `PATH` of stubs, and the builder runs the tool on this Mac only as
`--dry-run`, with `HOME` pointing at a copy of the player's `~/.claude/settings.json`, to see the diff it would apply to the
real one. The builder never signs in anywhere, never creates a key under `~/.config/nappy-agents`, and starts no Godot.

**The tests.**

- **`tools/test_machine_setup.sh`**, bash only, in CI beside `tools/test_agent_setup.sh` (a step in `.github/workflows/ci.yml`
  before uv is installed, on `ubuntu-latest`): a throwaway `HOME`, a `PATH` of stub programs (`brew`, `apt-get`, `sudo`,
  `curl`, `unzip`, `gh`, `uv`, and the runner's real `jq`), and a stub `uname` that prints `Darwin` for the faked macOS
  branch and `Linux` for the Linux one. Cases: a first run on the Linux branch installs what the stubs record being asked
  to install, writes the per-machine file, installs the three user-setup files with the placeholder replaced and produces
  the merged settings; the same run on the faked Darwin branch asks `brew` and never `apt-get`, and keeps the Mac's Godot
  path; **`--dry-run` leaves the whole throwaway tree byte for byte as it was** (a hash of every file and mtime before and
  after) and exits 3 when something would change; **a second run changes nothing** (the same hash, exit 0, no new backup
  file); an existing `machine.env` key, the player's own `settings.json` keys, an own `statusLine` and an own `autoMode`
  line all survive; with no terminal and no `--permissions`, no permission entry is written and each is listed as left to the player, and with the flag all are; a missing secret is reported by name and no file is created under `~/.config/nappy-agents`; a
  `settings.json` that is not JSON stops the step and is left as it was. `tools/test_cli_help.sh` already runs `--help` and the
  rejection of every shell tool, and covers this one once it exists.
- **`tools/test_lib_machine_setup.py`** (pytest through `tools/pycheck.sh`) for the settings merge itself: the pieces file
  against several settings files (empty, only the player's keys, the lines already merged, a changed `autoMode` line, a
  `statusLine` of their own), key order kept, idempotence as `merge(merge(x)) == merge(x)`, and that no output string holds
  the home folder of the machine that runs the test.
- **No path in the templates**: the case in `test_lib_machine_setup.py` named in step 4 (`tools/check_local_paths.py` does not read the
  folder); and **a test that `GODOT_VERSION` in `tools/web-template/pins.env` and in `.github/workflows/ci.yml` agree**, in the
  file the builder names in step 1.

**Built cold.** Read **cli-tools**, **python-tooling**, **using-tools**, **verify**, **committing** and **designing-classes** whole
first. Read: `tools/lib_platform.sh` and its tests (the platform layer, once merged; it decides every Mac or Linux answer
used here), `tools/agent-setup.sh` and `tools/test_agent_setup.sh` (a setup tool and its throwaway-repo test, the shape to
follow), `tools/test_cli_help.sh` and `tools/test_cli_help.py` (the help and rejection checks), `tools/check_local_paths.py`,
`tools/agent-identity.py`'s header (the role files), `.github/workflows/ci.yml` (`GODOT_VERSION`, where the shell tool tests
run, the Linux Godot download steps) and `tools/web-template/pins.env`. The three files to be copied are the player's, on the
player's machine and not in the repository: the status line `~/.claude/statusline.sh`, the orchestrator's helper functions
`~/.claude/nappy-orchestrator-helpers.js`, and the pieces of `~/.claude/settings.json` named above. The orchestrator hands the
builder copies in a folder under the main checkout's `.claude/briefs/`. The **using-tools** skill's catalogue gains the entry
point and one sentence, "a move is clone, run `tools/machine-setup.sh`, sign in"; `docs/` gains no new document. Files:
`tools/machine-setup.sh` (new), `tools/lib_machine_setup.py` (new, the settings merge), `tools/user-setup/` (new),
`tools/test_machine_setup.sh` (new), `tools/test_lib_machine_setup.py` (new), `.github/workflows/ci.yml` (one step),
`.claude/skills/using-tools/SKILL.md`. The decision record is written by the build under the entry's name
(`tools/new-name.sh decision --entry pebbly-lynx`).
