# The named askers ask the owner

**Step 7c of the plan** (section 2.3). **She sees:** nothing.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak).

**What it is:** the ambient figures (`dawn_ambient.gd`) and what `ResistanceDirector` and `EventDirector` put down themselves (`spawn_extra()`, a walker or a run sent toward her) each ask the owner by name before they stand. A run that crosses a sidewalk is sited so that its line clears every body. Day 7's task van asks already that it stands over no lamp's foot, through `FixtureGroundRule.stands_over_a_foot()`, the question to ask for the others. It does not ask about street trees: the director can draw it onto a tree's pit (25 of about 10,700 sidewalk tiles in one city, none of 130 cities seen), and this step closes that too. Two things a director stands are only measured to reach no foot: the raid's two vans beside her door and the roadblock put across a section on day 13. **Files:** `dawn_ambient.gd`, `resistance_director.gd`, `event_director.gd`. **Waits for:** nothing. **events**, **city** and **godot** govern the files.

**Checks:** an ambient figure, and a walker or a run the director sends, each sited beside every kind, stand clear of it.
