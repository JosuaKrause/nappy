# What a release of the new game needs

**A list to go by once the player calls the release, as of 2026-12-29.** It asks nothing.

**Nothing that the release at the front address has is missing in the new game.** It has everything v0.29.2 has, and what was built in the ten weeks after it.

How the two were compared: the events, their numbers and the texts of the old game's last state are in the new one and held to it by tests, and the pictures are made from the same files; how they look on the screen was laid side by side at two moments only; fourteen days of two cities and the escape are the same step by step, with her put where the old game had her and nothing able to end the fourteen days (the record sandy-bunny-plaid-heron); v0.29.2's list of events and its texts were looked up in the new game, and all are there but the guard's post at the mouth of an alley, where a wall stands now (the record lilac-raven), and three sentences that were put into other words; and the title, the first seconds and the pause of the three published addresses were looked at beside each other in Chrome, at a desktop's size, the title also on an upright phone's. The controls to choose from, the hard mode and the way an upright phone is drawn are the same.

## What a player at the front address would meet worse, or not yet right

| What they would see | How it is known | Where it is taken up |
|---|---|---|
| **A run they are in the middle of is gone, and a new one begins** | By design, and tried in Chrome: v0.29.2 keeps its runs in an older form, whose cities the new game does not make (#3081). The old run stays in the browser and is there again if the address goes back | Nowhere: it stays so. The player was told on 2026-12-28 |
| **Cars almost never hit her, and she can walk over one that stands** | The player's words: "I almost cannot get hit by a car 1) the car gets pushed by me. [...] 2) it brakes too fast so it always is already stopped even if I come into the street from the side 3) I can walk over cars which also shouldn't happen" (inbox #3083 in freckled-marmot). Not from the move: `/old/` does it too. Measured at the crosswalks of one junction on 2026-12-22, when a car learned to stop for her sooner, strikes fell from 395 to 52 of 13,152 tries (the record plush-lark). How v0.29.2 does was not measured | velvet-koala (cars brake late enough to hit her) and speckled-wombat (no car ever overlaps her), behind golden-pelican (vehicles and streets at real size) |
| **Day 1 can send a newcomer the wrong way** | The player's words, the first passed on from a playtester: "the direct path to the shown park needs to be hard blocked off" (inbox #3053 in mossy-elk), and "in the tutorial right now the turn bubble doesn't show up on time" (inbox #3062 in amber-hedgehog). `/old/` does it too; v0.29.2 has neither the view of the park nor the bubbles | teal-badger (the tutorial's direct way to the shown park is blocked) and round-newt (the turn bubble comes as she crosses) |

**In `/old/` too:** a patrol car that creeps up to her at the curb can end the day without touching her (calm-hedgehog; seen on staged streets, not looked for in a real city yet). And small: somebody or something is gone, or jumps, before her eyes (tawny-tapir); a truck of day 13's column turns on the spot and vanishes (misty-gecko); the amber mark over a hooting car promises more than it costs (coral-ferret); day 12's police leave a gap in their tape open (lilac-osprey); on 5 of 3,460 last nights the way out over the bridge has no planned way, the one through the tunnel always has (lilac-osprey). None of the small ones keeps anybody from playing on. Whether v0.29.2 has any of these as well was not looked into.

**In the new game alone, and small:** at the edge of the screen two of the warnings are the new white signs and the rest still the game's own pictures, dark on dark (leafy-chipmunk).

**In the new game alone, by design:** it fetches a day's new pictures before that day, where the old game has all of them once it has started. Who loses the line in the middle of a run waits up to 20 s before the next day and then walks it with pictures missing, until they come (#3079). It was tried with files held back in Chrome, not on a phone that loses its line.

**The old game has no sound either**, in any version.

## What the release itself needs

1. **The player's word**, and with it whether the release is a minor one, which would be v0.30.0, or another.
2. **One pull request that names the release** in `tools/root-release.txt`. It also sets right the words that say v0.29.2 is kept: that file's comment and `releasing.md` of the skill **committing**.
3. **A look at the page right after**, by us: the version in the title's corner, a day begun, and **the counts**. The new page has never sent a count to the real counter, only to a stand-in, which got the names the old page sends (#3067). GoatCounter has to show the visit, `nappy-run-fresh` and `nappy-day-1-began`. The names that begin with `nappy-fault-` are new: they say that the game stopped on somebody, and are looked at on each of the first days.

**What is ready:** the release's list of changes, which fits what GitHub takes for one (#3102), the page's head (its title, description, picture for a pasted link and icon), the version in the corner, the counter, and no developer's option without `?debug=1`. The page was built as a release and played here, by the two scripts that check every published page (#3065). GitHub builds it as a release for the first time at the release.

**The way back** is one line in `tools/root-release.txt`: v0.29.2 is at the address again after the tests and the deploy, an hour to an hour and a half by the times of late December. The new game never writes into the old one's files, so the old runs go on, and the new runs wait in the browser for the next time. **It was never done for the front address**; for `/rc/` it was tried on a copy of the site here, and held (#3065).

A run at `/rc/` does not come along to the front address: the two keep apart.

## What nobody has tried

Nothing speaks against any of these; nobody has looked. The first four are the player's to try and are laid out for them in the review item sandy-bunny (`docs/review/2026-12-25-sandy-bunny.md`).

- **The new game as it is now on a real phone.** The last figures are of 2026-12-27, day 5 with people and cars but no events: she could walk after 2.1 s, and it drew 82 pictures a second (the record sandy-bunny-sandy-otter). Since then the events, the escape and more pictures to load came in. Wanted: day 1 and a late day played at `/rc/`, and "Save the figures" pressed on the title or in the pause. The file has the start, the pictures a second, how long a step takes, and so how much room is left for more, which the plan promised to tell.
- **The escape and the ends, played by hand**, and one run played from day 1 to its end. Scripts have walked them; no person is known to have.
- **Safari, on a Mac or an iPhone.** Every check runs in Chrome.
- **The two games from nothing** on the phone, one after the other, each in a private tab of its own, and how much memory the page takes there.
- Firefox, a slow line to the real address, and an older browser: the page is built for Safari 16 and later (the plan of the move, `docs/todo/2026-12-29-leafy-quail/plan.md`, section 10). One that cannot run it should read "The game did not load: tap to try again."
- **A start that hangs.** One start of about twenty took 24.5 s on 2026-12-26 (the record sandy-bunny-cozy-newt), and one of 25 hung on 2026-12-28. Neither was explained, and 165 starts made to find it did not show it again (the last two counts are the orchestrating session's).

**Done when** the player has said "release", the front address plays the new game, and the counts have been seen to arrive.
