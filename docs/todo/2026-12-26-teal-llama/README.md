priority: now

# teal-llama — Several ready pull requests land together with one test run · filed 2026-12-26

**The player's words** (the playtest file is `docs/playtests/2026-12-26-plush-hedgehog.md`), direct quotes, in the order said:

- "You can also do rollup prs where if multiple prs are ready they get merged together into each other and then that commit gets CI and merged into main. That reduces the number of main CIs" (inbox #2893 in plush-hedgehog).
- "use roll ups to merge rust rewrite prs together to avoid ci delays. also use roll ups in general, oo" (inbox #2893 in plush-hedgehog).

**Read as** (the assistant's reading, not the player's words):

- Pull requests that are ready at the same time go into `main` as one roll-up, so that the tests run for `main` once in place of once each.
- It is the general way to land, not for the rewrite in Rust alone.

**What it builds on:** the change that runs a branch's tests at GitHub only on demand (pull request #2896), and its command that asks for a run. It starts once that is in `main`.

**The band `now`** is the orchestrating session's, open to the player's overturn.

**Items.**
1. [a-command-lands-several-pull-requests-together.md](a-command-lands-several-pull-requests-together.md)
