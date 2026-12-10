# Her thoughts read as thoughts

**What the player gets.** Every line of her thought reads as something she thinks to herself, not as a sentence said to somebody (inbox #2079 in dappled-otter: "the thoughts don't read as thoughts. they read like a conversation. use "Hmm, I should cross the street" for example."), and says what the thing does in plain words, never its timing (inbox #2080 in dappled-otter: ""loud in bursts" nobody would ever talk like this. also bursts don't matter. say things like "that guy is yelling. I should cross the street" stuff like that.").

**What a line is, for every line in the `Texts` "her thought" section (`src/ui/texts.gd`) and every line `HintWords` builds from it.**
1. **First person singular, to herself.** "I should cross the street", "I'd better turn back"; no "let's", no "we", nothing that addresses the baby or a listener. Today's lines ("That's loud. Let's keep our distance.", "The way is blocked. Let's go back.") say "let's" and read as a conversation.
2. **It may open the way a thought does** ("Hmm, ..."), where she weighs something; it is not stamped on every line (the filer's pick, open to overturn).
3. **It names the thing and what it does, in plain words**: "that guy is yelling", "that dog is barking", "the leaf blower is roaring"; the verb is what the thing does, not a measure of its sound ("That's loud." says a case and names nothing, "Loud in bursts." names a pattern).
4. **Never its timing or pattern**: no "in bursts", "every few seconds", "intervals", "when it stops". A thing that beats or paces is named by what it does ("that guy is yelling"), and what she should do is the decision, not a timing instruction.
5. **It ends in what she will do or is thinking of doing**, short enough to read in the time a cloud stays up.

**Builds on, and does not replace,** leafy-goose's "Her words name what she sees": its drafts are in the voice rule 1 replaces ("let's") and one of them keeps a timing ("Loud in bursts. Let's pass when it's quiet."); that item's builder writes to this rule, and this item is the check afterwards. It also replaces the plan draft "Loud in bursts. Let's pass between them." (`THOUGHT_BETWEEN`, `docs/EVENTS.md`'s "What each thought teaches" table).

**What to build.** Rewrite every line still outside the rule, in `Texts`, and the Words column of `docs/EVENTS.md`'s "What each thought teaches"; a test in `tests/test_texts_catalogue.gd` (or the suite that holds `HintWords`) that no thought line holds a timing word (`burst`, `interval`, `every` followed by seconds, `pulse`) or "let's" or "we", written under the writing-tests skill; the review items that quote an old line (`docs/review/2026-12-06-sunny-tapir.md`, `docs/review/2026-12-08-feathery-sparrow.md`) are reported to the orchestrator.

**Judged by the player by reading**, with the sheet olive-yak's "Pictures" item lays: each cloud with its line beneath it; the question a run answers is whether each line reads as her own thought.
