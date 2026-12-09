priority: now
after: 2026-12-08-olive-yak

# leafy-goose — Text only voices her thoughts · filed 2026-12-09

**The player's words it serves** (inbox #2073 in striped-hare, one statement): text on screen shall not explain things such as "a glow means...", which is non-diegetic; text is to be used only as the verbalization of the thoughts, as in "oh, a dog, let's cross the street" and "this guy seems to be mumbling and yelling...."; and the text needs improvement. The playtest file is `docs/playtests/2026-12-09-striped-hare.md`.

**Read as** (the filer's, open to the player's overturn):
- The glow's line (`Texts.GLOW_LESSON`, "A glow means its noise is reaching her.", and `Texts.GLOW_LESSON_CROSS`, the same with "That's why we cross.", said by `HudLines` on the HUD's teaching line) is the example the player names. It goes; the glow itself, the rim round a thing that costs her, stays as a cue.
- Text in play is her thought put into words, in her voice, about the thing she sees, and it names the thing. Today's lines in `src/ui/texts.gd`'s "her thought" section are one sentence per case, the same for every thing of the case ("That's loud. Let's keep our distance."), which is the "needs improvement".
- Where the note does not say, it is not wider than a cue or a rule explained on screen: the control lessons, the day briefs, the chalk marks' words, the task line and the lost days' reasons are kept until the player answers (the open points below).

**Searched first.** The glow's line is the record `sunny-tapir-downy-magpie` (one line at a time, and the glow line says a glow is noise), with `sunny-tapir-feathery-panda`, `dotted-hare` (its cross half kept), `speckled-gecko` (the run log says when it is said) and `curly-trout` (a paused second is not a second shown). Her words on the HUD are `amber-yak-coral-panda`. The rule that every bubble teaches one true lesson is `olive-yak` and its entry. No earlier word of the player's asks for the glow's line by its sentence: it is the builders' answer to inbox #2041 in dappled-hawk (the tutorial must teach that a halo marks a source of noise and that noise is the reason to cross), which the new words now name as the wrong form.

**The items.**
- `the-glow-line-goes.md`: the glow's line and everything only it used.
- `her-words-name-what-she-sees.md`: each row says what she calls it; every thought line is rewritten as her own words about it.
- `text-is-her-thought-rule.md`: the rule is written in the cues skill and the events doc.

**Order, which runs first.** The entry waits for the whole of olive-yak (`after:`), the neighbor it is tied to. Finer: the glow line item waits only for olive-yak's step "Not that way only where that way is open" to have merged (a build on branch `game-not-that-way-open` touches `src/player/hints/`; the glow line item touches `src/ui/`, the bus and the log, so the wait is for the queue's order and not for a shared file). The words item runs after olive-yak's "Every row declares its thought", since both grow `ThoughtSpec` and the catalogue's rows and the declaration comes first; it also takes over the words part of olive-yak's "Pictures and words", whose pictures part stays there. The rule item has no wait.

**Proposed, not asked for** (the filer's, with the plainer alternative):
- That a row declares the name she calls it (and the sound it makes) beside its thought, rather than a table of names in `HintWords` keyed by row id. The plainer alternative is that table; it keeps the events layer free of words but splits what a row says from the row.
- That the dog walker's line, and every line of a thing to avoid, names the noise ("barking", "yelling") so that the reason to cross is her own thought, not a rule on screen.
- That the mother speaks to herself and the baby in the first person plural ("let's"), as today's lines do after the player's own example.

**Open points, for the orchestrator to put to the player on the board** (none blocks the items; each text stays until answered):
1. **The glow's teaching, inbox #2041 in dappled-hawk.** That note asks that the game teach that a halo marks a noise and that noise is the reason to cross. The glow's line was built for it, and removing it removes the only teaching of the halo itself; the dog's words ("that dog is barking, let's cross") say the noise and the reason but not the halo. Reading: the player's newer words name the form wrong, not the aim, so the aim stays and the thought words carry it. The parked entry sandy-sparrow (should the thing wearing its glow be drawn inside the thought's cloud) is the picture form of the same teaching, a diegetic one, and its answer matters more now; its sentence "The glow's line stays either way" is untrue once the first item merges. I would ask it with this.
2. **The walking lesson and the title and pause bodies, "Tap to walk, double tap to run."** Asked for in those words on 2026-09-07 (PLAYTEST-33, kept by PLAYTEST-34) and since re-worded for the run button (inbox #533 in misty-toad). A control instruction, not a cue or a rule. Taken to its letter ("only"), the new words remove it. I read them as not reaching it and would keep it.
3. **The pause lesson, "Press the pause button to pause", and the run lesson, "Hold the run button or double tap to run"** (the first chaser's warning): asked for as touch forms in M60 and as symbols in inbox #533 in misty-toad. The same collision and the same pick as the walking lesson.
4. **The words outside play:** the day briefs ("There are bicycles on the sidewalk again."; each names what that day introduces), the chalk marks' words and the escape's section titles, the task line ("somewhere out there: ..."; shortened on inbox #479's words in quiet-yak), a lost day's reason lines and the endings, and the arrows' "home" and "task" and the meters' labels. They are the fiction's narration or labels and not an explanation of a cue, and several were asked for by the player; I read the note as not reaching them and would keep them.

**Items it touches in other entries, for the orchestrator.** olive-yak's "Pictures and words" says the words of "fine, with room", "We can squeeze past this one.", are settled and stay; this entry rewrites them (a generic "this one"), so that sentence goes when the words item is filed as running. Records and review items that quote the glow's line (`docs/review/2026-12-06-sunny-tapir.md`, `docs/review/2026-10-24-grassy-beaver-calm-newt.md`, sandy-sparrow above) are the orchestrator's to edit, not a builder's.
