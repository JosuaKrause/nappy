# Whoever is sent at her is still out of view after their first step

**What the player gets:** a cyclist, and anybody else sent down her line, rides or walks into the picture from its edge and never appears inside it.

**What is known.** `_first_step_of()` in `tests/test_no_pop_in.gd` answers nothing for a row that is not drawn from a model; asked of the cyclist too, the check fails. How much of the cyclist shows, from which directions and whether an eye catches it in one frame is not measured.

**What to do.** Measure it first: for each row sent at her, how many pixels of the picture, its rim and its shadow are in view on the first drawn frame. Where it is more than nothing, the placing leaves room for the step as it does for the modelled men (`EventFootprints`, `SpawnSiting`), and the check asks it of every row. What that changes in where and when each comes into view is given as the record quiet-puffin-azure-ibis gives it for the robber.

**What stays:** how long a warning stands before its danger arrives, and how fast each is.
