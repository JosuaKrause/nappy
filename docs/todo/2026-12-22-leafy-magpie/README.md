priority: now
after: 2026-12-21-plush-lark
after: 2026-12-22-speckled-wombat

# leafy-magpie — Cars drive through the crowd's people on crosswalks · filed 2026-12-22

**Nobody asked for this**: it is the assistant's finding, not the player's words, and the band `now` is the filer's proposal. Found by builders and reviewers of pull request #2597 (cars get past a crosswalk that always has people on it); its [first review](https://github.com/JosuaKrause/nappy/pull/2597#pullrequestreview-6460904287) named it.

**What happens:** a car of the crowd and a walker of the crowd do not look at each other. A walker crosses while cars drive over the crosswalk, and the two pass through each other. It happens on `main`; pull request #2597 shows more of it, since cars move where they stood.

**Measured** by `tests/probes/plush_lark_walkers_on_the_paint.gd`, which pull request #2597 brings. Its `whole` count, with her standing at the curb of the crosswalk nearest her door, for 60 s: the meetings of a walker and a driving car in which the walker's middle was inside the car's strike box, and not only an edge of the walker.

| | 4242, day 1 | 90210, day 5 | 31337, day 1 |
|---|---|---|---|
| `main` | 64 | 61 | 146 |
| pull request #2597 | 156 | 68 | 177 |

The probe also counts all meetings, those where only the edges overlap included: 125, 120 and 257 on `main`, and 297, 144 and 327 on pull request #2597, of which 19, 2 and 3 are at her own crosswalk, where `main` has none. In a little over half of all meetings the walker was on the car's lane first.

**Beside it:**
- The player's words about cars that stand at crosswalks are the ones a cure may not undo, direct quote: "cars indefinitely stay at crosswalks because there are always people" (inbox #2566 in fluffy-koala).
- speckled-wombat (no car ever overlaps her) is about her alone. No recorded word of the player's speaks of a car and a walker of the crowd. Their "if it's people or dogs it's fine. if it's a restaurant or car they should avoid" (inbox #905 in freckled-moose) answered whether walkers may walk through a figure of an event that stands still, which is another case.
- The record minty-quail-36 (the crowd yields to event figures) has cars and walkers give way to an event's figure, and nothing between a car of the crowd and a walker of it.

**Items.**
1. [each-looks-at-the-other.md](each-looks-at-the-other.md)

**The order:** after pull request #2597 (the entry plush-lark) and speckled-wombat, which both change how a car behaves at a crosswalk.
