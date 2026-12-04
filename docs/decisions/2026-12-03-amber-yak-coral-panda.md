# amber-yak — Her thought stands in words on the HUD while the thought bubble does · 2026-12-04

The second item of amber-yak, the cues that reach the player through one channel today get a second: the thought
bubble's hint (the hollow caret, the telegraph phase, is the other and has its own record). Inbox #1976 in
dotted-heron: the player always wants multiple channels to convey information to the user. The design is
`.claude/briefs/designs/amber-yak/design.md` (Fable's), its thought-bubble part, built as written; this record is
what was built, what the design set aside, and every pick, each open to the player's overturn in play.

## The reading, settled as a reading and not asked

Two of the player's words meet. 2026-10-24, curly-moose #819: the player liked thought bubbles "for immediate feedback
especially since it doesn't need reading" and said they might make the text obsolete; the day-one design agreed on
then kept on-screen text "for the rare moment an icon cannot say it" (the record leafy-lark, day-one ideas set aside,
says text at the moment it applies stays as the rare fallback). 2026-12-03, inbox #1976 in dotted-heron, said right
after inbox #1974 in tall-lemur asked that a lost day's close-up say its reason in words "so ambiguous scenes are
still explained": always multiple channels. The later and general word governs, as it did on the lost day, and the
reading is stated rather than put back to the player: the bubble itself stays wordless and still needs no reading (a
player who never reads the line plays exactly as before), and the words stand beside it, outside it. Overturn by the
player: delete one listener and a handful of strings.

## What was built

- **`HintWatch` reports what the cloud says through one place** (`_raise_the_bubble()`, `_lower_the_bubble()`),
  so the cloud and the report cannot drift apart. Two new `EventBus` signals: `thought_put_up(hint, direction)`
  (the hint's id, as the ledger counts it and the run log names it, and the arrow's direction, zero for none) and
  `thought_taken_down()`. Only a change is reported: a tick that changes nothing says nothing, the arrow turning says
  the hint again with its new way, the exclamation mark taking the column says down and the bubble's return says up
  again, a walk beginning and the watch leaving the tree say down, and a higher hint replacing a lower one says the
  new hint up with no coming down between (the HUD's line is replaced at once either way). The signals carry the id
  and a `Vector2i`, never `HintKind`, which lives above the autoload. `HintWatch` is handed the bus
  (`use_bus()`, from `SimulationBuilder`) as `Blackout` and `EventManager` are; none reports nothing.
- **`HintWords`** (`src/ui/hint_words.gd`, view) is the one place that says which hint has which words, as
  `HintSigns` is for signs: the hint's id and a screen direction in, the line out, from `Texts`. Only the wrong way
  names a direction, only when handed one, as one of four phrases. `every_line()` lists each line once, for the
  glyph warm-up and the tests.
- **`HUD`** has a second `HelpText` label, `Thought`, and two listeners beside its others. It mirrors the cloud:
  no timer, no tail, no dependence on the control lessons being learned, cleared by a new day. It stands directly
  above the teaching line while that says something (the teaching line grows upward when its text wraps, so its top
  is read each frame) and in the teaching line's place when it is empty. Every line is drawn once ahead of its first
  show through the label's font, size and outline (`GlyphWarmUp`).
- **`ScreenOrientation.to_presented_direction()`**: a portrait touch window presents the game turned a quarter, so
  the arrow in the cloud (drawn in the world, which turns with the camera) points another way on the glass than in
  the world. The HUD turns the direction the same quarter before asking `HintWords`, and says the line again when the
  screen turns mid-show. Without it "to the left" would be false on a turned phone (seen in the evidence: the
  same world-left arrow is said "up from here" there).
- Docs: the cues skill (the rule, the thought-bubble section, the open-work bullet removed, the HUD element, the
  proposals), `docs/EVENTS.md`'s "Thought bubble over the player" row, `docs/ARCHITECTURE.md`'s listing, and the class
  comments of `HintWatch` and `ThoughtBubble`. `thought-bubble.md` of the entry is deleted.

## The lines (drafts, in her voice for the two of them, American English, each open to the player's overturn)

Turn back with an arrow: "This street is blocked. Let's go back." Turn back with no true direction: "This street is
blocked." The wrong way on day 1: "Wrong way. The way to the park is to the left." (or "to the right", "up from here",
"down from here"); with no arrow, which the bubble never has, "Wrong way. Let's find the way to the park." Use the
crosswalk: "Not on the road. Let's use the crosswalk." Cross the street: "The sidewalk is blocked. Let's cross the
street." Walk wide of a noise: "That is loud. Let's keep our distance." The way to the park: "A park will get her to
sleep." The chalk mark: "What is that mark?" A checkpoint hut: "We can walk through the guard hut." "Let's go back"
and not the player's own "let's turn around" (curly-moose #819), because the turn-back arrow points the way she came
or back along the street she last walked, which can be to her side.

## Picks where the design was silent (each open to the player's overturn)

- **The line is smaller than the teaching line** (26 against 38, a thinner outline), and its box is 680 px wide,
  between the two covered corners of the on-screen controls (they end at 289 and start at 991 of the 1280 box). At
  the teaching line's size the longest line, the wrong way's "down from here", would be about 940 px and would run
  over the run disc in the joystick scheme; at size 28 it measured 693 px against the 680 box. The design said "same
  lettering"; the font, colour and outline colour are the teaching line's, the size is not. The alternatives: the
  teaching line's size on a line that breaks between sentences (two lines, taller, over the street she is deciding
  about), or shorter direction phrases.
