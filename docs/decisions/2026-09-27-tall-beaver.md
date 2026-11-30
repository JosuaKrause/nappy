# tall-beaver — Release notes sort each PR by the [game] or [tooling] prefix of its title · 2026-11-30

The player asked for each pull request to name its category explicitly, as `[category]`, instead of
the release notes guessing from the paths a commit touched (coral-toad 2), and chose a prefix over a
label because a label never reaches the squashed commit (inbox #1241 in gentle-owl).

**Built.** `tools/release-notes.py` reads a subject starting `[game]` or `[tooling]` (any case), files
the bullet under Game or Tooling and docs, and drops the bracket. **committing** says a PR's title
starts with it. Tests in `tools/test_release_notes.py` build a throwaway git history and fail without
the change: a `[tooling]` title on `src/` paths and a `[game]` title on docs paths land in the
section the prefix names.

**Picks, open to the player's overturn** (the builder's, inbox #1831): the names `game` and `tooling`
match today's two sections; a title with no prefix keeps the path rule, so a tag whose commits carry no
prefix sorts as it did (the six `[tooling]` titles already in v0.29.3, #1475, #1469, #1463, #1458,
#1457 and #1430, now drop their bracket, and #1463 moves from Game to Tooling and docs);
the bracket must be followed by a space, so `[game]x`, `[game]: a` and a bare `[game]` are not
categories; what `[game]` and `[tooling]` each cover (the first a change the player can meet in the
build, the second everything else) is the builder's too; an unknown bracket such as `[wip]` is not a category and stays in the bullet; no
check rejects a missing prefix, in CI or at PR opening. **Rejected for now:** a rejecting check, which
the player did not ask for and which would turn a missing prefix into a red PR before the convention
has been used once.
