# sunny-hawk — The root serves a named release, and /rc/ is main at every push · 2026-11-28

The player asked for the release from before the refactor to be the site's default, since it is
already properly tested and serves as comparison to the candidate, and for the candidate always to
be `main`, not a specific tag (inbox #1811 in speckled-elk, statement 1), and then asked whether the
root could point at v0.29.2 without removing v0.29.3, with removing that tag as the fallback
(statement 7). Pointing works, so no tag was removed.

**What was built.**

- **The root is a named release.** `tools/root-release.txt` names the release the root serves,
  `v0.29.2` (2026-10-19), the newest release cut before the refactor reached a release; `v0.29.3`
  stays where it is. `tools/release-tags.py root` reads the file and refuses a line that is no
  `vX.Y.Z` or a tag that does not exist; a release reaches the root only when a pull request moves
  the file.
- **`/rc/` is `main` at every push.** `.github/workflows/deploy.yml` fires on a push to `main` as
  well as on a release tag. On `main` it waits for the commit's `test`, asks `tools/release-tags.py
  site` for the root's release, the commit its tag points at and the name of `main`'s build
  (`git describe` against the newest release reachable from it, never a candidate:
  `v0.29.3-27-g2f6acc5` on this branch), exports the root's release from its own commit with that
  commit's own `web-browser-check` recipe, exports `main` with `CHANNEL=rc`, and publishes both. A
  release tag's run publishes only its GitHub Release, in a concurrency group of its own so that a
  push to `main` can never replace it while it waits.
- **The marker the game reads.** With no candidate tag, the build of `main` is told apart by
  `application/config/channel`, which `tools/export-web.sh` bakes from `CHANNEL` (`release` by
  default, `rc` for `/rc/`, anything else refused before any work) beside the version and the
  commit; `project.godot` carries the placeholder `release`. `BuildInfo.exported_channel()` reads
  it and `BuildInfo.is_the_release_candidate()` answers, and both of lilac-alpaca's refusals rest
  on it: the export takes `count.js` off the page for `rc`, and `GoatCounterOutbox.may_ever_send()`
  takes the channel (through `GoatCounterPlatform.build_channel()`) where it took the version.
  `export-web.sh` no longer asks `tools/release-tags.py kind`, so it no longer needs `uv`.
- **The save.** The root and `/rc/` are one origin, so Godot's web `user://` (the IndexedDB
  database `/userfs`, which `tools/web-template/browser-check.mjs` opens) is one store for both.
  v0.29.2 writes `user://save.json`; `GameSave.player_path()` now takes the channel and gives `rc`
  `user://save-rc.json`, the file the candidate tags already used, so `/rc/` keeps the day a player
  reached on the last candidate and never reads the root's. jolly-lark's agent (the opening shot
  on the first try) reached the same reading from the game's side, that the separate saves stand
  as long as the marker keeps `player_path()` choosing `save-rc.json`.
- **The root's export is cached** (the filer's proposal): `build-release` restores
  `site-release-<tag>-<commit>` and exports and browser-checks the release only on a miss, so an
  unchanged root is built once rather than at every push.
- **A failed build of `main` never holds the root back**: `assemble` runs whenever the root's
  release is ready and lays it out alone, `rc/` forwarding to the root, when `build-main` did not
  succeed, said in the job's summary (`tools/assemble-site.py --main-build`). A red `test` on the
  pushed commit publishes nothing, and the live site stays as it was.
- **What went.** `tools/release.sh rc`; `tools/release-tags.py next --rc`, `kind`, `site --pushed`
  and `site --as-if`; `lib_release_tags.next_candidate()`, `published_candidate()` and the
  ancestor question; `assemble-site.py --pushed` and its refusal on a candidate's deploy;
  `release-notes.py`'s notes for a candidate's tag; the prerelease flag on a GitHub Release.
  Candidate tags are still read, so an old `vX.Y.Z-rc.N` is never taken for a release, never a
  previous tag in the notes, and opens no `goatcounter.py --by-release` window.

**v0.29.2's own tree, checked before relying on it.** It has `.github/actions/web-browser-check`
with the `release-tag` input the deploy passes, `tools/web-template/pins.env` with the same Godot
4.7.2, Emscripten 4.0.20 and SCons 4.9.1 pins as `main`, `tools/build-web-template.sh`, and an
`export-web.sh` that predates the `uv` question, so it exports from its own commit with nothing
added. Its recipe pins older action versions (`actions/cache@v4`, `actions/setup-node@v4`,
`astral-sh/setup-uv@v6`); whether they still run on today's runners is known only from the first
deploy, which publishes nothing if that build fails.

**What it replaces.** From lilac-alpaca: release candidates as `vX.Y.Z-rc.N` tags cut by
`tools/release.sh rc`, which candidate a deploy serves (the newest above the release, a minor
release removing every one cut before it), a candidate's deploy publishing nothing when its own
build failed, the candidate's notes and prerelease, the root serving the newest release, and the
reading that cutting a candidate needs no go-ahead, now that a merge reaches `/rc/` by itself.
From cozy-hedgehog: the orchestrator cutting the next candidate after each merged item a player
would notice (inbox #1798 in cozy-hedgehog). What stays of lilac-alpaca: `/rc/` counts nothing by
both means, the root forwards `?rc=1` to `/rc/`, the whole site is published every deploy, a
failed candidate build never holds the root back, and the candidate's save of its own.

**Readings and proposals, open to the player.**

- **Moving the root counts as publishing** and waits for the player's go-ahead, as a release does
  (the builder's proposal): `tools/root-release.txt` changes what every visitor plays.
- **A failed build of `main` takes `/rc/` to a forward to the root** rather than leaving the last
  good `main` online, which Pages cannot keep between deploys without rebuilding it.
- **`main`'s version is `git describe`'s form against the newest release**, shown on its title
  screen, rather than a name such as `main-<hash>`; the plainer alternative names the branch.
- **The channel is a string with two values**, `release` and `rc`, rather than a yes-or-no
  setting, so the export's `CHANNEL` and the game's setting read the same.

**Rejected.** The channel folded into the version (`main-…` or an rc-shaped name), which would have
kept the game reading a marker out of a name meant for people; a `workflow_run` trigger on CI's
completion, where the existing wait on the commit's `test` already serves; publishing nothing on a
failed build of `main`, which would hold back a root the same push moved; rebuilding the root at
every push, the plainer alternative to the cache.

**Verified.** `tools/test_release_tags.py` (the grammar, the file's reader, `root` and `site` on a
throwaway repository: the pinned release over a newer one, `main` described past a release and
never past a candidate, the refusals), `tools/test_release_notes.py` (a candidate's tag refused as a
subject, a release after candidates keeping its notes), `tools/test_assemble_site.py` (the layout,
the forwards, a failed, cancelled or skipped build of `main` laying out the root alone),
`tools/test_cli_help.sh` (`export-web.sh` refusing an unknown `CHANNEL` before Godot, `release.sh rc`
refused), `tools/pycheck.sh`; `tests/test_build_info.gd`, `tests/test_save.gd` (the `rc` channel's
save is neither `user://save.json` nor the release channel's) and `tests/test_visit_counter.gd` (the
`rc` channel's page counts nothing). The deploy runs only on `main`, so its first run is the merge of
this change.
