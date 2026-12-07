# striped-llama — The thought bubbles never show while she already does what they ask · 2026-12-06

## The player's words

After playing the tutorial, the player said the use-the-crosswalk bubble should not show while she crosses on the crosswalk (inbox #2042 in dappled-hawk), gave the reason, that a bubble shown while the player does the right thing may tell them to correct the wrong way (inbox #2043 in dappled-hawk), and added that an obsolete bubble should go after about a second, not abruptly (inbox #2043 in dappled-hawk). The reason was read as holding for every thought bubble.

## Built, in one pull request

#2049 builds section 4 of the joint plan for the tutorial's thoughts (the plan in sunny-tapir's folder, made by two planners as the record curly-puffin says):

- Each hint's watcher answers whether she already does what its bubble asks (`HintWatcher.is_obsolete()`) and does not ask while that holds. The crosswalk bubble is obsolete on the stripes, on the sidewalk beyond them, and on the road with stripes within 4 tiles along her facing; cross-the-street on the junction's corner square, the road or the stripes, and when she steps toward the carriageway; turn-back once she walks away from the barrier; the wrong-way bubble once she walks the arrow's way or is beside the park.
- `is_over()` means only that the bubble's arrow is untrue: the arrow comes off that tick and the bubble becomes obsolete; an arrow she is following stays to the end.
- `HintWatch` gives an obsolete bubble 1.0 s, given back if she stops doing it before the fade begins; every bubble fades over its last 0.4 s, and her words on the HUD fade with it (`EventBus.thought_leaving`). The run log names each `obsolete after N s`.
- `docs/EVENTS.md`, `docs/TELEMETRY.md` and the cues skill lose the sentences the player's words overturn: that cross-the-street's bubble stays up on the stripes and the road while its arrow is true, and that a bubble whose arrow stops being true comes down at once.

## Measured

On the probe walk of the plan (days 1 and 2, seeds 4400, 5152 and 71717, a straight cell-to-cell walk that touches more road than a player does), the use-the-crosswalk bubble went up on four of six walks before the change and on none after. Cross-the-street still goes up where it did, since its trigger is the next build's (sunny-tapir); on the stripes it now becomes obsolete and goes a second later.

## Picks open to the player's overturn

- The plan's picks: the obsolete second of 1.0 s, won back until the fade begins; the 0.4 s fade on every bubble; an untrue arrow off at once while a followed one stays; no obsolescence in this build for the thoughts the plan's later builds give a test (the way to the park, walk-wide) or that ask no move (the chalk mark, the hut).
- The builder's reading: cross-the-street is also obsolete on the junction box's corner square, which the filed item and the overturned sentence name and the plan's section 4.2 does not.

## Rejected or not built

- Taking every arrow off at once when the bubble becomes obsolete (the Opus planner's first plan): it swaps the wrong-way words while she obeys them.
- Keeping the chalk-mark and hut thoughts down while she already heads there (the filed item's first wording): they name a thing and ask no move, so nothing she does makes them wrong. The way-to-the-park thought gets its own test in a later build of the plan (sunny-tapir).
