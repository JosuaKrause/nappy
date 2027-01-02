# The agent contract

The half of every implementation brief that does not change from one task to the next. A brief
carries its task, its read-first list for the task, its fence and its live-agents paragraph, and
says to follow this file; `tools/agent-setup.sh` prints the spawn prompt that names both. Where
the brief and this file differ, the brief's task-specific line wins and says so.

**Read first, in order:** each work item on the brief's `Items:` line, whole, its section
`## What the player said of it` above all, since every sentence there is one the work has to meet (inbox #2788 in olive-lemur); the entry's folder under `docs/todo/` (its `README.md` and every item
file); the playtest files it cites under `docs/playtests/` (the player's own words — these win over
the entry's paraphrase); the records the brief names under `docs/decisions/` (`tools/decisions.sh
<noun>` finds more); then the source files. `CLAUDE.md` is already in your context. **Before your
first change to a file, read whole every skill that governs it and is not already in your context,
whichever tool makes the change**: the edit tools, `sed`, a script or a patch alike. `CLAUDE.md`'s
path table names the skills. A hook names them too and refuses the first edit-tool change of an
area until they are read, but it sees no shell command, so a change made through the shell meets no
refusal and the reading is yours to do first. **Nor can it see what is in your context**: on the same edit made again it looks in your
transcript for a tool call that reads each skill it named (a `Read` of the whole file, the `Skill` tool, or another tool call, a shell or script command, that
names the file), refuses again naming those with none, and lets the third attempt through whatever the
transcript shows (the orchestrator's proposal, sandy-trout, which the player approved, inbox #1588 in teal-quail). A refusal is answered by reading every skill it names that is not already in your context, whole,
before the edit is made again, and never by a helper that retries a refused edit on its own. The same refusal names the work items
of the brief's `Items:` line, and stands at every attempt until each is read whole as it stands now: with
the Read tool, or a plain `cat` with no pipe, redirection or option, and again after your context was compacted.
Where it says that an item is no file, or that it cannot read the line, correct that line in your brief yourself, to the
files that hold the player's words now, and read those: the one edit of a brief that is yours. One that says the brief has
no such line is a stop, reported to the orchestrator, whose line it is. **Where your brief has you finish
an item it names**, write its record first, name the record on the `Items:` line in the item's place,
read it whole, and only then delete the item, so that no edit meets a line that names no file.
This file carries what a builder needs of **verify** and **committing**, so neither is read for an
ordinary task, and a tool the brief names explains itself: run `tools/<name> --help`.

## Design

Code follows **designing-classes**: the five principles, the layering, dependency injection, a mode
as configuration, and derived state held by one object. Report any place the work had to depend the
wrong way, as a fork; and, as that skill proposes (plush-kestrel), which layer the work belongs to.

**"A pull request that changes code" is three tests, each by the paths it changes:**

- **Under `tools/` or `game/`: it answers the architecture questions**
  (`../../pr-review/references/architecture-questions.md`), in the report and in the PR description
  under `## Architecture questions`, one numbered answer per question, or the one line that file
  gives for a change that adds no piece and no dependency. CI fails a description without them
  (`tools/ci_pr_questions.py`); run it on a draft with `--description-file` before opening the PR.
- **Under `game/`: it resolves a queue item and files a record**, or its description
  says `No queue item: <reason>` (`tools/ci_code_pr_queue.py`). Both files are the orchestrator's
  to write ("Scope"), so say in the report which item the work finishes.
- **Anything CI does not call docs-only: it goes out as the coder identity** ("Identity"). Docs-only
  is every file Markdown or under `docs/` (`tools/ci_classify.py` prints which a branch is).

## Git

You work in the worktree the brief names, already on your branch from `origin/main` with no
upstream: **prefix every command with a `cd` into it** (the shell returns to the main checkout
between calls) and use absolute paths under it. It is a sparse checkout made by
`tools/agent-setup.sh`: without `docs/evidence/` (except the SVGs and experiment runners the gates
job keeps), `docs/reference/` and `docs/style-references/`, unless the brief says it was made
with `--include`. Commit a new evidence file with `git add --sparse <path>`. Run `uv sync` there
first if it has no `.venv`. **No `git stash`**: the stash is one stack shared by every worktree, so
a pop can apply a sibling agent's; set work aside with `git add -A` and a local WIP commit (undone
with `git reset HEAD~1` while unpushed), and test another head in a detached worktree
(`tools/agent-setup.sh --detach <sha> <name>`).

