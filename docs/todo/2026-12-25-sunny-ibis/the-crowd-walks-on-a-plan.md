# Whoever walks or drives keeps to a plan until something unexpected happens

**What the player gets:** less lag from the crowd, which is the largest part of a frame on the phone: a walker's or a car's way is worked out once and followed.

**The player's words:** "most of the time a movement path doesn't change. you can compute it once. you only need to recompute it if something unexpected happens" (inbox #2819 in spotted-otter).

**The design is made**, by the debate of two planners (**orchestrating**, "How a design is made"), and signed: [plan.md](plan.md), which a builder reads whole. It is the planners' proposal, open to the player's overturn. The planners' working files, among them the measurement it cites (`measured/REPORT-STEPS.md`), are not committed.

**Its steps**, each a pull request of its own, numbered as the plan's section 6 numbers them. Step 0, the cheap savings that change nothing, is built (the record olive-wombat-velvet-hawk): **it measures 1.1 ms or 10 % of the crowd's tick with the cars in, not the 1.3 ms or 15 % the plan was written with.** The plan's other figures that rest on step 0, such as section 7's 3.9 ms for the walkers nobody sees and its saving of 1.8 to 2.3 ms, were worked out from the older one.

- **Step 1 is next:** walkers nobody sees go on inside their tile, and a suite holds two crowds, plans on and off, to the same ticks. The plan's section 7 is its brief.
- **Step 2:** a plan runs as far as the ground is known clear, and a changed body cuts it.
- **Step 3:** cars far from her drive on what the crowd already feeds them.
- **Step 4:** the lanes' queues and who is at which junction are kept and not gathered anew each tick.

After step 1 the later steps are looked at anew, on what a planned tick costs.

**What has to hold:** the fairness contracts (cars and crosswalks, warnings), nobody walks through anybody, the sleep and meter figures, and determinism.

**For the player,** once step 1 is merged: a frame record of day 1 from the phone (the plan's section 9).
