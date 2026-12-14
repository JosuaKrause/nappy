priority: later

# fluffy-dolphin — The crossing warning's second call-off can never run · filed 2026-12-13

**Where this comes from.** The work that moved the door-crossing tests onto drawn streets (pull request 2181, the record gentle-otter-busy-dolphin) found a branch of the game's code that no input reaches, and left it alone, since that pull request changed tests only. It is filed by the orchestrator with no inbox note.

**What it is about in play.** When she walks under the raised boom of a checkpoint without being inspected, the guard at the hut raises his hand, and she has a moment to walk back before he comes after her. Walking back calls the warning off.

**Proposed, not asked for:** the band `later`. Nothing in play changes: it is dead code, removed so that a reader does not take it for the way the warning is called off.

**Items.** [delete-the-second-call-off.md](delete-the-second-call-off.md).
