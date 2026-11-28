# The root serves a named release, and /rc/ is main at every push

The root of the site serves the release a checked-in file names, v0.29.2 for now (the v0.29.3 tag stays where it is), and `/rc/` serves an export of `main`, rebuilt by the deploy on every push to `main` as well as on a release tag. No release-candidate tag is cut. Proposed, not asked for: `tools/release.sh rc` and the parts of `tools/lib_release_tags.py`, `tools/release-tags.py`, `tools/assemble-site.py` and `.github/workflows/deploy.yml` that exist only for candidate tags go or change, with their tests. A release still needs the player's go-ahead, and the root still forwards `?rc=1` to `/rc/`.

What must still hold: `/rc/` counts nothing in GoatCounter, by both of today's means (`tools/export-web.sh` drops `count.js` from the candidate's page, and `GoatCounterOutbox.may_ever_send()` refuses a build whose version names a candidate, which a build of `main` with no candidate tag must still be told apart by); a build of `/rc/` that fails never holds the root back; the deploy publishes the whole site each time, since Pages keeps nothing between deploys; v0.29.2's own commit is exported with what that commit can build with, which the builder checks first.

Whether the root and `/rc/` share one save in the browser (both are on one origin) is checked; if they do, proposed, not asked for: `/rc/` keeps a save of its own, since a v0.29.2 save read by `main` is a different game's run (jolly-lark, the opening shot on the first try, has the case that may have shown it).

Every document, skill and comment that says the root serves the newest release, or that a candidate is a tag, or that a merged item gets a new candidate (**committing**'s release section, `docs/` pages on releases), says what is true after the change, and the lilac-alpaca and cozy-hedgehog readings it replaces are recorded in this entry's record.

Proposed, not asked for, besides the two marked above: a cached artifact of the pinned release reused, so v0.29.2 is not rebuilt at every push to `main`; the plainer alternative is rebuilding it each time.
