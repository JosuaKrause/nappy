# A thousand records are read on a small stack

**What there is:** the JSON reader of `base` (`game/crates/base/src/json.rs`) refuses lists and records that stand more than 1,024 deep in each other, the limit Godot's has, with an error. Below that limit it can still crash: about 1,000 records in each other overflow a stack of 2 MB in a test build and of 512 KB in a release one, and 1 MB is enough in release. How it goes in a page is not measured. A save, the browser's store and a fetched file are read from outside, and nothing read from outside may stop the page (the plan of sandy-bunny, section 10).

**Proposed, not asked for:** the reader keeps its own stack in place of calling itself, or takes less of the machine's for each level. The plainer alternative is a lower limit, which would refuse a file Godot reads.

**Built when:** 1,024 records in each other are read, and one more is refused with an error, on a stack of 512 KB in a test build.
