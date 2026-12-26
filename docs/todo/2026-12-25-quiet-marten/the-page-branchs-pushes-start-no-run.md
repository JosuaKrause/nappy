# The page branch's pushes start no run

**What there is:** `.github/workflows/ci.yml` runs on every push to a pull request's head, and `tools/page-branch.py` pushes to the head of the page's draft, `art-brisk-toad-every-new-model`.

**Proposed, not asked for:** the workflow skips that branch, or the commit that `tools/page-branch.py` makes says so in its message (`[skip ci]`). The plainer of the two is the commit's word, since it changes no workflow.

**Built when:** a push of a picture to the page's branch starts no run, and every other pull request's run starts as before.
