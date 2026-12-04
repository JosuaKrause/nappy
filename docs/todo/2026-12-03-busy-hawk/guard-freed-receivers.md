# A script method called on a node that can be freed is guarded

Proposed, not asked for: the player's ask is to know whether the crash can recur in the tools; it can, wherever test or game code calls a script-defined method through a typed receiver that may be freed during an `await` (the loop `while hold.is_running()` over a node that frees itself), because Godot 4.7.2 segfaults there instead of reporting "previously freed". A native method call and a property read on the same freed object report cleanly.

Add the rule to **godot** ("Structure" or "Types"): such a receiver is checked with `is_instance_valid()` in the same condition, before the call. The plainer alternative is no rule: the engine bug is reported upstream (the other item) and a crash is read from `tools/test.sh`'s "the engine died" line when it happens. The skills are outside the investigation that found this, so the sentence waits for a builder.
