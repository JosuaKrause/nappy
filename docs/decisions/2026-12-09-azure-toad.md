# azure-toad — Her thoughts read as thoughts: first person, naming what the thing does · 2026-12-10

## The player's words

- The thoughts read like a conversation, "Hmm, I should cross the street" for example (inbox #2079 in dappled-otter); "loud in bursts" is something nobody would say, bursts do not matter, and the line wanted is of the kind "that guy is yelling. I should cross the street" (inbox #2080 in dappled-otter).

## What the pull request of leafy-goose's her-words item built for it

The entry asked for a rule on every line and the work after it, and the same pull request built both, so the entry is closed here and its folder is gone:

- **Every line is rewritten in her voice** in `Texts` (first person singular, to herself, no "let's" or "we"), and so is the Words column of `docs/EVENTS.md`'s "What each thought teaches". The older example of inbox #2073 in striped-hare ("let's") lost to the later words, as the entry read it.
- **The test the entry asked for** lives in `tests/test_hint_words.gd` (the suite that holds `HintWords`): no line `HintWords.every_line()` lists holds "let's", "we", "us", "you", or a word of timing or pattern, matched as whole words.
- **A line names the thing and what it does**: "That guy is yelling. I'll cross the street." The man shouting's line is the player's own example.
- **The *between* case is gone**, the decision the entry left open: its only lesson was a timed pass, which the player's words take away ("bursts don't matter"), and a pass between bursts cost about eight times what walking past does on the meter when run (the review of the pull request measured +65 running against +8 walking past his field). The man shouting is told by the plain cases (*cross* where a walk past him on the far sidewalk leaves her meter no higher than it began, the pass's net, *keep away* otherwise: on day 1 *cross* on 236 of the 420 walks that meet him walking the line and 234 of 421 walking his far side, *keep away* on the rest; the leafy-goose record has the measure and the other rows it moves), and the loudspeaker mast and the basement steam are *keep away*. `ThoughtSpec.timed()`, `SeenCase.BETWEEN`, `THOUGHT_BETWEEN` and the two `EventInstance` questions only the timed case read are removed.
- **The review items that quoted an old line** are updated to the new lines.

## What is left, and where

Whether each line reads as her own thought is the player's to judge by reading the sheet (`docs/evidence/leafy-goose-her-words-sheet-2026-12-10`); the review item `docs/review/2026-12-08-olive-yak-cozy-marmot.md`, which already asks the player to judge the sheet, asks it. Nothing else of the entry stands.

## The readings, open to the player's overturn

The filer's: that a line is not stamped with "Hmm," (only the chalk mark's opens with it), that a thing is named in the line by what it does and not by a measure of its sound, and that a line fits the HUD's one line, so a thing's name and sound are short.
