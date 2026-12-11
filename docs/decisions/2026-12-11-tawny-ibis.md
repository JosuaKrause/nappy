# tawny-ibis — An agent starts no Workflow and spawns no agent of its own unless its brief says so · 2026-12-11 · not from an entry

## What the contract says

`.claude/skills/orchestrating/references/agent-contract.md` ("Scope") holds the rule: an agent starts
no Workflow and spawns no agent of its own unless its brief says so by name. A Workflow needs the
player's explicit opt-in, which only the player gives, so neither the orchestrator nor a brief grants
it on its own.

## Why

The orchestrator plans who runs, and how many agents and Godot runs are live at once. An agent's own
agents are invisible to that plan and add runs it never counted. A Workflow adds its own opt-in on
top: it is the player's to give.

## What was found

A sub-agent briefed for the test audit's overlap step started a Workflow of three agents of its own
to propose mutations. The contract said nothing about a sub-agent starting one or spawning agents,
so nothing in the brief stopped it.

## Open to the player's overturn

The rule is the orchestrator's proposal. No word of the player's is cited for it, since the player has
said none on this point, and it stands until the player overturns or amends it.
