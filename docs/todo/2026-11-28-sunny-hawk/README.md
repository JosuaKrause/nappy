priority: now
upnext: true

# sunny-hawk — The root serves the release from before the refactor, and /rc/ is main · filed 2026-11-28


**The ask** (speckled-elk #1811): "let's use the version before the refactor as the deployed default version for now (it is already properly tested and serves as comparison to the rc). the rc should just always be main. and not a specific tag or anything."

**Read as:** the root of the site serves v0.29.2, the newest release cut before the refactor's changes to the game reached a release, until the player moves it; `/rc/` is a build of `main`, rebuilt at every push to `main`, and no release-candidate tag is cut for it any more.

**What it replaces.** Release candidates as tags (lilac-alpaca, release candidates: new features online on their own address, uncounted), the root serving the newest release (`tools/release-tags.py site`), and the practice of cutting a new candidate after each merged item the player would notice (cozy-hedgehog #1798). The parts of lilac-alpaca the ask does not touch stay: `/rc/` counts nothing in GoatCounter, the root forwards `?rc=1` to `/rc/`, a failed `/rc/` build never holds the root back.

**Then** (speckled-elk #1811): "can we point to v0.29.2 without removing v0.29.3? otherwise let's just remove that tag". **Read as:** the root is pointed at v0.29.2 and the v0.29.3 tag stays; removing the tag is the fallback only if pointing proves impossible.

**Items.** `root-and-main.md`.

**Proposed, not asked for:** the band `now` with `upnext: true`, since the deploy is the project's tooling (inbox #1305 in grassy-trout); a checked-in file naming the root's release, so "for now" is a one-line change when the player moves it.
