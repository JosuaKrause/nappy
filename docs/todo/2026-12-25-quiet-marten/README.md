priority: next

# quiet-marten — A push to the page of pictures' branch runs the whole CI · filed 2026-12-25

**Found by the assistant, not asked for by the player.** The pictures made for the page of pictures go on the branch of pull request #2231, a draft that stays open to hold them (`tools/page-branch.py`). Every push there starts the whole CI run of that draft, which nobody reads and which takes runners from `main` and from pull requests that wait.

**The band `next`** is the filer's proposal.

**Items.**
1. [the-page-branchs-pushes-start-no-run.md](the-page-branchs-pushes-start-no-run.md)
