# Before the front address

**What the player gets:** https://nappy.josuakrause.com/ plays the new game. Until they say so it plays the old game's release v0.29.2, of October.

**Nothing that game has is missing in the new one.** The new game has everything v0.29.2 has, and what was built in the ten weeks after it. **What is left is one thing to decide, one thing to mend for the release itself, and what nobody has tried yet.** All of it as of 2026-12-29.

How the two were compared: every event, number, text and picture of the old game's last state is in the new one and held to it by tests; fourteen days of two cities and the escape are the same step by step (the record sandy-bunny-plaid-heron); v0.29.2's list of events and its texts were looked up in the new game, and all are there but the guard's post at the mouth of an alley, where a wall stands now (the record lilac-raven), and three sentences that were put into other words; and the title, the first seconds and the pause of the three published addresses were looked at beside each other in Chrome, at a desktop's size, the title also on an upright phone's. The controls to choose from, the hard mode and the way an upright phone is drawn are the same.

## What a player at the front address would meet worse

| What they would see | How it is known | Does it hold the release up? |
|---|---|---|
| **A run they are in the middle of is gone, and a new one begins** | By design, and tried in Chrome: v0.29.2 keeps its runs in an older form, whose cities the new game does not make (#3081). The old run stays in the browser and is there again if the address goes back | No. The player was told on 2026-12-28 |
| **Cars almost never hit her** | The player's own word: "One big right now I almost cannot get hit by a car" (inbox #3083 in freckled-marmot). Not from the move: `/old/` does it too. Measured on 2026-12-22, when a car learned to stop for her sooner, strikes fell from 395 to 52 of 13,152 tries (the record plush-lark). How often v0.29.2 strikes was not measured | **The player's to say.** It is velvet-koala (cars brake late enough to hit her), which waits for two other works by the queue's order, so a release now goes out without it |

**Small, and in `/old/` too:** somebody or something is gone, or jumps, before her eyes (tawny-tapir); day 12's police leave a gap in their tape open (lilac-osprey); on 5 of 3,460 last nights the way out over the bridge has no planned way, the one through the tunnel always has (lilac-osprey). None keeps anybody from playing on. Whether v0.29.2 has them as well was not looked into.

**In the new game alone, and small:** the Esc key does nothing while day 1's opening shot runs (downy-walrus); a strip of something can be missing as that shot opens (downy-walrus); at the edge of the screen two of the warnings are the new white signs and the rest still the game's own pictures, dark on dark (leafy-chipmunk, whose drawings wait for the player's answer).

**The old game has no sound either**, in any version.

## What the release itself needs

1. **The player's word**, and with it whether the release is a minor one, which would be v0.30.0, or another. Our proposal is the minor one.
2. **Its list of changes has to get shorter.** The list that goes out with a tag is made by `tools/release-notes.py`. For v0.30.0 it has 159,474 characters today, and GitHub takes 125,000 at most, so publishing it would fail; as a patch, v0.29.4, it has 78,348 and fits. (The counts are the script's on `main`; the limit is GitHub's own and was not tried here.) The page would still go out, since it needs only the tag, but the release would have no page at GitHub. Proposed: the notes keep the game's part and give the tools' part as a number with the compare link. Mended before the tag.
3. **One pull request that names the release** in `tools/root-release.txt`. It also sets right the words that say v0.29.2 is kept: that file's comment and `releasing.md` of the skill **committing**.
4. **A look at the page right after**, by us: the version in the title's corner, a day begun, and **the counts**. The new page has never sent a count to the real counter, only to a stand-in, which got the names the old page sends (#3067). GoatCounter has to show the visit, `nappy-run-fresh` and `nappy-day-1-began`. The names that begin with `nappy-fault-` are new: they say that the game stopped on somebody, and are looked at on each of the first days.

**What is ready:** the page's head (its title, description, picture for a pasted link and icon), the version in the corner, the counter, and no developer's option without `?debug=1`. The page was built as a release and played here, by the two scripts that check every published page (#3065). GitHub builds it as a release for the first time at the release.

**The way back** is one line in `tools/root-release.txt`: v0.29.2 is at the address again after the tests and the deploy, an hour to an hour and a half by the times of late December. The new game never writes into the old one's files, so the old runs go on, and the new runs wait in the browser for the next time. **It was never done for the front address**; for `/rc/` it was tried on a copy of the site here, and held (#3065).

A run at `/rc/` does not come along to the front address: the two keep apart.

## What nobody has tried

Nothing speaks against any of these; nobody has looked. The first four are the player's to try and are laid out for them in the review item sandy-bunny (`docs/review/2026-12-25-sandy-bunny.md`).

- **The new game as it is now on a real phone.** The last figures are of 2026-12-27, day 5 with people and cars but no events: she could walk after 2.1 s, and it drew 82 pictures a second (the record sandy-bunny-sandy-otter). Since then the events, the escape and more pictures to load came in. Wanted: day 1 and a late day played at `/rc/`, and "Save the figures" pressed on the title or in the pause. The file has the start, the pictures a second, how long a step takes, and so how much room is left for more, which the plan promised to tell.
- **The escape and the ends, played by hand**, and one run played from day 1 to its end. Scripts have walked them; no person is known to have.
- **Safari, on a Mac or an iPhone.** Every check runs in Chrome.
- **The two games one after the other in a private tab** on the phone, and how much memory the page takes there.
- Firefox, and a slow line to the real address.
- **A start that hangs.** One start of about twenty took 24.5 s on 2026-12-26 (the record sandy-bunny-cozy-newt), and one of 25 hung on 2026-12-28. Neither was explained, and 165 starts made to find it did not show it again (the last two counts are the orchestrating session's).

## What does not wait for a release

It serves whoever builds the game, not whoever plays it: the flags the page does not know yet (`NOT_YET` in `tools/game_run.py`), the debug view inside the escape's building (velvet-panda), staged scenes to walk by hand (leafy-toad), a run and the trailer as a video (minty-moose), the rest of the comparison ([the-last-comparisons-with-the-old-game.md](the-last-comparisons-with-the-old-game.md)), and the old code going ([the-new-game-takes-the-old-ones-place.md](the-new-game-takes-the-old-ones-place.md)).

**Done when** the player has said "release", the front address plays the new game, and the counts have been seen to arrive.
