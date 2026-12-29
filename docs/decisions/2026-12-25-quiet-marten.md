# quiet-marten — A push to the page of pictures' branch starts no CI run · 2026-12-26

Found by the assistant, not asked for by the player: every push of a picture to the page's branch (`tools/page-branch.py`, the draft #2231) started a docs-only CI run of a draft nobody merges, which took a few machine minutes from `main` and from pull requests that wait.

**Met by snowy-elk**, a branch's tests at GitHub run only when they are asked for: no push to any branch starts a run, so the page's needs no exception of its own. The two ways the item proposed, the workflow skipping that branch and `[skip ci]` in the tool's commit message, were not built. Seen on #2896: a push to its branch started nothing.
