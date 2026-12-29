---
name: orchestrating
description: How implementation work is delegated to sub-agents — delegating is the default, isolated worktrees, one work item per agent, what a task description must contain for the result to be mergeable, and that every brief and change keeps to designing-classes. Loaded at session start because who does the work is decided before the first tool call.
---

# Orchestrating sub-agents

The rules the orchestrating session must not miss, one line each; the sections below hold the detail.

- **Delegating is the default.** Code under `game/` is an agent's unless the design is
  still moving or the change is one sentence in one file with no test.
- **A design question that blocks goes to the player first**, before any agent.
- **A structural design for an open work item is made by two planners, one Opus and one Sonnet**,
  who plan apart, critique each other and discuss to one plan; every other design is one Opus design,
  one critique by a fresh Opus and one revision, no rounds (inbox #2051 in curly-lynx, inbox #2106
  in azure-stork, inbox #3021 in azure-hedgehog; "How a design is made", "Which path" says which is
  which).
- **The work keeps moving until none is left**: every startable item is briefed and spawned, which
  while the player has put one entry first means that entry's items (inbox #1210 in gentle-owl)
  and the work that goes first (inbox #1305 in grassy-trout), and a running agent is looked at at least every 45 minutes.
- **The session does not end when it runs out of tasks**: it writes a note on the board saying so and
  ends its turn, and a recurring job wakes it at least every 45 minutes (no gap longer than 45) to look for new work
  (inbox #1619 in teal-dolphin). The same job reads the board and lists the inbox at every run (about every 30 minutes), never
  leaving a gap past about 55 minutes (inbox #1621 in teal-dolphin, inbox #1623 in dappled-bison), and files the open inbox notes on its own.
  New tasks are posted in the inbox and questions and answers are on the board (inbox #1623 in dappled-bison).
- **Work on how the project is worked on goes first**: a change to a skill, `CLAUDE.md`, a rule, a
  hook, a general project script or anything else of that kind is started, reviewed and merged
  ahead of everything else but a queue update (inbox #1305 in grassy-trout); a wait the player set on an entry
  holds until they move it.
- **The game is the one in Rust, refined at `/rc/`; no release is prepared or asked about**, the old game stands still, and a wave of
  builders starts only if it fits into what is left of the week ("The game in Rust and the old one").
- **The queue is read from `origin/main`, after a fetch, before a brief is written.**
- **The model is the table's.**
- **A choice about how the work is done that nothing decides is drawn by lot, never picked by taste**
  (inbox #3021 in azure-hedgehog; "A choice about how the work is done is drawn by lot").
- **One task per agent, in its own sparse worktree** from `tools/agent-setup.sh`, with its brief
  written to `.claude/briefs/` before it is spawned and its GitHub role named in it.
- **A brief names the work items of the models it works on, on an `Items:` line, and the item is read
  whole before a model is worked on, shown or asked about** (inbox #2788 in olive-lemur; "The task description is
  the contract").
- **Pictures reach the player on the standing pull request of pictures, never in the chat**
  (`references/visual-attempts.md`, "The page of pictures").
- **One mechanism per pull request, and one fresh builder per pull request** (inbox #2106 in
  azure-stork): a plan with several steps is split into one brief per step before any builder is
  spawned, and a builder never takes the next step.
- **Parallel agents are split by files**, never by topic.
- **The queue and the archive are the orchestrator's**; nothing is committed into a worktree an
  agent works in, and no agent runs `git stash`.
- **An agent is resumed only while its cache is warm** (55 minutes in Claude Code); after that a
  fresh one is briefed. **A hook refuses, once, the resume of an agent that has grown too large**
  (inbox #1298 in merry-badger): a follow-up on its own pull request is sent again, new work goes
  to a fresh agent.
- **A sub-agent whose context reaches about 350k tokens is reassessed** (inbox #1298 in
  merry-badger; inbox #1917 in feathery-pelican): whether its model suits the work, whether it is stuck, whether it is looping. Work
  that moves to another model starts from a new brief.
- **After a report**: the queue move, a review under **pr-review**, the merge and the retirement
  under **committing**, and a grade in `tools/agent-stats.py`.
- **A usage limit changes nothing about delegation.**
- **A slow or swapping machine is no reason to pause running agents** (inbox #2131 in calm-magpie):
  the orchestrator reports what uses the memory and keeps the work moving ("Running agents in
  parallel").

**When delegating a milestone, give the implementation agent an isolated git worktree;
the orchestrating session specifies, relays the planners' debate, reviews integration and maintains the queue.**
The split gives implementation fresh context and a fenced scope while orchestration retains
the whole queue and the player's words. It is the same on either host: fresh context, a bounded
scope and an isolated checkout for implementation. Read-only review can share a checkout. If
delegation is unavailable, do the bounded work locally and retain the same verification gate.

## The model table: which model does what

**The model for each kind of task is the table below**, and which model a task gets is chosen by
judgement (woolly-finch 15). The rows that cite the player's words hold where another row differs.
A stronger model than a row names takes a milestone whose geometry or contracts warrant it; for a
build, the geometry and the contracts are part of what decides which model can do it, so this does
not override the lowest-model rule below.
**Fable is used for nothing: no design, critique, build or review** (inbox #3021 in azure-hedgehog).
**A planner, a designer or a critic writes only its design or its critique**: it never writes the
code built from that design and never reviews it. The design reaches a builder and a reviewer
through itself, so it carries the context to build and to review it, and the orchestrator briefs
the lowest model able to build from the design; a fresh Opus agent reviews what was built (inbox
#1436 in tiny-squirrel, inbox #1501 in silky-lemur, inbox #1504 in silky-lemur).

**A design, and the evidence a later agent reads or reruns, is written to the main checkout's
`.claude/briefs/designs/` from the start** (inbox #1474 in silky-lemur): the designer's (each planner's) brief names that path,
absolute, since a designer in an isolated worktree would otherwise write into its own, for the
design and a folder beside it for its probe outputs and scripts. Never a session's scratch folder
(`$CLAUDE_JOB_DIR/tmp` in a background job), which goes with the job. Where the orchestrator's own
edit tools are refused in the shared checkout, it copies a file there by script, and never asks the
player to. Scratch holds only what nobody reads after the turn: a one-off brief, probe output no
design cites, a patch script.

| Task kind | Model |
|---|---|
| A structural design for an open work item (a queue entry or item that needs a design before it can be built), and any planning session of that size, when it is structural ("How a design is made", "Which path") | Two planners, one Opus and one Sonnet, each a fresh agent, in the debate there; each writes design only, never code or a review (inbox #3021 in azure-hedgehog, inbox #2051 in curly-lynx, inbox #2046 in teal-gecko) |
| Every other design for an open work item, by "Which path" | One Opus design, one critique of it by a fresh Opus agent and one revision by the designer, no discussion rounds, in "The lighter path"; both write design only (inbox #2106 in azure-stork, inbox #3021 in azure-hedgehog) |
| Any other task that needs planning or complex reasoning (a fix of a few files with a test, an investigation) | Opus is considered (inbox #1264 in olive-ferret, inbox #3021 in azure-hedgehog); an investigation of an unexplained result is the lowest model that can do it (the build row) |
| The code built from a design or a plan | the lowest model that can build it from the design, the orchestrator's choice; never the planner, designer or critic of it (inbox #1501 in silky-lemur, inbox #1504 in silky-lemur) |
| The review of what was built from a design or a plan | a fresh Opus agent, neither a planner nor the critic of it (inbox #1504 in silky-lemur) |
| Drawing: making or revising artwork, SVG, PNG or a review sheet | Opus (PLAYTEST-123 8) |
| Waiting on a merge or a check, polling | no agent: a timer or a script in a background shell, which costs no tokens (inbox #1070 in gentle-walrus, inbox #1072 in gentle-walrus) |
| Merging | the orchestrating session, with no agent spawned for it; an agent or a monitor may run a merge the session hands it (**committing**, "Merging") |
| A design: always detailed, the kind a builder works from | a stronger model (inbox #1432 in minty-rabbit); for an open work item, the two planners above, or, on the lighter path, the Opus design and the Opus critique |
| A build, and every other task no row names that is neither a design nor a review, an investigation of an unexplained result included | the lowest model that can do it; for a build, the detailed design is what lets a weaker model do it (inbox #1432 in minty-rabbit, inbox #1436 in tiny-squirrel) |
| Measure: run a named probe batch into a fixed table, no conclusion | Haiku |
| Measure with interpretation: what is noise, what is real, what a picture shows | Sonnet |
| Capture named moments for a PR | Haiku, the pictures judged by the measurer or the reviewer |
| Review fixes | the builder, while warm |
| Review of a play-changing or design PR, of one that carries a drawing, or of a change to what a rule says | Opus |
| Review of queue, docs, a skill's wording alone or a small delta; the check of a rollup | Sonnet |

**A design is always detailed, and a build takes the lowest model that can do it** (inbox #1432 in
minty-rabbit): designing, and reviewing in general, is where a stronger model goes. The detailed
design is what lets a weaker model build, so a build, and any other task no row names that is
neither a design nor a review, gets the lowest model able to do it rather than a fixed stronger
one. Drawing keeps Opus (PLAYTEST-123 8), and the measuring and capture rows name the lowest model
for their kind. A review keeps its own rows, since reviews have their own decision points and some
need no strong model.

**In Claude Code, drawing is Opus's** (PLAYTEST-123 8), since the result is judged by eye and a
weaker first pass costs the player a review round; Codex has its own model hierarchy and keeps its
own tiering for art (woolly-finch 27). In Codex, pick the subagent tier by the task's remaining
difficulty: see `references/codex-models.md`. **A raster made by an image generator is
Codex's alone**: Claude Code has no image generator (**illustrated-png**, its opening rules), so a
brief whose work includes generating an illustrated PNG, a comic transfer included, goes to a Codex
agent (which writes as `codex-coder`). While Codex support is frozen (inbox #901 in freckled-moose),
such a brief waits for Codex to come back, and the player is told. **A raster rendered from a Blender
model by a committed script is Claude Code's to make** and waits for nothing (**illustrated-png**,
"Rendered from a model"): it is drawing, so the rule above gives it to Opus, as it does SVG and the
review sheets. Installing, registering, rebaking and checking PNGs that already exist stays open to
either host.

**The two measuring rows differ by whether the task ends in a conclusion** (inbox #900 in
freckled-moose): Haiku fills a fixed table with the numbers Sonnet gets, and Sonnet reads more out
of a borderline result and out of a picture, so interpretation is Sonnet's. No side-by-side runs
are made as a routine: the counter's statistics decide, and a row they leave ambiguous may be
tested by running one task on both models (inbox #900 in freckled-moose).

**The orchestrator grades every finished agent with `tools/agent-stats.py add`** (kind, model, PR,
rounds, grade; `--redone` when it redid the agent's own conclusion), each helper an agent names in
its report included, and the SubagentStop hook
(`.claude/hooks/agent-stats.py`) records the tokens and tool calls beside it; `summary` shows what
each kind and model cost and how it went. The data lives outside the repository, in
`~/.claude/nappy-agent-stats/` (inbox #900 in freckled-moose): a shared log in git would conflict
between parallel pull requests and need a PR per entry, so the code is checked in and the data is
not. **A comparison names versions** (inbox #3021 in azure-hedgehog): two versions of a model never
stand in one line, so every line keeps the exact model id beside the family, taken from the agent's
run, `summary` splits by it, and a family's sum is read only where it is asked for (`--by-family`).

**A usage or quota limit is already over by the time the orchestrator hears of it**, in Claude Code
and in Codex alike. Nothing about delegation changes because of one: no fewer agents, no cheaper
models, no implementing locally to save quota. Do not carry a limit message
(codex-delegation-after-visible-usage-limit-messages) from an earlier agent or turn forward as a
reason to do anything differently (woolly-finch 25). What an interruption does change is which
agents can continue — see "Recovering from an interruption".

## How a design is made

**A design for an open work item, and any planning session of that size, is made on one of two
paths** (inbox #2106 in azure-stork): the debate of two planners, or the lighter path of one design
and one critique. An open work item is a queue entry or item that needs a design before it can be
built. The rule does not cover a fix of a few files with a test, an investigation, or a build from
a signed plan; those keep their rows. In both paths a planner, a designer and a critic write design
only, as the model table says, and the review of the pull request that builds the design is a fresh
Opus agent, none of them.

### Which path

**A design is structural when it decides geometry, placement or a contract (an interface between
classes or systems), and takes the debate. Every other design takes the lighter path: wording, feel,
a cue, or anything else. A design with any structural part, or one in doubt, is structural.** This
is the one statement of the limits; the opening list, the model table and the other skills point
here. The orchestrator decides when it briefs the designer, and the designer's brief names the path
on a line of its own after the mechanism's line, which stays the brief's first ("The task
description is the contract").

### The debate

**A structural design is made by two planners, one Opus and one Sonnet, each a fresh agent, who
plan apart, critique each other and discuss to one plan both sign** (inbox #3021 in azure-hedgehog,
inbox #2051 in curly-lynx; the record curly-puffin, `tools/decisions.sh curly-puffin`, shows such a
run). They are two different models so that the two bring different biases
(inbox #3021 in azure-hedgehog).

The steps of the debate, in order:

1. **Two independent plans.** Each planner is briefed alone with the same task, the player's words,
   the entry and the records, and writes its own plan to the main checkout's
   `.claude/briefs/designs/<name>/` (the design path of the model table, absolute in the brief):
   `<name>/plan-opus.md` and `<name>/plan-sonnet.md`, with any probe outputs and scripts beside
   them. **Neither opens the other's plan until the critique.**
2. **Two critiques.** Each planner reads the other's plan whole, against the code, the records and
   any probes, and writes what is wrong with it: `<name>/critique-of-sonnet-by-opus.md` and
   `<name>/critique-of-opus-by-sonnet.md`.
3. **Discussion in rounds, relayed by the orchestrating session.** In round 1 both planners answer
   the critique of their own plan, in parallel, each to `discussion/r1-<planner>.md`, and propose the
   joint plan one line per difference. Then one planner drafts the joint plan from both round-1
   files and the other answers it (`discussion/r<N>-<planner>.md`); this repeats until the draft's
   "Still disagreed" is empty. **Who drafts is drawn by lot for each debate**
   (inbox #3021 in azure-hedgehog):
   `uv run python tools/agent-stats.py draw --choice drafter --options opus,sonnet --for <name>`.
   The plan's record names the drafter, so that what drafting does to the figures can be told apart.
   The orchestrator carries each file to the other side as it is and writes no side of its own.
4. **One plan both sign**, `plan.md`, whose "For the player" section holds only the forks only the
   player can decide, each in the board's form (**board**): all context in the fork, what each
   answer costs, and the planners' joint pick. **Before a fork is posted it goes through the board's
   check** ("Before a question goes up"), and a pick that would drop, narrow, park or reinterpret
   what the player asked for is not built until they answer (**board**, "Build first, ask only where
   building cannot"). A fork that does not block is otherwise built on the pick and open to the
   player's overturn (inbox #1831 in dotted-raven); one that blocks goes to the player first, as the
   rule at the top says.
5. **The debate is counted, at two moments** (inbox #3021 in azure-hedgehog), the way
   `references/counting-a-debate.md` says, so that what its two planners bring can be compared with
   the figures before (the record rosy-otter, `tools/decisions.sh rosy-otter`).
   - **When the plan is signed**, the orchestrating session has it counted: each side's points by
     weight and their fate by the signed plan, the exact model of each planner, the rounds and who
     drafted.
   - **When it is built**, the count is completed with the faults of the plan that only the build
     found. They, for each debate, are what one pairing of planners is compared with another by.

   Both times it is written with `tools/agent-stats.py debate`, and the plan's record has the table.
   **A figure given to the player is written down in the same turn, with how it was made**
   (inbox #3021 in azure-hedgehog). After five debates of Opus and Sonnet the figures are put to the
   player beside those before.

### The lighter path

One Opus design, one critique of it by a fresh Opus agent and one revision of the design by its
designer, with no discussion rounds, then the build (inbox #2106 in azure-stork, inbox #3021 in
azure-hedgehog). In order:

1. **One design.** The Opus designer is briefed as a planner of the debate is, and writes
   `design.md` to the main checkout's `.claude/briefs/designs/<name>/`, with any probe outputs and
   scripts beside it. It ends in a "For the player" section holding only the forks only the player
   can decide, in the board's form (**board**), each with the designer's pick.
2. **One critique.** A fresh Opus agent reads the design whole, against the code, the records and
   any probes, and writes what is wrong with it to `critique.md` in the same folder. It writes no
   plan of its own.
3. **One revision.** The designer revises `design.md` once from the critique, in one pass: a
   section of the revised file answers each point in a line, adopted or set aside with the reason.
   The critic is not asked to reply, so there is no discussion round. A point only the player can
   decide, or that would drop, narrow, park or reinterpret what they asked for, is put to the board
   as a fork before the build, through its check ("Before a question goes up"). **The revised
   `design.md` is what every step's brief points at, never the brief alone.**
4. **The forks** (the design's, with those the critique raised) go to the board as the debate's do
   (step 4 of the debate) and are built on the pick unless they block.

**When Opus or Sonnet cannot be used**, it is drawn by lot between waiting, a day at most, and going
on with two of the one that can be used (inbox #3021 in azure-hedgehog):
`draw --choice planner-missing --options wait,two-of-one --for <name>`; a wait that ends without the
other goes on with the two. Two planners of one model plan apart and criticize each other, their
files' names numbered (`<name>/plan-<model>-1.md`), their drafter drawn between the numbers
(`--options sonnet-1,sonnet-2`), and the debate is counted under its true pairing, never mixed into
Opus against Sonnet. **The two are a case of their own, `<name>-two-of-<model>`**: their drafter is
drawn and their debate counted under that name, so that what was drawn for `<name>` stays on record
and nothing is drawn twice for one case. On the lighter path, when Opus cannot be used, the same lot
chooses between waiting and a Sonnet designer with a fresh Sonnet critic.

**Where the files go.** The working lives in the main checkout's `.claude/briefs/designs/<name>/`
while it is made. When the plan is signed, it lives as `plan.md` in the folder of the entry it
belongs to (`docs/todo/<entry>/plan.md`, which for an open work item is its own entry), and the
plans, the critiques, the discussion, the probe outputs and the signed copy (`joint-plan.md`) are
copied under `docs/evidence/<entry name>-plans-<date>/`, named in the decision record, which says
what each planner conceded and held and what the plan rejected. The lighter path's revised `design.md`
lives in the entry's folder the same way (`docs/todo/<entry>/design.md`), where a later step's brief
and a builder read it from `origin/main`; the first design, the critique and the probe outputs are
copied under `docs/evidence/<entry name>-plans-<date>/`, named in the record, which says which
critique points the revision adopted and which it set aside.

**A planner is resumed like any agent.** The hook (**What the orchestrator keeps**) refuses, once,
the resume of an agent past its limits and passes the same message when it is sent again; past the
cache window a fresh planner is briefed from its file on disk and the other side's.

## A choice about how the work is done is drawn by lot

**Where a choice about how the work is done comes up, the player has decided nothing and no way is
known to be better, the session does not settle it by its taste: each time the case comes up, one of
the ways is drawn at random and recorded, with what came of it, so that the ways can be compared**
(inbox #3021 in azure-hedgehog). The draw is a tool's, never a model's feeling:
`uv run python tools/agent-stats.py draw --choice <what is chosen> --options <a,b> --for <case>`
draws, records and prints it, and gives the same answer when asked again for the same choice and
case; `draws` prints how often each way was drawn and for what. The case is named as what comes of it
is recorded under, a debate by its plan's name, so that the two are found together.

**Its limits, as the session reads them:** only where no way is known to be better, and not how the
game plays, not what the player has decided, and not where one way is unsafe.

## Delegating is the default, and implementing by hand is the decision

**Before writing code in `game/`, the question is not "can I do this" but "is this
specified enough to hand over".** If it is, hand it over.

The three cases where the orchestrating session implements directly, and they are narrow:

- **The design is still moving.** An open fork, a "draft and put back" item, or anything where the
  next decision is the player's — an agent cannot hold a conversation with them.
- **The change is a sentence.** A stale line in a doc, a constant, a one-line fix. Specifying it
  costs more than doing it, and a prompt long enough to be unambiguous is longer than the diff.

  **This one drifts, and it drifts while the work is going well.** It is claimed for a change that
  turns out to touch four files, want a test, and need a decision about where a new helper lives —
  by which point the prompt would have been shorter than the diff, and the argument for doing it by
  hand was made before any of that was known. Two checks, either of which fails it: **is it more
  than one file**, and **does it need a test**. A fix that needs a test is a fix somebody has to
  verify, and verification is exactly what an agent's report is for.

  The tell is the phrase *"while I'm in here"*. The cost is not the diff — it is that the
  orchestrator's context fills with implementation detail that an agent would have held instead,
  and the next design decision is taken with less room to take it in.
- **It is the queue or the archive.** `TODO.md` and the entries under `docs/todo/`, the review
  items, the records under `docs/decisions/` and the playtests are the orchestrator's, always —
  see "What the orchestrator keeps".

**Everything else is an agent's**, and a milestone that is not ready for one is a milestone whose
queue entry is not finished yet. That is the same test the **playtest-feedback** rules already impose:
*somebody opening the repo cold could build the thing that was asked for.* Writing the brief until
an agent can take it is not overhead on top of the work — it **is** the orchestrating half of it.

**A milestone with an open design question that blocks is not ready for one**: one where changing
course after the answer would be very costly (**board**, "Blocking, and no dialogs"; inbox #1194 in gentle-owl).
That question goes to the player first, and so does any pick whose undoing is very costly (**board**, "Build first, ask only where building cannot"). For now, an open choice that does not block, and that the player's words leave unsettled, is not a question at all: the work goes
to an agent at once, built on the orchestrator's pick, with the brief naming the pick as open to the
player's overturn, and the player judges it by playing (inbox #1831 in dotted-raven; **board**, "Build
first, ask only where building cannot"). Where the rule is not in force, an open question that does not block goes on the board and
the work goes to an agent at once, built on My pick, with the brief naming the pick as open to the
player's answer; a pick that would overturn something the player asked for is never built ahead of
their answer (**playtest-feedback**, "Never silently overturn a decision the player took"). "Draft and put back" items never go to an agent at all.

## Code is designed by layer

Every design, brief and change keeps to **designing-classes** — the player's principles, the
layering, dependency injection, a mode as configuration and derived state held by one object — and
a brief names the layer its work belongs to. The orchestrator reads **designing-classes** before
writing a brief for code work, and **writing-tests** before one that writes or changes tests (the
invoke table in `CLAUDE.md`).

## The game in Rust and the old one

**The game is the one in Rust, in `game/`, whole, and it is refined at `/rc/` until the player says that it is ready;
then it is released** (inbox #3106 in breezy-llama). So no release is prepared, and none is asked about, on the board or
in the chat. What a release needs is kept in the entry polite-heron, in the band `parked`.

- **Work on how the game plays starts from the queue, in its order, and is built in `game/`.** Nothing waits for the move
  any more ("resume features" once switched over: amber-kestrel under "Keep everything the same").
- **The old game gets nothing new, no fault is mended there, and its code is gone from `main`** (the tag `last-godot` has it): both are
  proven equivalent, and what is left are bug reports and tasks like any other (inbox #3109 in breezy-llama).
  `/old/` plays it from a tag of its own.
- **An entry that names files of the old game is built in the new one**: `docs/TODO.md` says how its crate is found. One that is
  about the old game's own suites, probes or tools is closed by leafy-quail (its item the-entries-about-the-old-games-tools).
- **The pull requests that stayed open for the move** (inbox #2897 in calm-ibis) are brought up to date for the game in
  Rust, each in the turn of its entry; leafy-quail lists them. None is closed before what it holds is in the new game.
- **A brief for `game/` names the part, the contracts it is handed and what of the recordings it moves on purpose**, and
  **rust** among the skills. A part's builder adds the head that its own part needs, with
  its line as `game/README.md` says, names it in the architecture questions and checks the whole workspace
  (`tools/game.sh check` without a name). A head that is there is changed or taken away only where the brief
  says so.

**Near the weekly limit nothing is left half done.** A wave of parts starts only when what its parts
cost, by the figures of those already built, fits into what is left of the week. When the limit
comes near, no new part is started, every builder brings its piece to a pushed commit and a written
report from which a fresh builder can go on, and an open rollup is finished.

## The task description is the contract

A vague prompt returns work that cannot be merged.

**A brief, a PR title and a record title name every part of a step, and never number or letter
it** (inbox #937 in plaid-penguin, inbox #941 in breezy-alpaca): "the route rig walking the building", not "part
B3", "slice 4" or "2a/4". A number is a lookup the reader performs.

**Before spawning, the orchestrator writes the brief verbatim to `.claude/briefs/<branch>.md`.**
`tools/agent-setup.sh <name> <branch>` makes the worktree, writes the file's header (`branch`,
`worktree`, `spawned`, which `tools/agent-status.sh` parses) and prints the spawn prompt; the task
goes under the header. **The shared half of a brief is a file, not a paste**:
`references/agent-contract.md` holds what does not change from one task to the next (the read-first
order, git and commit cadence, the identity, the scope fence over the queue and the archive, the
verification gate, no window on the player's screen, forks, the report). **A brief carries what the contract cannot
know**: its task, its own read-first items, the layer its work belongs to, for work under
`tools/` or `game/` the ask for the architecture questions' answers, **the GitHub role the agent
acts as** (always, since an agent with no role named has nothing to check `status` against; which
role is **committing**'s), its fence, whether the evidence is a still or a burst, whether the
capture may be invincible, which parts of the local run the change owes, and a paragraph on the other live
agents and the files they own. **Every brief, a review, measure or design brief included, carries the
agent contract's rule on Workflows and helper agents** ("Scope" there): no Workflow unless the brief
names one, with where the player's opt-in is recorded, and helpers only in the structure that
section gives, which the contract states in full and this skill does not restate. A brief may narrow
it, to no helpers at all. The orchestrator counts a helper's game run as its parent's one run of the game
at a time ("Machine" there), and a helper edits no file the pull request carries, so one fresh builder
per pull request holds. `references/writing-a-brief.md` says what each of those must say
and how a task is sized so that it finishes well under an agent's limit: read it before writing a
brief.

**A brief for `game/` names the part, the contracts it is handed and the recording it is held to**, where
there is one, and **rust** among the skills. A part's builder changes no contract: the contracts' keeper
does.

**A brief names its work items on a line of its own** (inbox #2788 in olive-lemur):
`Items: docs/todo/<entry>/<item>.md, docs/todo/<entry>/<other>.md`. `.claude/hooks/project-rules.sh` refuses
every edit in the brief's worktree until the agent making it has read each whole, with the Read tool
or a plain `cat`, and again when an item has changed since or the agent's context was compacted, so
that what the player says in the middle of the work reaches the builder once the worktree has it.
Every such line of a brief counts, an amendment's too. A line that names nothing the hook can find,
and an item that is no file there (renamed, split, finished, mistyped), refuse every edit as well, and
**the agent corrects that line in its brief itself**, from the files the refusal names. It refuses
every edit of a model's source (`art/`, `assets/atlases/`, a Blender script under `docs/evidence/`)
while the brief has no such line; a brief that works on no model but edits one of those says
`Items: none, <reason>`. `references/writing-a-brief.md` has the exact form. The hook sees
edits alone, so **the orchestrating session reads the item itself, whole, before it shows the model to the
player or asks about it** (**playtest-feedback**, "Every model has a work item of its own").

**Where a brief's item is gone because the brief's own branch built it and deleted it, the orchestrating session
also points the `Items:` line at the record that replaced it**, and changes nothing else of the brief (inbox #2895 in plush-hedgehog).

Every later `SendMessage` that changes the agent's scope or task is appended to the brief under
`## Amendment <ISO date>`, so the file on disk stays what the agent was actually told. **Any agent
started into an existing worktree gets its `agent:` line appended the moment its id is known**
(`tools/agent-setup.sh --agent <branch> <id>`), a fresh spawn and a replacement alike.

**A brief is one pull request, a pull request has one fresh builder, and a plan's steps are split
into briefs before any builder is spawned** (inbox #2106 in azure-stork). `references/writing-a-brief.md`,
"Sizing the task", holds what a mechanism is and the rest of the rule, and the brief's first line
names its mechanism. A plan with several steps (the debate's `plan.md`, an entry with several items)
is cut into its steps before any builder is spawned, each step's mechanism named and one brief per
step; no builder is handed the whole plan, and neither the planner nor the builder of the step
before takes a step. Proposed: each brief's text is written from `origin/main` when its step
starts, since a brief written up front goes stale once an earlier step merges. This is a rule about
what the orchestrator writes, so nothing checks it, and it does not police a size (inbox #874 in
minty-dolphin; inbox #896 in plaid-raven).

**After the report**, the agent has not merged and has not deleted its branch. A red PR goes back
to it with the failing output. Then the orchestrator commits the queue's move on the PR branch — the
finished items' files deleted, the entry's folder too when its last item went, the decision record
written under the entry's name and any review item filed (**committing** says how), the agent's
silent choices recorded as open to overturn, not narrated as settled; the PR goes to a review agent
under **pr-review**, which checks that move with everything else; the orchestrator merges it and
retires its branch as **committing** says ("Merging", "Branches"), each write going out as the pull
request's own identity and not the session's. The brief is released first, once the agent's
processes have stopped and its useful artifacts are kept (`tools/agent-setup.sh --release
<branch>`); retirement refuses an unreleased brief.

## Running agents in parallel

**Each implementation agent works in a sparse worktree made with `tools/agent-setup.sh <name>
<branch>`** (busy-ibis 3): under `.claude/worktrees/<name>`, on a new branch from `origin/main`,
without the evidence archive, the reference photos and the style references unless `--include`
adds a folder back. The agent is started in it. **The Agent tool's own worktree isolation is not
used**, unless a task needs the folders the sparse checkout leaves out: it makes a full checkout.
A review agent's scratch checkout is `tools/agent-setup.sh --detach <ref> <name>`.
**A low-disk warning from a tool, or a check that leaves less than the reserve, stops new work**
(quiet-yak #496): the orchestrator starts no new agent or worktree until the space is sorted out by
**session-cleanup**'s storage steps. `references/worktrees-and-disk.md` holds how the worktree is
made, the disk check and what an agent does on a warning: read it before making a worktree by any
other route, before a batch of several checkouts, builds or captures (each tool checks
only its own call, so the batch as a whole is checked by whoever starts it), and on any disk
warning.

**A slow or swapping machine is no reason to pause running agents** (inbox #2131 in calm-magpie).
When the machine is sluggish, with swap nearly full or a high load, the orchestrator tells the
player what uses the memory (which processes, the agents' game runs among them) and keeps the work
moving: it pauses or stops no running agent, and holds back no startable work, because of it. What
bounds the load is the orchestrator's own plan of how many agents run the game at once, each agent
holding one run of the game at a time (the agent contract's "Machine": keep runs of the game short
and sequential). Only the disk reserve's rule above stops new work: a full disk stops a tool, a slow
machine only costs time.

**One repo takes several agents at once when each works in its own worktree.** What makes it safe
is not the worktrees — merging is what collides — so parallelism is planned at the file level,
before spawning:

- **Partition by files, not by topic.** List what each milestone will touch and spawn together
  only sets that are disjoint. Docs count: two agents "on different features" that both rewrite
  `docs/MECHANICS.md` are one merge conflict split across two reports.
- **A shared file gets line-level ownership or a sequence.** Tell each agent exactly which
  lines or blocks are its own; when that carve-up cannot be stated, run those milestones
  sequentially instead.
- **Overlapping the event catalogue (`game/crates/rows/src/event_catalogue.rs`), the tuning numbers
  (`game/crates/base/src/tuning.rs`) or a shared test file means sequential.** Those
  are the repo's convergence points; two agents adding rows or checks to the same file will not
  auto-merge.
- **Merging follows committing** ("Merging": the gates, the auto-merge flow and the wait that
  confirms it). As each agent lands, its PR is reviewed and merged in turn, or with the others that are
  ready then as one rollup (`tools/rollup.py`; inbox #2893 in plush-hedgehog), without waiting for
  `main`'s CI between merges; `main`'s CI run on the last merge commit of the batch is the
  orchestrator's to watch.
- **An agent branches from `main`, never from an open docs branch.** When a milestone's entry
  is still in an unmerged docs pull request, wait for it to merge before spawning: that pull
  request reaches `main` as one squashed commit, so a branch made from the docs branch meets
  `main`'s copy of every docs file when `main` is merged back, and an item file it deleted comes
  back without a conflict (`references/worktrees-and-disk.md`, "Branching from a docs branch").
- **Spawn from the main checkout, never from a worktree that has just been removed**: `cd` back
  to the repository's own folder after removing one, since a shell still standing in a deleted
  worktree fails every spawn (`references/worktrees-and-disk.md`, "The worktree").
- **The orchestrating session never moves its own workspace while a sub-agent runs**: no
  `EnterWorktree`, nor any other call that switches the session into a worktree, since the switch
  reaches every agent of the session and the harness then refuses each one's commands in its own
  worktree, reads included. It writes on a branch from the main checkout, by absolute paths
  (`references/worktrees-and-disk.md`, "The session stays in the main checkout").
- **A push starts no CI run**, so nobody waits for one: a builder verifies locally and hands back, and
  GitHub's run is asked for by landing (**committing**, "Merging"). An ask that starts none is
  diagnosed: `references/recovery.md` says how.
- **A plan's steps are not parallel agents on one pull request.** Each step is its own pull
  request and its own brief ("The task description is the contract"); steps that neither share a
  file nor build on another step's change start together, and a step that shares a file or builds
  on another waits for it to merge, since a builder branches from `main`.
- **Tell each agent who else is alive** and which files those agents own, so a scope fence is a
  sentence in the prompt and not a discovery in the diff.

## What the orchestrator keeps

- **The work moving, until there is none left** (inbox #1196 in gentle-owl). The orchestrating session does not end
  because no task is left to start or advance: it writes the note on the board and ends its turn
  ("Out of tasks, the session writes the note and waits", below) (inbox #1619 in teal-dolphin). While agents run, it briefs and spawns every queue item
  it can start whose files the running agents do not own; holding startable work back, to limit
  the reviews to come or for any other reason, is stopping early. **A paused draft and a release
  target are no reason to hold an item** (inbox #1869 in misty-chipmunk): the candidate at `/rc/` is `main`, so
  no version gates work. Every other fence stands: the entry the player put first, a wait on another
  entry, a wait the player set, the `parked` band, and an entry waiting on whether the player wants
  the thing. **While the player has put one
  entry first, startable means that entry's items only** (inbox #1210 in gentle-owl), apart from
  the work that goes first ("Work on how the project is worked on goes first", below), until that entry closes:
  its `README.md` says so, and work on another entry before it is done is work done twice, on code
  about to change. The up-next marker (`docs/TODO.md`) orders the queue and fences nothing, and the
  end-of-session pass drops it from an entry open pull requests are building, so the fence is the
  README's sentence. **Once everything startable is
  running, it ends its turn to wait for the agents** (inbox #1196 in gentle-owl): their reports wake it, and
  waiting that way is not ending the session. A report to the player goes out along the way, never
  as a stopping point. A running agent or a
  pull request still to review or land is a task to advance, and so is a task that waits only on the
  player, a blocking board question or a review item, which the session keeps checking the board for.
- **Out of tasks, the session writes the note and waits** (inbox #1619 in teal-dolphin). It puts the
  line under Running on the board saying no task is left and that it keeps checking (**board**,
  "The layout"), and ends its turn; it never ends the session. The recurring job wakes it at least
  every 45 minutes (no gap longer than 45), so the prompt cache stays warm, and each wake looks for new work: the open pull
  requests, `tools/queue.sh` on `origin/main` after a fetch, the inbox, where the player posts new
  tasks, and the board, where questions and answers are (inbox #1623 in dappled-bison). New work
  found is started as above; none found, the turn ends again. The player is in code mode and
  looks at the board and rarely at the chat, so what they should learn goes on the board.
- **Work on how the project is worked on goes first, at the highest priority** (inbox #1305 in grassy-trout): a
  change to a skill, `CLAUDE.md`, a rule, a hook, a general project script, or anything else of
  that kind. Those are the tools every other change is written with, so the sooner one lands, the
  sooner all the work after it is done under it. Such work is startable at once, ahead of the
  queue's order and of an entry the player has put first, whose fence above does not hold it back;
  its pull requests are reviewed and merged ahead of the others, a queue update still going before
  them (**pr-review**), and the next builder or reviewer the orchestrator starts is started for
  it. An entry filed for such work carries `upnext: true`. A running agent is not stopped for it:
  the order is of what starts and what merges next. **A wait the player set on an entry themself
  holds until they move it**: where an entry of such work carries an `after:` line the player
  asked for, it stays behind that entry, and the overlap is put to them on the board
  (**playtest-feedback**, "Never silently overturn a decision the player took").
- **A wait is checked at least every 45 minutes** (gentle-owl #1255). While a sub-agent runs,
  the orchestrator looks at it at least every 45 minutes (its output, its worktree and its
  pushes) for signs it is stuck: no new commits, a loop that has stopped improving, a wait with
  no end. The check runs `tools/agents-to-reassess.py`, which says from each running agent's
  transcript which to reassess (inbox #1298 in merry-badger; the bullet on the reassessment,
  below). The completion notice alone is not enough, since an agent that is stuck never sends it.
  No wait of the orchestrator's own runs past 45 minutes without such a check. The check is a
  recurring job about every 30 minutes, since a scheduler can fire up to half its period late and
  a 30-minute job so stays inside 45. **The job runs for the whole session, whether or not an
  agent runs** (inbox #1619 in teal-dolphin), and each run carries the agent check, the board's read
  (**board**, "When it is read") and the listing of the inbox (**inbox**), so no gap between
  reads passes about 55 minutes (inbox #1621 in teal-dolphin, inbox #1623 in dappled-bison), the
  filing of the open inbox notes (**inbox**, "Filing a batch"), and the rewrite of the count of what waits on the player (the one form, **session-cleanup**, step 8) and the times in the restart prompt's
  `## Last checked` (**session-cleanup**, step 8). It is not a tick in the sense of the agent
  contract's one-notification rule, which keeps a wait from ending a turn on every minute.
- **The queue and the archive.** Agents never edit the queue or the archive; two writers on one
  entry is how a queue lies.
- **The queue as it stands on `origin/main`, not as it stood when the session started.** More
  than one session works this repository at once, and a design entry can be rewritten and merged
  while a brief is being written from the older text. Before briefing a milestone, `git fetch` and
  read its entry's folder on `origin/main`; a brief built from a stale entry produces work that
  contradicts a decision the player has already recorded, and the contradiction is only found at
  review. If `main` has moved, merge it into the branch before the next agent commit, not after the
  last one. **What is next is `tools/queue.sh` run on that checkout**: it prints the
  queue from each entry's band line (`priority:` and `after:`, the first lines of its
  `README.md`), and setting or moving a band is the orchestrator's one-line edit to that entry. The queue move that
  starts an entry's work drops its `upnext:` line, which puts it back in its band.
- **The merge order** when agents run in parallel — overlapping areas run sequentially instead;
  disjoint file sets are what makes parallel safe in a single repo.
- **The player's questions.** An agent's fork, silent choice, or measurement lands back with the
  player through the orchestrator, in the entry where the next reader will look for it. **An
  agent's "questions for the player" are never relayed as written**: each is searched against the
  player's recorded words and classed, and only a genuinely open one is posted (**board**,
  "Before a question goes up"). A brief tells the agent to put such choices in its report as
  candidates with the closest recorded words it found, not as questions to relay.
- **A defect a refactor step finds is filed to be fixed, never only noted** (silky-lemur #1450). When a
  step of a refactor finds that code it carries over unchanged does something the player's decisions
  say it should not, the defect is filed at once as an entry of its own, never left only as a line in
  a record, a report or a pull request, and is built in its band's turn. It is
  fixed to the player's decision for the thing, found in the records and playtests that built it
  (`tools/decisions.sh --in all <noun>`), not to whichever of the code or the doc reads better. A
  defect the step introduces, or one a review finds in the step's open pull request, is fixed inside
  that pull request (**pr-review**). The entry is filed `bug`, the band above `now`, since a bug is a bug and the band exists to be used
  (inbox #1519 in breezy-magpie), and so is started at once beside a refactor, not held by the fence
  that keeps other work waiting while the player has put one entry first (inbox #1210 in gentle-owl; the reading is
  listed under "Proposed, not asked for"); nothing else is filed `bug` on a reading (**playtest-feedback**, mossy-ferret #710).
- **An agent stays on one task, and no agent grows huge** (inbox #874 in minty-dolphin). An agent re-reads its
  whole context on every turn, so the cost of a long-lived one grows with every step it is kept
  for; a fresh agent instead rebuilds its context from scratch, so too many fresh agents cost too.
  **A hook holds this at the resume** (inbox #1291 in grassy-trout): `.claude/hooks/resume-guard.py` refuses, once,
  a `SendMessage` to a sub-agent whose context is past the size `references/writing-a-brief.md`
  gives for a resume, or whose context the harness has compacted on its own, naming which. That
  size is above the limit a task is scoped to, since an agent may go a bit over now and then
  (inbox #1291 in grassy-trout), and it comes earlier than the reassessment of an agent, since it is about resuming;
  neither it nor the limit counts turns (inbox #1298 in merry-badger). **The refusal asks one question: is the
  message a follow-up on the agent's own pull request, or new work** (inbox #1298 in merry-badger)? A follow-up (a
  delta review, review or CI fixes, a merge of `main`, an instruction to stop or wrap up) is sent
  again and the same message passes, since a job that short costs less on the agent that knows the
  pull request than on a fresh one. New work (the next step, the next pull request, another task)
  goes to a fresh agent briefed from the brief file and what this one left. The reassessment of an
  agent near 350k tokens applies on top (inbox #1298 in merry-badger; inbox #1917 in feathery-pelican).
- **A sub-agent whose context reaches about 350k tokens is reassessed** (inbox #1298 in
  merry-badger; inbox #1917 in feathery-pelican): whether its model suits that kind of work, whether it is stuck, and whether it is
  looping. There are exceptions. `tools/agents-to-reassess.py` flags such an agent, and the
  recurring check on the running agents (above) runs it; the agent is reassessed once it is
  flagged, and before it is sent anything more. The reassessment is a judgement and not a stop: a
  running agent goes on meanwhile, one found fine goes on after it, and which case is an
  exception the orchestrator judges. **Work that moves to another model starts from a new brief written for that model's
  agent**, whether the reassessment moves it or anything else does, and never from the old agent's
  context or transcript (inbox #1298 in merry-badger); a sub-agent's model is set when it is
  spawned and a resume carries no choice of one, so a change of model is always a new agent.
- **A task is scoped to stay under the limit by construction, never policed** (inbox #896 in plaid-raven). A brief
  carries no size line asking the agent to count its turns or tokens, and the orchestrator does not
  watch an agent's count while it runs, since either spends tokens on bookkeeping instead of the
  work. **The one exception is the recurring check** (inbox #1298 in merry-badger): there the
  orchestrator does read each running agent's size, by `tools/agents-to-reassess.py` from the
  agent's transcript, which costs the agent no turn and the orchestrator one run of a script. The
  hook above is no watching: it reads an agent's size only when a message is sent to it, and
  spends no model tokens. The orchestrator sizes every task before spawning it so that it
  finishes well under the limit.
  `references/writing-a-brief.md` says where the limit falls and how a task is cut to it (one kind
  of work per agent, one mechanism per pull request, a fresh builder per pull request of a split plan).
- **A warm agent is reused while rebriefing would cost more** (inbox #896 in plaid-raven). Briefing a fresh agent
  costs tokens too, so work on the agent's own pull request (review fixes, a delta review, a merge
  of `main`) goes back to its agent while it is warm (the
  cold-resume rule below), under the size a resume is refused at and not compacted automatically,
  which saves the rebriefing. A builder never takes the next step of a change, whatever its size:
  it is a new mechanism and goes to a fresh builder. Past that size, or once compacted, only the short jobs the refusal
  names as a follow-up (a delta review, review or CI fixes, a merge of `main`, a stop or wrap-up)
  still save it, and new work is a fresh agent's, which is the
  question the hook's refusal asks. What the orchestrator is told for free, such as the token
  count in an agent's finishing notification, is used: it says whether the agent is past the size
  a resume is refused at, and how the next brief should be sized.
- **A finished agent is not resumed after it has gone cold.** Sending a follow-up to an agent that
  reported an hour ago replays its whole transcript at full price, because the prompt cache behind
  it has expired (woolly-finch 5). Resume only while the cache is live, and the windows are exact:
  **Claude Code's cache lasts one hour, Codex's twenty minutes** (woolly-finch 6), counted from the
  agent's last request. **Resume only with five minutes to spare** — 55 minutes in Claude Code, 15
  in Codex — since the clock is the provider's and not observable from here (woolly-finch 7). Past
  that, spawn a fresh agent with a self-contained brief that names the branch and the report to read
  first.
- **An agent that died mid-task is replaced in its own worktree**, past the cache window
  (woolly-finch 22): a fresh agent, briefed from the brief file and what is on disk, whose first
  steps are to commit the inherited work and merge `origin/main`. `references/recovery.md` holds the
  steps, and is read before replacing one.
- **Nothing is committed into a worktree an agent is working in.** Queue docs, a merge of
  `main`, a fix the player wants urgently: wait for the agent's report, or do the work on a
  branch of its own from `main` and tell the agent what it will touch, so the later merge is
  small.
- **No agent runs `git stash`**, the orchestrator included: `refs/stash` is one stack shared by
  every worktree of the repository, and the agent contract ("Git") says what is done instead.
- **The main checkout is the player's test bed.** Whatever the player is asked to try out is checked
  out in the repository's own folder before they are told it is ready — never left in an agent's
  worktree under `.claude/worktrees/` (woolly-finch 8). That means freeing the agent's worktree
  first if it holds the branch (`git worktree remove`), then `git checkout` in the main folder, and
  saying so; and while the player is testing there, nothing touches that checkout but docs commits
  on the same branch.

## Recovering from an interruption

**In-flight state is kept where a fresh session finds it** (inbox #986 in brisk-pelican): the
repository, the pull requests and issues, the board, the briefs, and the local
`.claude/restart-prompt.md` for the orchestrator's own working state (which pull request waits on
what, which review is next, what a builder was told). That file is written during the session
whenever it is cheap, not only at the handover (**session-cleanup**, step 8); the board is the
player's information and answer channel, updated in batches (**board**). A session cleared,
compacted or cut off must be able to carry on from these alone.

**A limit or an outage stops every agent at once, and the pause's length decides what happens
next** (woolly-finch 26): after a brief pause each agent is nudged, since its cache is warm; after a
long one each is replaced by a fresh agent in its own worktree. The player usually says which kind
it was, and usually hands the session off before a limit hits, though not every limit is seen
coming. **Run `tools/agent-status.sh` before touching anything**, then follow
`references/recovery.md`, which holds the steps for both kinds of pause and for a single dead agent.

## Proposed, not asked for

The rules in this file that are the filer's proposal or reading, not the player's words, each open
to the player's correction:

- **How the `Items:` line is held** ("The task description is the contract"): the player's words are
  that an item actually gets read before work on it goes on (inbox #2788 in olive-lemur). The orchestrator's reading:
  that no number of attempts lets an unread item through, that a changed one is read again, as is one
  read before a compaction, that a line or an item the hook cannot find refuses too and the agent
  corrects its line, and what counts as a read. The builder's proposals: that a missing line is refused without end too; that a
  Blender script under `docs/evidence/` is a model's source beside `art/` and `assets/atlases/`; and
  `Items: none, <reason>`.
- **What a slow machine calls for instead of a pause** ("Running agents in parallel"): the player's
  words are that the orchestrator does not need to pause things (inbox #2131 in calm-magpie). The
  orchestrator's readings, open to the player's overturn: that the rule covers stopping a running
  agent too, not only a pause, and holding back startable work; that the orchestrator's plan of how
  many agents run the game at once, each with one run of it at a time, is what bounds the load; and
  that the orchestrator tells the player what uses the memory rather than saying nothing.

- **What happens where the records and playtests say nothing about a thing a refactor found**
  ("What the orchestrator keeps", the bullet on a defect a refactor step finds): that the question
  goes to the board before either the code or the doc is changed to match the other. The player's
  words are that such bugs are fixed (silky-lemur #1450).
- **What "bug" means for a defect a refactor step finds** ("What the orchestrator keeps"): the code
  doing what the player's decisions or the docs say it should not, the board's wording; a finding the
  investigation shows is not one (a probe or a doc that is wrong) leaves the band. The player's words
  are that such a bug is filed in the bug band (inbox #1519 in breezy-magpie).
- **That a bug a refactor step finds starts at once beside a refactor** ("What the orchestrator
  keeps"), not held by the fence that keeps other work waiting while the player has put one entry first (inbox #1210
  in gentle-owl): the board's option for the bug band said so, and the player answered "bug is higher
  than now" (inbox #1519 in breezy-magpie), read as taking that option whole.
- **Every row of the model table that carries no citation**, the merging row among them, to be
  revised once the agent counter holds enough entries (inbox #900 in freckled-moose). The player
  asked for a granular table revised after experiments or statistics, and for Haiku to be tried on
  captures and measuring.
- **That a stronger model than a row names takes a milestone whose geometry or contracts warrant
  it** ("The model table"), and that for a build these are part of what decides which model can do
  it; the player's words are that the model is chosen by judgement (woolly-finch 15).
- **That a review of a change to what a rule says goes to Opus** and a skill's wording alone to
  Sonnet ("The model table").
- **That a pull request that carries a drawing is reviewed by Opus** ("The model table"); the
  player's words are about the model that makes the drawing (PLAYTEST-123 8), not the one that
  reviews it.
- **How a design is made, and which path** ("How a design is made", "Which path", "The lighter
  path"): the player's words are "do all four" to the suggestion to use the debate only for
  structural designs and, for wording, feel and cues, one design plus one critique with no
  discussion rounds, then build (inbox #2106 in azure-stork); the reasons are the usage analysis's,
  not the player's. The orchestrator's proposals, open to the player's overturn: that every design
  that is not structural takes the lighter path, wording, feel and cues being the player's
  examples; that a contract is an interface between classes or systems; that a design with any
  structural part, or in doubt, is structural; that the orchestrator decides and the designer's
  brief names the path on a line of its own after the mechanism's; that the lighter path stays with
  one Opus designer and a fresh Opus critic (inbox #3021 in azure-hedgehog, which names the
  planners of the debate); that the critique is a planner's reduced to what is wrong with the one
  design, with no plan of its own; that the designer revises once from it, answering each point in
  a line, with no reply back to the critic (the orchestrator resolving it instead is what the
  record misty-dolphin rejected for the debate's joint plan: the session's view in the design);
  that a point only the player can decide goes to the board before the build; that the revised
  design is in the entry's folder and every step's brief points at it; and that the working lives
  where the debate's does.
- **How the two-planner debate is run** ("How a design is made", "The debate"): the player's words
  are that the debate and several planning agents are used for upcoming planning sessions, open
  work items included (inbox #2051 in curly-lynx), that the two planners plan apart and critique
  each other's plan (inbox #2046 in teal-gecko, inbox #3021 in azure-hedgehog), and that they are
  one Opus and one Sonnet for their different biases (inbox #3021 in azure-hedgehog). The filer's
  readings: that it covers a design for an open work item and any planning session of that size
  (narrowed to structural designs by inbox #2106 in azure-stork, the bullet above), and not a fix
  of a few files with a test, an investigation or a build from a signed plan; the rounds, who
  relays them and that one planner drafts the joint plan; the file names; where the signed plan lives; that the forks pass the board's check; and the
  evidence folder and record that keep the working.
- **What the model table carries over to the planners, the designer and the critic**: that each
  writes only its design or critique and neither builds nor reviews it, that the lowest model
  builds and Opus reviews, are the player's rules for whoever designs (inbox #1501 in silky-lemur,
  inbox #1504 in silky-lemur), read as holding for both planners. That Opus is the model considered
  for another task that needs planning is the filer's reading of inbox #1264 in olive-ferret after
  inbox #3021 in azure-hedgehog.
- **What is drawn by lot, and how far the rule reaches** ("A choice about how the work is done is
  drawn by lot", "The debate", "The lighter path"): the player's words are that such a choice in a
  rule is drawn at random and recorded (inbox #3021 in azure-hedgehog), said of who drafts the joint
  plan and of what happens when one of the two models cannot be used. The session's readings: that it
  holds for every choice about how the work is done, and its limits (only where no way is known to be
  better; not how the game plays, not what the player has decided, not where one way is unsafe); that
  the draw is a tool's and its answer kept for the case; the day a wait lasts at most, and that the
  two of one model go on after it; their numbered file names, the lot between them and the case name
  of their own that their lot and figures go under; and the same lot on the lighter path.
- **What a debate counts** (step 5 of "The debate", `references/counting-a-debate.md`): the
  player's words are that this kind of count is part of the rule, made again when the plan is
  built, and that its figures are kept (inbox #3021 in azure-hedgehog). The orchestrator's: the way
  of counting a point and a build fault, that the pairings are compared by build faults for each
  debate, the lists kept with the working, the table and its columns, the counter's lines, that the
  figures are put to the player after five
  debates.
- **How versions are kept apart** (the grading paragraph above "How a design is made"): the
  player's words are that Opus 5.5 is treated as separate from Opus 5.6 (inbox #3021 in
  azure-hedgehog). The orchestrator's: that this holds for every family, count and comparison, that
  the id is taken from the agent's run and never typed, that what no run or transcript names stays
  unknown, and that a family's versions are summed only where that is asked for.
- **Where the rule stands** ("The task description is the contract", "Running agents in parallel",
  the opening list): the player's words are "do all four" to the suggestion of one mechanism and
  one fresh builder per pull request, with a plan's steps split into separate briefs before anyone
  is spawned (inbox #2106 in azure-stork). The filer's: the definition of a mechanism (in
  `references/writing-a-brief.md`), that the rule is also a line in the opening list, that a
  brief's text is written from `origin/main` when its step starts, that steps which neither share
  a file nor build on another step's change start together, and that a builder's own review fixes
  and merges of `main` stay with it while it is warm.
- **That a brief names the layer its work belongs to** ("Code is designed by layer"), made in
  **designing-classes** (plush-kestrel).
- **What going first comes to for work on how the project is worked on** ("What the orchestrator
  keeps"; the rule is inbox #1305 in grassy-trout): that it is startable ahead of an entry the player has put
  first (the fence it passes is inbox #1210 in gentle-owl, whose reason, work done twice on code
  about to change, is about the game's code; such work that does edit a file the entry put first
  is rewriting, a comment in it or a skill's account of it, is sequenced with that entry's work
  like any two changes to one file); that its pull requests are reviewed and merged first, behind
  a queue update only; that the next builder or reviewer started is started for it; that its
  entry carries `upnext: true`; that no running agent is stopped for it; that "anything else of
  that kind" takes in the workflows under `.github/` and the harness's settings files; and that a
  wait the player set on an entry holds against it until they move it.
- **That the orchestrating session never moves its own workspace while a sub-agent runs**
  ("Running agents in parallel"), with the way it writes on a branch instead and the way back
  from a switch (`references/worktrees-and-disk.md`): the filer's fix of a gap in this skill.
- **That the 45-minute check is a recurring job about every 30 minutes**, and the reading that it
  is not a tick under the contract's one-notification rule (the rule is gentle-owl #1255).
- **That the one recurring job reads the board and lists the inbox at every run of the 30-minute
  job, so no gap passes about 55 minutes, and files on the same beat** ("What the orchestrator
  keeps"), the out-of-tasks note being the line under Running on the board, and the 45-minute wake
  also looking at the open pull requests and `tools/queue.sh` on `origin/main`. The player's
  words are that the check covers the board and the inbox, the hour meaning under about 55
  minutes, the periodic filing, the note on the board and the wake every 45 minutes (inbox #1619
  in teal-dolphin, inbox #1621 in teal-dolphin, inbox #1623 in dappled-bison).
- **How the resume hook remembers and words its refusal** ("What the orchestrator keeps"): the
  filer's design. The player's are the hook itself, refusing the resume of an agent that has
  compacted automatically or grown too large (inbox #1291 in grassy-trout), the size it refuses at (inbox #1917 in feathery-pelican), that nothing
  counts turns, and the question the refusal asks, with a follow-up sent again and new work given
  to a fresh agent (inbox #1298 in merry-badger). Proposed: that a refusal is remembered for one sender, one target
  and one message text, so that only the very same message passes when sent again; which jobs the
  refusal lists as a follow-up and as new work; and that the hook refuses at the first token past
  the number.
- **How the player's other words on agent size bear on the refusal** ("What the orchestrator
  keeps"): the orchestrator's reading. Read as: the room to go a bit over now and then
  (inbox #1291 in grassy-trout) is the distance between the limit a task is scoped to and the size a resume is
  refused at, and a resend to an agent near 350k tokens waits for its reassessment (inbox #1298 in merry-badger; inbox #1917 in feathery-pelican).
- **What the reassessment of a sub-agent at about 350k tokens adds to the player's words** ("What
  the orchestrator keeps"). The player's are the number (250k, 300k, 350k for the three limits, inbox #1917 in feathery-pelican), the three questions, that there are
  exceptions, the script that says which agents to reassess, and the new brief at a change of
  model (inbox #1298 in merry-badger). The filer's: that it is a judgement and not a stop, so a
  running agent goes on meanwhile and one found fine goes on after it; when it happens, once the
  agent is flagged and before it is sent anything more; that the check which reads a running
  agent's size is the recurring one; that this reading by the script is the one exception to the
  rule against watching an agent's count while it runs (inbox #896 in plaid-raven), a brief still
  carrying no size line and no agent counting its own turns or tokens; that the orchestrator
  judges which case is an exception; and which exceptions there are, none being named in the rule,
  where the session that reviewed the usage proposed these: an agent whose context is mostly the
  output of runs (measuring, capturing), and one that finished its change cleanly.
- **That the change of model is a clause of the reassessment and not a rule of its own** ("What
  the orchestrator keeps"): the orchestrator's answer to the player's question whether it is
  relevant at all (inbox #1303 in grassy-trout). A resume cannot change an agent's model, so the words decide only
  that the new model's agent is briefed afresh and is not handed the old one's context.
- **What "The game in Rust and the old one" adds to the player's words**: theirs are that there is no release, that `/rc/` is
  where everything is refined and that it is released once it is ready (inbox #3106 in breezy-llama), and that features
  resume once switched over (amber-kestrel under "Keep everything the same"), and that the old version is removed (inbox #3109 in
  breezy-llama). The orchestrator's readings: that work on how the new game plays starts now; that nobody asks for a release; that no
  fault is mended in the old game any more, not even a bad one; and that `/old/` and the front address stay as they are until the player lets them go. The planners' is what a wave is measured by and what
  happens near the weekly limit.
