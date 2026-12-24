priority: now
after: 2026-12-21-plush-lark

# leafy-magpie — Cars drive through the crowd's people on crosswalks · filed 2026-12-22

**The player's words** (the playtest file is `docs/playtests/2026-12-23-calm-gecko.md`), direct quotes, in the order said:

- Of ten seconds of traffic with the cars at real size: "Ten seconds of traffic -- a lot of pedestrians get run over. need to recheck the crossing of the streets. what's the plan for a fix" (inbox #2752 in calm-gecko).
- Told that the bigger cars make it about one and a half times as bad, and asked whether they wait for the cure: "the cars are not the problem they can go in", and right after: "the movement logic and crossing wait logic and pedestrian logic needs updating. has nothing to do with the graphics" (inbox #2752 in calm-gecko).
- Of the clips of the cure: "cool" (inbox #2752 in calm-gecko).

**Read as** (the assistant's reading, not the player's words):
- People of the crowd are no longer driven through. The cure is in how people and cars move and wait at a crossing, and the cars at real size go in without waiting for it.
- The cure as the clips show it is right: people look before they step onto any road and wait at the curb otherwise; without a light whoever is on foot goes first, and a car that can brake calmly stops; a car that has stood for 4 seconds gets its turn. The question under the clips asked whether it looks right and whether 4 seconds is about right, and "cool" is taken as yes to both.

It was first found by builders and reviewers of pull request #2597 (cars get past a crosswalk that always has people on it); its [first review](https://github.com/JosuaKrause/nappy/pull/2597#pullrequestreview-6460904287) named it. The band `now` is the filer's proposal.

**The cure is being built.**

**What happens:** a car of the crowd and a walker of the crowd do not look at each other. A walker crosses while cars drive over the crosswalk, and the two pass through each other. It happens on `main`; pull request #2597 shows more of it, since cars move where they stood.

**Measured** by `tests/probes/plush_lark_walkers_on_the_paint.gd`, which pull request #2597 brings. Its `whole` count, with her standing at the curb of the crosswalk nearest her door, for 60 s: the meetings of a walker and a driving car in which the walker's middle was inside the car's strike box, and not only an edge of the walker.

| | 4242, day 1 | 90210, day 5 | 31337, day 1 |
|---|---|---|---|
| `main` | 64 | 61 | 146 |
| pull request #2597 | 156 | 68 | 177 |

The probe also counts all meetings, those where only the edges overlap included: 125, 120 and 257 on `main`, and 297, 144 and 327 on pull request #2597, of which 19, 2 and 3 are at her own crosswalk, where `main` has none. In a little over half of all meetings the walker was on the car's lane first.

**Beside it:**
- The player's words about cars that stand at crosswalks are the ones a cure may not undo, direct quote: "cars indefinitely stay at crosswalks because there are always people" (inbox #2566 in fluffy-koala).
- speckled-wombat (no car ever overlaps her) is about her alone. It says nothing of a car and a walker of the crowd, which their words above do. Their "if it's people or dogs it's fine. if it's a restaurant or car they should avoid" (inbox #905 in freckled-moose) answered whether walkers may walk through a figure of an event that stands still, which is another case.
- The record minty-quail-36 (the crowd yields to event figures) has cars and walkers give way to an event's figure, and nothing between a car of the crowd and a walker of it.

**Items.**
1. [each-looks-at-the-other.md](each-looks-at-the-other.md)

**The order:** right after the crowd's cars at real size (pull request #2713), on which the cure is built. The player was told that the cure comes right after those cars, and they did not object; not waiting for speckled-wombat is the orchestrating session's pick, open to the player's overturn.
