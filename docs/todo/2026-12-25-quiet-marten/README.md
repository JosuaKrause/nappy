priority: later

# quiet-marten — A push to the page of pictures' branch starts a CI run · filed 2026-12-25

**Found by the assistant, not asked for by the player.** The pictures made for the page of pictures go on the branch of pull request #2231, a draft that stays open to hold them (`tools/page-branch.py`), and every push there starts a CI run of that draft, which nobody reads. The draft changes only files under `docs/`, so the run is a docs-only one: `classify`, `hooks`, `gates`, `cost-table` and `test` run, and the game's jobs (`game`, `plan`, `shards`, `browser`, `costs`) are skipped. What runs takes a few runner minutes from `main` and from pull requests that wait.

**The band `later`** is the filer's proposal, since what it takes is small.

**Items.**
1. [the-page-branchs-pushes-start-no-run.md](the-page-branchs-pushes-start-no-run.md)
