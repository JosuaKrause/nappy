# tawny-ibis — An agent starts no Workflow and spawns no agent of its own unless its brief says so · 2026-12-11 · not from an entry

## What the contract says

`.claude/skills/orchestrating/references/agent-contract.md` ("Scope") holds the rule: an agent starts
no Workflow and spawns no agent of its own unless its brief says so by name. A Workflow needs the
player's explicit opt-in, which only the player gives, so neither the orchestrator nor a brief grants
it on its own.

## Why

The orchestrator plans which agents run and how many run the game at once (the engine limit agents
keep). An agent's own agents are invisible to that plan and add runs it never counted. A Workflow adds its own opt-in on
top: it is the player's to give.

## Where the opt-in comes from

A Workflow needs the player's explicit opt-in by the Workflow tool's own rule in Claude Code; it is
the harness's requirement and no part of the orchestrator's proposal. A brief that names a Workflow
cites where the player's opt-in is recorded (an inbox note or a playtest statement), so a reviewer
can check it. The rule also covers `/code-review`'s many-agent levels (`max`, `ultra`), and the
briefs of a review, a measurement or a design, not only those `tools/agent-setup.sh` prints.

## What was found

A sub-agent briefed for the test audit's overlap step started a Workflow of three agents of its own
to propose mutations. The contract said nothing about a sub-agent starting one or spawning agents,
so nothing in the brief stopped it.

## Rejected

A hook refusing the Workflow or agent-spawning call. It would stop a call a brief does name, and a
hook that tells those apart has to read the brief and the transcript, which is more machinery than
one recurrence warrants. Not now: if the rule is broken again with the text in place, a hook is the
next step.

## Open to the player's overturn

The rule is the orchestrator's proposal. No word of the player's is cited for it, since the player has
said none on this point, and it stands until the player overturns or amends it.
