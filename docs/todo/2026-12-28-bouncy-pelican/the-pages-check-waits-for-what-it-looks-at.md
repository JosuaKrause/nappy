# The page's check waits for what it looks at

**What is seen:** on a busy computer the page's check (`game/crates/shell/page/check.mjs`) fails without a fault: `logged()` gives up after 5 s where `until` waits 40 s, and the finger's case waits a fixed 4.5 s (review of #3018).

**Done when:** both wait for what they look at.
