# Releasing

The detail behind **committing**'s "Releasing": what CI and the deploy check, how the notes are
generated, what `tools/release.sh` refuses, and why a browser fetches a release whole. Read it
before cutting a release or answering whether a commit is live.

**The root serves a named release, `/rc/` serves `main`, and `/old/` the old game.**
`https://nappy.josuakrause.com/` serves the release `tools/root-release.txt` names, which a pull
request moves, `https://nappy.josuakrause.com/rc/` serves the build of `main`, rebuilt at every push
to it, no tag needed (inbox #1811 in speckled-elk; below), and `https://nappy.josuakrause.com/old/`
serves the game in Godot, built from the tag `tools/old-game.txt` names. `.github/workflows/ci.yml`
runs the repository's checks and tries the page in Chrome on every push to `main`, and on a pull
request when its tests are asked for (**verify** says which run on what). A push to a pull request
starts nothing and cancels nothing; asking again cancels its older run, and a run on `main` is never
canceled. `.github/workflows/deploy.yml` fires on a push to `main` and on a release tag (`vX.Y.Z`).
On `main`: verify, plan, the build and browser check of the root's release, the old game and `main`,
assembly, publish. On a tag: verify, then the GitHub Release, and nothing published to Pages. **The
deploy does not run the suite again.** Its first job asks the API for the `test` check on the pushed
commit and refuses to build without it, so a red `main` publishes nothing and the live site stays as
it was; the `version tags` ruleset requires the same check on the commit a tag points at, so a tag on
a red or untested commit cannot be pushed, the same read `tools/release.sh` waits on before it tags.
The deploy's own browser check, on the very files it publishes, is the second look rather than the
first.

**One push is published over a failed `test`: one that changes only `tools/root-release.txt`** (the
orchestrator's pick). **It carries a going back past a broken new page and past nothing else.** The
pull request that moves the line needs a green `test` before it can merge, and its run is on `main`
with that line changed: it skips `page` alone, so a `main` that fails `rust`, `gates`, `hooks` or any
other check keeps the line from merging. **Then mend or take back that change on `main` first.** The
`main` ruleset has no bypass, so merging past the check means the player switching it off in GitHub's
settings for that one merge. Where the line merges, the release it names passed `test` before it could
be tagged, and `rc/` gets `main` as it is if its page passes in the deploy, although its `test` is red:
the one time a red `main` is published. Where the page does not pass, the root goes out without it and
`rc/` forwards to the root. The deploy still waits for `main`'s run to end. The plainer alternative is
no exception, and a going back that waits until `main` is green.

**The release's notes are generated, not written.** A release tag's deploy runs `tools/release-notes.py
<tag>` — deterministic from git alone, no model and no network call to compute — and publishes its
Markdown as the tag's GitHub Release (`gh release create --notes-file`, or `gh release edit` when a
release for that tag already exists, so a re-run of the deploy is idempotent). The game's part is
what a player reads, so it comes first and whole: one bullet per commit's own subject line on
`main`'s first-parent history. The changes to the tools, tests and documents are given as a number
under Tooling and docs, with the compare link under it. The title's prefix says which is which,
`[game]` or `[tooling]` (or `[docs]`, `[queue]`, `[tests]` and the like, which name the second), and
is dropped from the bullet; a title without one is sorted by the paths the commit changed. A
rollup's commit counts as each pull request it brought in, read from the table in its message
(`rollups.md`). **GitHub takes at most 125,000 characters for a release's text** and refuses more, so
where the game's part is too long by itself the notes keep its newest bullets, each whole, and say
how many more there are, with the compare link. A patch tag (`vX.Y.Z`, `Z>0`) covers everything since the
previous tag; a minor tag (`vX.Y.0`) covers everything since the previous `.0` tag, folding in every
patch between them, and a major tag is treated the same way. `tools/release.sh`'s dry run previews
the same notes before anything is tagged.

**Every build of the site is made by one action of its own commit's tree**,
`.github/actions/web-browser-check`: it takes the build's name (`release-tag`) and its `channel`,
builds the page, plays it in the runner's Chrome and leaves it in `build/web`. A tag of the game in
Godot carries an action of that name that exports that game, so the deploy's steps build either, and
**going back to an earlier release is one line in `tools/root-release.txt`**. The page of the game in
Rust is told its version, commit and channel by one step, the build step of
`.github/actions/new-page` (`NAPPY_BUILD`, `NAPPY_COMMIT`, `NAPPY_CHANNEL`).

**The release candidate is a second build online beside the release, at
`https://nappy.josuakrause.com/rc/`** (inbox #1777 in tiny-newt, inbox #1781 in tiny-newt), so
a new feature can be played online before it is a release, and **it is always `main`, never a
tag** (inbox #1811 in speckled-elk): every push to `main` rebuilds it, and no candidate tag is cut.
The `vX.Y.Z-rc.N` tags cut before stay where they are; every reader of tags reads them through
`tools/lib_release_tags.py`, so none is taken for a release. **Pages keeps nothing between
deploys, so every deploy publishes the whole site**: the root's release and the old game, each built
from its own tag's commit, and `main` under `rc/`, laid out by `tools/assemble-site.py`. A tag's build
is cached by tag and commit, the old game's under a key of its own since its channel is another, so
each is built once and reused at every push (the filer's proposal, sunny-hawk; the plainer alternative
is rebuilding it each time). **The release the root served before this one stays built**: a workflow of its own,
`.github/workflows/keep-release-before.yml`, reads it from the cache at every push to `main`, and
builds it where it is gone, as `tools/root-release.txt`'s history names it, so that no deploy waits
for it, since GitHub drops a cache nothing has read for 7 days, and sooner while the repository's 10 GB are
full, and a going back should not wait for a build. A site no push has published for some days may have
lost its caches, and the next deploy builds them anew. `tools/release-tags.py site` names the tags: the release, the one before it and the old game's
with their commits, and `main` by `git describe` against the newest release reachable from it
(`v0.29.3-27-gab12cd3`), the version its build names itself by. The root page forwards `?rc=1` to
`rc/`, and `rc/next/` forwards to `rc/`, each with the query kept.

**The candidate counts nothing** (inbox #1777 in tiny-newt) and keeps a save of its own, since the
root and `/rc/` share one origin (the filer's proposal, lilac-alpaca; `docs/MECHANICS.md`, "Saving
and resuming"): it is built with the channel `rc`, which the game reads. **The old game at `/old/` is
built with that channel too** (the orchestrator's pick): it keeps the candidate's save, the
file the game in Godot names `save-rc`, apart from the file `save` that a release of that game keeps at
the root, in another format, and it counts nothing. The game in Rust keeps its runs elsewhere in the browser and
only reads the old game's files.

**A build of `main` that fails never holds the root back**: on a push that moved the root
(`tools/release-tags.py site`'s `root_moved=`, read against the commit Pages was last successfully
deployed from, not the push's first parent, since a push whose deploy failed or was replaced
published nothing), the root is published without it, `rc/` forwarding to the root, and the
`assemble` job's summary says so, though the run shows `main`'s job red; on any other push the root
is the one already live, so nothing new is published and the last build of `main` that worked stays
at `/rc/`. **The old game holds nothing back**: where its tag is missing or its build fails, the site
is published without `/old/` and the summary says so.

**Publishing is a separate, deliberate act, and it needs its own go-ahead from the player in the
current session**; the standing merge permission is not release permission. **Moving the root
counts as publishing** (the builder's proposal, sunny-hawk): a pull request that changes
`tools/root-release.txt` changes what every visitor of the site plays, so it waits for the
player's word as a release does, and the player keeps the release from before the refactor at the
root for now, as the comparison to the candidate (inbox #1811 in speckled-elk). **Merging to `main`
needs none for `/rc/`**: the candidate counts nothing and plays at an address linked from nowhere,
so each merged work item reaches it by itself, and the release is cut only when the player judges
the candidate a good point and says so. No version target gates work: nothing waits for a release
number (inbox #1869 in misty-chipmunk). Completed work may be pushed without asking, since `/rc/`
is the only thing a push to `main` changes.

**Cut a release with `tools/release.sh <major|minor|patch>`**, which reads the latest release tag
(`tools/release-tags.py latest`, never a candidate) and prints what it would do, with the release
the root serves. A new tag reaches the root only once a pull request names it in
`tools/root-release.txt`. It acts only when given a second literal `push` argument, and it
refuses a dirty tree, any branch but `main`, a `main` that is not level with `origin/main`, a
commit that already carries the newest release tag, a machine with no `gh` or `uv`, and a run of
`tools/release-notes.py` that fails, since the tag's deploy makes the same notes — every refusal fires
in the dry run too, so the dry run tells the truth about whether the real thing would work. **It
tags nothing until it has read the `test` check on `main`'s commit as green.** That check is CI's
last job (it needs every other job: classify, gates, hooks, `cost-table`, rust, page, game, plan, shards and costs), so it reads `none` for
the first minutes after a merge and the `push` form waits, polling every 20 seconds. A read that
fails is retried with `gh`'s own error printed, never taken as a pass; a failed check refuses, and
so does a check still not green after 30 minutes, a bound that exists so an unattended run cannot
hang forever and that a normal run never reaches. Ctrl-C while it waits is safe, since nothing is
tagged yet. Semver, and **`major` is reserved for a change that breaks or fundamentally alters the
game**. An agent's own `push` run goes through
`uv run python tools/agent-identity.py run claude-coder -- tools/release.sh <part> push` (Codex the
same as `codex-coder`) — "Who a commit and a pull request are from" is why, and
`.claude/hooks/github-write-guard.sh` denies the bare form. The player's own run at their own
terminal is unwrapped either way (`tools/lib_agent_role.sh`'s `agent_run` only wraps when
`NAPPY_AGENT_ROLE` is set); the player's own go-ahead above is what release still needs regardless
of who types the command.

**A fix on `main` is a fix at `/rc/` once its deploy has published, and not a fix at the root**,
and that is the sentence to keep in mind before telling anybody the page is well. The root serves
the release `tools/root-release.txt` names, so `tools/release-tags.py root` says what is there,
and a commit is at the root only when that release carries it.
The record of why is `tools/decisions.sh M73`.

**A browser fetches a new release whole.** The export of the game in Godot publishes `index.js`,
`index.wasm` and `index.pck` under a directory named for the build, because GitHub Pages sends
`Cache-Control: max-age=600` on everything with no header surface to change it, and under fixed
names each file's ten minutes would run independently, pairing a fresh `index.html` with the
previous release's `index.pck` (`tools/decisions.sh M80`). So a report of a stale build is worth
believing rather than explaining away.

**The page of the new game does the same file by file**: every file but its `index.html` has a name that carries what
is in it (`tools/page-files.py`), so what a build did not change is not fetched again. Its `index.html` asks the server
for itself past the browser's ten minutes at each start, and where a newer one is there it takes its place while the game
is still loading. A page that was open over a deploy says that there is a newer version, once it is looked at again
or was refused a file, since the site keeps the files of one build alone.
