# The cover rule's check moves a plan between two asks

**What there is:** in `tests/test_in_view_rule.gd` the check of what the rule keeps of the list it is told (`reads_among()`) has nothing left to hold: the rule that nobody stands where a parked vehicle covers them keeps nothing of that list. What it does keep is what it read of each plan, by the plan's version, and no case moves a plan between two asks (the review of #2850).

**Proposed, not asked for:** in its place, a van standing clear, asked once, then moved over the man (`EventPlan.came_at()`), then asked again.

**Built when:** a case goes red where the rule keeps what it read of a plan that has moved.
