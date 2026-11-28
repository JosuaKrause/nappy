priority: now

# woolly-owl — The turn-back bubble waits until she is really going the wrong way · filed 2026-11-28

**The ask** (speckled-elk #1811): "the blockade though bubble shows up way too early which is very confusing since it basically tells the player they are going the wrong way even though they are still on the correct path."

**What it changes.** The turn-back hint (grassy-beaver, the thought bubbles: all eight built): it fires when she nears a seal or closure that leaves no sidewalk on along her heading (`CityMap.is_barred_at()`), so on day 1's route it fires while she is still walking the right way.

**Read as:** the turn-back bubble never shows while she is on the correct path; it shows only once she is really going the wrong way, toward a barrier that leaves her no way on.

**Proposed, not asked for:** the band `now` is the default for a note from playing (**playtest-feedback**), not the player's word.

**Items.** `only-when-wrong.md`.
