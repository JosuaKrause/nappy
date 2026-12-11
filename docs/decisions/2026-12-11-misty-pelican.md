# misty-pelican — A sub-agent may start helper agents in a fixed structure · 2026-12-11 · not from an entry

## What the contract says

`.claude/skills/orchestrating/references/agent-contract.md` ("Scope") holds the rule. An agent starts no
Workflow unless its brief names it, and cites where the player's opt-in is recorded. An agent may start
helper agents with the Agent tool, without its brief naming them, inside these limits:

- one level deep: a helper starts no helper, no Workflow and no agent of its own;
- at most three helpers live at once per agent;
- a helper's model is the model table's row for its task, with no fixed model per kind; a review helper
  takes the review row of the pull request it reviews (the table has the rows: Opus for a play-changing,
  design or drawing pull request, a change to what a rule says and anything Fable designed; Sonnet for
  a queue update, a skill's wording alone or a small delta);
- a helper that runs the game counts as its parent's own run: each agent holds one Godot run at a time
  (the contract's "Machine"), and a parent and its helpers share that one;
- a helper edits no file the pull request carries; it writes only its own outputs (probe results, logs,
  proposals, a draft for the parent to read) into a folder of its own under the parent's named design
  folder in the main checkout or the parent's scratch space, and makes no commit, push or GitHub write;
  the parent alone edits the pull request's files, commits, pushes and posts, and a review helper
  posts nothing;
- the parent's brief to a helper says it is a helper and carries these limits (it starts no agent,
  writes only its own folder, runs no game unless the parent counts the run), passes on the parent's
  fences, and passes no GitHub role, since a helper writes nothing there;
- the parent names each helper (agent id, model, task) in its report.

`/code-review`'s many-agent levels (`max`, `ultra`) stay outside the structure: they start agents it
does not bound, so a brief names them or they do not run. The sentence in **orchestrating** that every
brief carries the rule, and the one in **pr-review** for a review brief, say the same.

## Why

Each limit keeps one thing the orchestrator plans true when an agent delegates. The rule that each agent
holds one Godot run at a time is kept by counting a helper's run as its parent's. The model table gives the
model for each kind of task, and a helper's task has a row. The grading counts each agent's cost and
result with `tools/agent-stats.py`, which needs the helper named in the report. The worktree fences
keep the files an agent may touch, the commits and the GitHub writes with the one agent the brief
names. One fresh builder per pull request (inbox #2106 in azure-stork) is the clash a helper could
cause: a helper that edited the pull request's files would be a second builder on it, so a helper
writes only its own outputs and the parent alone edits what the pull request carries.

## What tawny-ibis said and why it changed

tawny-ibis (`tools/decisions.sh tawny-ibis`) made the rule that an agent spawns no agent of its own
unless its brief says so by name, because an agent's own agents were invisible to the orchestrator's plan
and a sub-agent had started a Workflow of three agents of its own. The rule rested on the orchestrator's count of the agents running the game at once, to
which an agent's own agents add runs it never counted; the orchestrator's answer to the player added the
model table, the grading and the worktree isolation. It was the orchestrator's proposal alone; only the
Workflow's opt-in was the harness's requirement.

The player asked what the issue with a sub-agent running sub-agents is, and, given the reasons, said it
may be allowed in a structured manner (inbox #2128 in coral-beaver). The structure above is the
orchestrator's pick of what that structure is, since the words settle that helpers are allowed and not
their shape. It makes each reason hold by construction instead of by a ban: the plan sees every helper
because the report names it, and a helper cannot add a run, a commit or a post the parent could not.
The Workflow part of tawny-ibis stands as it was.

## Rejected

- **Read-only helpers that run no game**, the narrowing the orchestrator offered first. It keeps the
  one-run rule by never touching it, and it forbids a measure helper that has to run the game, which is
  the commonest helper job. Counting a helper's run toward its parent's one run costs the same
  guarantee and allows it.
- **Helpers that start helpers.** A second level makes the count of live agents the product of two
  limits and puts agents beyond what the parent's report names; one level keeps three the bound.
- **A hook refusing an Agent call over the limits.** tawny-ibis rejected a hook for the same reason: it
  has to read the brief and the transcript to tell a helper inside the structure from one outside it.
  If the structure is broken with the text in place, a hook is the next step.

## Open to the player's overturn

The structure is the orchestrator's pick on the player's go-ahead, and it stands until the player
overturns or amends it: the three at once, the one level and the model by task are the numbers to move.
