priority: now
after: 2026-12-08-olive-yak

# leafy-goose — Text only voices her thoughts · filed 2026-12-09

**The player's words it serves** (inbox #2073 in striped-hare, one statement): text on screen shall not explain things such as "a glow means...", which is non-diegetic; text is to be used only as the verbalization of the thoughts, as in "oh, a dog, let's cross the street" and "this guy seems to be mumbling and yelling...."; and the text needs improvement. The playtest file is `docs/playtests/2026-12-09-striped-hare.md`.

**Read as** (the filer's, open to the player's overturn):
- The glow's line (`Texts.GLOW_LESSON`, "A glow means its noise is reaching her.", and `Texts.GLOW_LESSON_CROSS`, the same with "That's why we cross.", said by `HudLines` on the HUD's teaching line) is the example the player names. It goes; the glow itself, the rim round a thing that costs her, stays as a cue.
- Text in play is her thought put into words, in her voice, about the thing she sees, and it names the thing. Today's lines in `src/ui/texts.gd`'s "her thought" section are one sentence per case, the same for every thing of the case ("That's loud. Let's keep our distance."), which is the "needs improvement".
- Where the note does not say, it is not wider than a cue or a rule explained on screen: the control lessons, the day briefs, the chalk marks' words, the task line and the lost days' reasons are kept (the readings below, from the player's earlier words).

**Searched first.** The glow's line is the record `sunny-tapir-downy-magpie` (one line at a time, and the glow line says a glow is noise), with `sunny-tapir-feathery-panda`, `dotted-hare` (its cross half kept), `speckled-gecko` (the run log says when it is said) and `curly-trout` (a paused second is not a second shown). Her words on the HUD are `amber-yak-coral-panda`. The rule that every bubble teaches one true lesson is `olive-yak` and its entry. No earlier word of the player's asks for the glow's line by its sentence: it is the builders' answer to inbox #2041 in dappled-hawk (the tutorial must teach that a halo marks a source of noise and that noise is the reason to cross), which the new words now name as the wrong form.

**The items.**
- `the-glow-line-goes.md`: the glow's line and everything only it used.
- `her-words-name-what-she-sees.md`: each row says what she calls it; every thought line is rewritten as her own words about it.
- `text-is-her-thought-rule.md`: the rule is written in the cues skill and the events doc.

**Order, which runs first.** The entry waits for the whole of olive-yak (`after:`), the neighbor it is tied to. Finer: the glow line item waits only for olive-yak's step "Not that way only where that way is open" to have merged (a build on branch `game-not-that-way-open` touches `src/player/hints/`; the glow line item touches `src/ui/`, the bus and the log, so the wait is for the queue's order and not for a shared file). The words item runs after olive-yak's "Every row declares its thought", since both grow `ThoughtSpec` and the catalogue's rows and the declaration comes first; it also takes over the words part of olive-yak's "Pictures and words", now "Pictures". The rule item has no wait.

**Proposed, not asked for** (the filer's, with the plainer alternative):
- That a row declares the name she calls it (and the sound it makes) beside its thought, rather than a table of names in `HintWords` keyed by row id. The plainer alternative is that table; it keeps the events layer free of words but splits what a row says from the row.
- That the dog walker's line, and every line of a thing to avoid, names the noise ("barking", "yelling") so that the reason to cross is her own thought, not a rule on screen.
- That the mother speaks to herself and the baby in the first person plural ("let's"), as today's lines do after the player's own example.

**Read from the player's words, not put to them** (each open to the player's overturn; a point their words answer is stated as the reading):
1. **The glow's line goes**, as the note says outright ("a glow means..." is the named example, and "text *only* as verbalization of the thoughts"). The aim of inbox #2041 in dappled-hawk, that the player learn a halo marks a source of noise and that noise is the reason to cross, stays: her thoughts name the noise ("oh, a dog, and it's barking, let's cross the street"), so the reason to cross is her own thought, and the halo is read as the noise's mark by the thing next to it. The parked entry sandy-sparrow (the rim drawn inside the cloud) is the picture form of the same aim; its sentence on the glow's line is rewritten to say the line goes either way.
2. **The walking lesson, "Tap to walk, double tap to run.", and the title and pause bodies are kept.** The player asked for those words on 2026-09-07 (PLAYTEST-33, kept by PLAYTEST-34) and for the run button's wording in joystick mode (inbox #533 in misty-toad). They tell the player what to press; they do not explain a cue or a rule.
3. **The pause lesson ("Press the pause symbol to pause") and the run lesson ("Hold the run symbol or double tap to run", the first chaser's warning) are kept**, for the same reason: asked for as touch forms (M60) and as the buttons' own symbols (inbox #533 in misty-toad).
4. **The day briefs, the chalk marks' words, the task line, a lost day's reason, the endings, and the arrows' and meters' labels are kept.** The day briefs are the morning's narration, asked for as a screen of their own (PLAYTEST-142); the chalk marks' words and the task line are the resistance's own (PLAYTEST-117 to PLAYTEST-122, M181; the short task line, inbox #479 in quiet-yak and olive-koala 5); a lost day's reason in words was built for the player's asks on multiple channels and on the lost day's close-up (inbox #1976 in dotted-heron, and #1974 in tall-lemur as the record amber-yak-coral-panda reads it); the labels name a bar or a direction. None of them explains a cue, which is what the note rules out.

**Items it touches in other entries, changed in the filing's own pull request.** olive-yak's "Pictures and words" is now "Pictures" and its words, among them the settled line for "fine, with room", move to this entry's "Her words name what she sees"; sandy-sparrow's sentences on the glow's line are rewritten; the two review items that asked the player to judge the glow's line (`docs/review/2026-12-06-sunny-tapir.md`, `docs/review/2026-10-24-grassy-beaver-calm-newt.md`) no longer ask it.
