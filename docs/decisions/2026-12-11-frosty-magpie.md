# frosty-magpie — A slow machine is no reason to pause running agents · 2026-12-11 · not from an entry

## The player's words

The player said everything felt sluggish (inbox #2131 in calm-magpie). The orchestrator had found swap nearly full (6.5 of 7 GB) and a load of 12 to 16 with two agents running the game, and had paused the city test-audit agent to free the machine. The player's next words were that things need not be paused (inbox #2131 in calm-magpie).

## What was built

A rule in **orchestrating**, in "Running agents in parallel" beside the disk reserve's rule, and one line in the skill's opening list: a slow or swapping machine is no reason to pause running agents. The orchestrator tells the player what uses the memory and keeps the work moving, and the engine limit on agents that run the game at once is what bounds the load. The disk reserve's rule, that a low-disk warning stops new work, is unchanged: it concerns a full disk, which stops a tool, and not time lost to swap.

## What was rejected

- **Pausing the agent that uses the most memory**, which the orchestrator did and the player answered. A paused agent holds its worktree and its cache clock, and past the cache window it is replaced by a fresh agent at full price (**orchestrating**, "A finished agent is not resumed after it has gone cold").
- **Stopping or holding back new agents for the load**: not asked for, and the rule reads the player's words as covering it; the readings (that the rule covers stopping and holding back, that the engine limit is the bound, that the player is told what uses the memory) are the orchestrator's and are listed under the skill's "Proposed, not asked for", open to the player's overturn.