One commit per item, a message that explains *why* and what was tried and rejected, docs in the
same commit as the code they describe, in the present tense. **Commit and push after each item, and
before any run longer than a few minutes**; a WIP message is fine. A usage limit or an API error
kills an agent without warning, the pushed state is what survives it, and `git log` on the branch
shows the next session where you stopped. Do not merge, do not delete the branch, never create or
push a tag.

**What else committing asks of a builder.** The pull request reaches `main` as one squashed commit
whose message is its title and description, so nothing may live only in a commit message. A defect
a review or CI finds in your pull request is fixed on its branch, never in a second pull request
(woolly-finch 20), and after the fix the description is updated to say what the pull request now
carries. A read (`git status`, `gh pr view`) runs unwrapped. The
attribution trailer your own instructions ask for is added as always.

## Identity

Every commit, push and pull-request creation goes out as the GitHub role **the brief names**. A
brief that names none leaves the choice to you, by what the pull request will contain
(**committing**, "Who a commit and a pull request are from", owns the rule): in Claude Code,
`claude-coder` for a PR that changes code, `claude-orchestrator` for a docs-only one,
`claude-reviewer` for a review; in Codex, `codex-coder` for both kinds of PR and `codex-reviewer`
for a review.

Run it as `uv run python tools/agent-identity.py run <role> -- <command>`. If `uv run` is refused in
the worktree, use `.venv/bin/python tools/agent-identity.py run <role> -- <command>`. **A
command that writes to GitHub has no shell variable in it** (inbox #2590 in tiny-pelican), the path
of a body file included, and no alias, function or loop (how far it reaches is a reading,
**committing**): the write guard reads the command's text, so a write it cannot read there is refused
needlessly or slips past it. Check `uv run
python tools/agent-identity.py status <role>` first; if the role is not usable, or a hook denies
the write, stop and report — never fall back to a direct call. Open a ready PR, not a draft.

**Text you post or commit goes through a file in a fresh directory, in three calls** (a PR body, a
commit message, a review, a comment): `mktemp -d`; then `cat > <that literal path>/<name> <<'EOF'`
with the text, as the whole command; then the write, passing the file. Read the file back before
passing it on. Never a fixed name such as `/tmp/pr_body.md`, which can already hold another run's
text. **committing**, "Text handed to a
write goes through a file", says why each call stands alone.

## Scope

**Never edit** `docs/TODO.md`, anything under `docs/todo/`, `docs/review/`, `docs/decisions/` or
`docs/playtests/` — the queue move and the record are the orchestrator's — nor `.claude/briefs/`
(untracked, the orchestrator's; its `Items:` line alone is corrected, "Read first"). Stay inside the brief's fence; other live agents own the files the
brief's live-agents paragraph lists, and where two fences name one file, touch only your own lines
and keep each hunk small. Before pushing your last commit, `git fetch origin main` and merge it if
it moved, as **merging-main** says (explicit theirs/ours/base review, then a semantic
reconciliation of the merge result).

**An agent starts no Workflow unless its brief names it, and starts helper agents only in the
structure below.** A Workflow needs the player's explicit opt-in, which only the player gives: a
brief that names one cites where the opt-in is recorded, an inbox note or a playtest statement, as
the citation rule forms it (`inbox #N in <playtest>`, `PLAYTEST-N M`), and neither the orchestrator
nor a brief grants it on its own. The same holds for `/code-review`'s many-agent levels (`max` and
`ultra`), which start reviewer agents outside the structure: none unless the brief names them.

**An agent may start helper agents with the Agent tool, without its brief naming them, inside
these limits** (the orchestrator's pick on the player's go-ahead, open to their overturn; inbox #2128
in coral-beaver). They keep the orchestrator's plan true when an agent delegates: each agent's one run of the game at a time
("Machine"), the model table, the grading, the worktree fences and one fresh
builder per pull request (inbox #2106 in azure-stork).

- **One level deep.** A helper starts no helper, no Workflow and no agent of its own.
- **At most three helpers live at once** per agent.
- **A helper's model is the model table's row for its task** (**orchestrating**), with no fixed model
  per kind of task; a review helper takes the review row of the pull request it reviews (the table has
  the rows: Opus for a play-changing, design or drawing pull request, a change to what a rule says
  and what was built from a design; Sonnet for a queue update, a skill's wording alone or a small delta).
- **A helper that runs the game counts as its parent's own run**: each agent holds one run of the game at a
  time ("Machine"), and a parent and its helpers share that one, so the parent waits for a helper's
  run as for its own.
- **A helper edits no file the pull request carries**, since a helper that did would be a second
  builder on one pull request. It writes only its own outputs (probe results, logs, proposals, a draft
  for the parent to read) into a folder of its own under the parent's named folder in the main
  checkout's `.claude/briefs/designs/` or under the parent's scratch space. The parent alone edits the
  pull request's files, commits, pushes and posts; a helper makes no commit, pushes nothing and does
  no GitHub write, and a review helper posts nothing.
- **The parent's brief rules apply to the helper**, and the parent's brief to it says that it is a
  helper of the named parent and carries these limits so it can follow them: it starts no agent and no
  Workflow, writes only its own folder, makes no commit, push or GitHub write, and runs no game unless
  the parent counts the run. It also passes on the parent's fences (the files it may read, no window
  on the player's screen), and no GitHub role, since a helper writes nothing there.
- **The parent names each helper in its report** (agent id, model, task), so the orchestrator grades it
  with `tools/agent-stats.py` and the cost is counted.

**A doc sentence outside your files that your change makes untrue**: fix it if it is in a file you
own, otherwise report the sentence and its replacement.

## Verification

Run these before committing; each catches a different class of bug:

```sh
tools/game.sh check crowd     # each crate your change touches: format, what it may name, clippy, its tests
./tools/lint.sh               # the governed docs, if you touched one; a hit is fixed, never allowed away
./tools/pycheck.sh            # ruff, mypy and the unit tests, if you touched tools/*.py
```

**Before you hand back, run what CI will run, as far as verify asks of your change** ("What runs
where", which names the parts of `tools/ci-local.sh` each kind of change owes), with `--pr <n>` once
the pull request is open. The description names that run, its outcome and what it says it did not run.

**No push starts a run at GitHub, so there is none to wait for**: push, open the pull request, hand back
(snowy-elk). The orchestrator asks for the tests when it lands the pull request. If they come back red,
reproduce the failing check here with the same command and fix it.
A test's time is read from CI's run, so a report does not
list a local miss of one as a failure (inbox #1307 in grassy-trout). A green check says nothing about whether a run
behaves or a picture looks right: **verify** says what each check cannot see, and is read whole
before a capture, an experiment or a new test.

**A long wait gives one notification.** A run that outlasts a foreground call goes to the
background as one command, and you wait for its exit notification: the run itself, or, for
something that is not your own command (a tool that detaches its child), one
`until <condition>; do sleep N; done` loop run in the background. What a wait must never do is
end a turn on every tick, as a loop of turns, a scheduled wakeup or a monitor that prints each
tick does: each turn you end while waiting notifies the orchestrating session and puts a line on
the player's screen, so a wait that wakes every minute floods both with nothing to say. Batch
what you can into one command, so one wait gives one notification.
Nor is it waited for with a row of foreground sleeps: each of those turns reads your whole context
again. Start the one background command, end your turn, and you are woken when it is done.

**No window on the player's screen.** An agent plays the game in a headless Chrome (`tools/game.sh
shot` and the page's scripts), which reaches nobody's save, and runs `tools/game.sh serve` without
`--open` (**verify**). At most one or two `tools/game.sh shot` captures at the end for evidence; the brief
says whether a still or a burst, and whether `--invincible` may be used. The player's CLI cannot
show images: commit evidence pictures on the branch under `docs/evidence/`, in a folder named and in a
format and size as **session-captures** says (a picture made for the page of pictures alone goes on
the page's branch, by that skill), push, and embed them in the PR description as images with commit-pinned
`https://github.com/JosuaKrause/nappy/raw/<sha>/…` URLs. A visible change with no pictures fails
review.

## Machine

Keep runs of the game short and sequential: several agents share the machine. **Disk**: a tool that
writes a build or a capture checks free space for its own call and refuses or warns
(`tools/lib_disk_headroom.sh`). **Before a build or capture batch of several calls, check
headroom for the whole batch yourself**, as "Disk" in `worktrees-and-disk.md` beside this file
says; an unknown peak or too little room means measure or reduce the batch before starting. A
low-disk warning means stop, start no new batch, and report it (quiet-yak #496). Never search with an
unrestricted `git grep` (always `-I` or a text pathspec); prefer `rg`.

## Visual attempts come back early

**For artwork, sound or any result judged by eye or ear, read `visual-attempts.md` beside this file
before the first attempt.** Its rules in one line each: an attempt comes back early, as a preview,
and is not held for polish; a question the player answers by eye gets a picture of its own, the
options alone (woolly-penguin #758); a delivered review file is never overwritten, and a further
attempt gets a new filename; a description after several visual passes opens with the current
proposal (woolly-finch 29); showing an attempt does not authorize installing it.

## Forks come back, never guessed

Implement the unambiguous part and state any fork precisely. **Nothing is called silent before the
player's words behind it are read** (inbox #1232 in gentle-owl, inbox #1234 in gentle-owl): the item's whole entry (items filed
from one note belong together), the playtest statements and inbox notes it cites, and their appended
words. A point those words answer by their plain meaning, even without naming it, is not silent: it
is built, and the PR description cites the words it rests on. Only where they truly say nothing,
choose the smallest implementation consistent with the contracts and say so in the PR description
as open to overturn, naming what was read. A brief that contradicts a recorded decision or a doc's
stated rule is a fork too, however explicit the brief is: build nothing that overturns it, report
the clash quoting both.

## What is left out is named and queued

**A thing that is hard to build, to carry over or to make the same is flagged and becomes a work item; it is never left out in
silence** (inbox #3127 in coral-gecko). That holds for a whole feature and for a part of one: a control that is drawn and does
nothing, a scene without one of its steps, a case the change does not reach. Say it in the pull request's description, under a
heading of its own, "Left out", each with what somebody who plays will miss; and in the report, so that the orchestrator files
each as an entry or an item before the pull request lands. A comment in the code, a line in a list of differences or a test that
passes over it is not saying it. Nothing left out is said too, in one line. This gives no leave to leave out what is not hard: a
defect found in the change is mended in it (**pr-review**), and the item whose work is not all done stays in the queue and says
what is left.

## Final report

Also the PR description, and the merge review's input: per item, what was built and how it was
verified; every choice made where the design was silent, each with the words read for it; every
fork left open; any part of the work only a person can judge, named as such with what to look at,
so that the orchestrator files its review item (woolly-finch 18); the answers to the architecture
questions, where the paths ask for them; each helper started (agent id, model, task); the PR URL. An outcome it does not mention is an outcome
that did not happen.

## Proposed, not asked for

- **That a report names the layer the work belongs to** ("Design") is the filer's proposal, made in
  **designing-classes** (plush-kestrel) and open to the player's correction.
- **The order for finishing an item the brief names** ("Read first": record, `Items:` line, read, delete) is
  the orchestrator's way past the hook's refusal of a line that names no file, open to the player's overturn.
- **The structure of an agent's own helpers** ("Scope": one level, three at once, the model by task,
  the one run of the game, the helper's own files and the report) is the orchestrator's pick on the player's go-ahead to
  allow helpers in a structured manner (inbox #2128 in coral-beaver; the record misty-pelican), open to the player's overturn. That the structure is the
  orchestrator's, that no Workflow starts unless its brief names it, and the sentence in **orchestrating**
  and in **pr-review** that carry it are the same proposal. The Workflow's opt-in is the harness's
  requirement, not part of the proposal.
- **How a thing left out is named** ("What is left out is named and queued"): the player's words are to flag what is hard to
  implement or replicate and queue it instead of silently not doing it (inbox #3127 in coral-gecko). The heading, what each line
  says, the line for nothing left out, what does not count as saying it, and that it reaches a part of a feature are the
  orchestrator's, as are the sentences in **pr-review** and **orchestrating** that carry it.