- **A replacement reports the new hint up with no coming down** (above).
- **The wrong way's no-arrow line** exists only so every hint has a line with and without a direction (the design's
  test); the bubble never goes up with no arrow.
- **The HUD turns the direction itself** (`ScreenOrientation`), not `HintWords`, which stays a pure lookup of what is
  seen on the glass.

## What the design set aside, and what would bring it back

- **A motion on the sign** (the arrow slides its way, the question mark bobs, the sound lines pulse): wordless and in
  the vocabulary, but three of the eight hints carry no sign, it is the same picture in the same place for a player
  who cannot read the picture, and a motion in the cloud has to be told apart from the shaking once reported
  against her moving. It is the answer if the player rules words out.
- **A mark on the thing in the world** (a crosswalk, the hut, the barrier lit while its bubble is up): a new row of
  the vocabulary, and pointing from the bubble at the thing was built and taken out on the player's word (inbox #1811
  in speckled-elk, the arrows removed).
- **Words inside the cloud:** what the player liked bubbles for is that they need no reading (curly-moose #819).
- **Words in the world beside the cloud:** words inside the bubble in all but name, coarse at the world's scale and
  covering the street she is deciding about.
- **A frame or a tint per purpose:** the cues skill's one cloud makes every bubble a hint, and a tint borrows a meaning
  colour has.
- **A sound when a bubble goes up:** the game plays none; it would come on top of the two visual channels.
- **Words only where an icon cannot say it** (curly-moose #819 as it stood): leaves every other hint on one channel,
  which is what #1976 asks to end.

## Measured and verified

`tests/test_hint_watch.gd` (with a recording bus), `tests/test_hint_words.gd` (every `HintKind` has a line with and
without a direction; a direction is named only by the wrong way and only when handed one), `tests/test_hud.gd` (words up
with the cloud and down with it, the arrow turning, a new day, learned lessons, the screen turned, the stack over the
teaching line, the box clear of the controls' corners, every line on one line, every line warmed) and
`tests/test_orientation.gd`. The evidence is `docs/evidence/amber-yak-thought-words-2026-12-04/`: seven of the eight hints
in play, the wrong way said left, down and up on an upright screen and up on a turned one; **the walk-wide-of-a-noise
hint was not staged**: six attempts at the recorded walk and forced rows (construction, a leaf blower, a yeller, a
busker) stood no amber caret ahead of her, so it has no picture, only its line in the suites. The walks the earlier
thought-bubble evidence recorded no longer stage their hints on this seed's generated city (two went to another hint),
so a capture reads what its frames show.
