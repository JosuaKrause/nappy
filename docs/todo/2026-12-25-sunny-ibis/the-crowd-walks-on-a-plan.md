# Whoever walks or drives keeps to a plan until something unexpected happens

**What the player gets:** less lag from the crowd, which is the largest part of a frame on the phone: a walker's or a car's way is worked out once and followed.

**The player's words:** "most of the time a movement path doesn't change. you can compute it once. you only need to recompute it if something unexpected happens" (inbox #2819 in spotted-otter).

**The design is made**, by the debate of two planners (**orchestrating**, "How a design is made"), and signed: [plan.md](plan.md), which a builder reads whole. It is the planners' proposal, open to the player's overturn. The planners' working files, among them the measurement it cites (`measured/REPORT-STEPS.md`), are not committed.

**Its five steps**, each a pull request of its own:

- **Step 0,** the cheap savings that change nothing, is being built (branch `perf-the-crowds-step-asks-less`).
- **Step 1 is next:** walkers nobody sees go on inside their tile, and a suite holds two crowds, plans on and off, to the same ticks. The plan's section 7 is its brief. It needs step 0 on `main`.
- **Step 2:** a plan runs as far as the ground is known clear, and a changed body cuts it.
- **Step 3:** cars far from her drive on what the crowd already feeds them.
- **Step 4:** the lanes' queues and who is at which junction are kept and not gathered anew each tick.

After step 1 the later steps are looked at anew, on what a planned tick costs.

**What has to hold:** the fairness contracts (cars and crosswalks, warnings), nobody walks through anybody, the sleep and meter figures, and determinism.

**For the player,** once step 1 is merged: a frame record of day 1 from the phone (the plan's section 9).
