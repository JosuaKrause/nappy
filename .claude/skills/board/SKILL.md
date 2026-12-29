---
name: board
description: The Nappy board, the shared Claude Doc where the player and the orchestrator keep the open questions, the running work and the recent merges — its layout, how a question is written, answered and settled, how the player's words on it are captured, and the reads and writes that keep it cheap. Load this BEFORE the orchestrating session asks the player a question, which goes on the board rather than in a dialog (a question about an inbox note included), BEFORE reading or writing the board, and whenever the player says "doc" or "check the doc".
---

# The Nappy board

- **A question to the player goes on the board, never in a modal dialog in the chat**, a question about an inbox note or about an issue the player opened on GitHub included (inbox #1639 in gentle-penguin). Things move board, then inbox, then repository: the player talks and is asked on the board, a note goes to the inbox, its work to the repository. The player may still open an issue directly, and it is a note like any other; a follow-up question about it goes on the board, naming the note.
- **Only the orchestrating Claude Code session acts on it**, changing it or answering on it, and Claude is never @-mentioned on it.
- **It is read at session start, at every run of the orchestrating session's recurring check (about every 30 minutes, never more than about 55 minutes apart), when the player says "doc" or "check the doc", and before the first write of a turn**, since in code mode the player reads the board and rarely the chat (inbox #1619 in teal-dolphin, inbox #1621 in teal-dolphin).
- **What the player should learn goes on the board**, not only into a chat report (inbox #1619 in teal-dolphin).
- **A quick note to the inbox can be written in the board's `## Quick notes` section**, which each recurring check captures into the inbox word for word and then clears (inbox #1626 in dappled-bison).
- **Questions and answers live on the board, and new tasks are posted in the inbox**, which the recurring check covers along with the board (inbox #1623 in dappled-bison). A question, about a note or an issue the player opened included, goes on the board (inbox #1639 in gentle-penguin).
- **A question the player's recorded words already answer is not asked**: the reading is built and stated. **Every question is searched against those words before it goes up, and re-read when its work merges** ("Before a question goes up").
- **For now, a choice the player's words leave open is built on My pick and played, not asked** (inbox #1831 in dotted-raven): a question goes on the board only where a pick cannot be built, undoing it is very costly, or it would overturn what they asked for ("Build first, ask only where building cannot").
- **A question blocks only when changing course after the answer would be very costly**; everything else is built on My pick.
- **A question that needs the player to run the game goes on the Review tab, never the Main tab**
  (inbox #1765 in gray-plover, inbox #1766 in gray-plover): comparing settings, playing a build, looking at a
  picture in play. The Main tab holds only questions answerable without running the game.
- **A question is a level-3 heading over one nested list** (Question, Context, My pick, You, Me) and asks one thing.
- **The player's words on the board are never rewritten**, and are captured into the inbox before they are acted on.
- **A conclusion is written on its inbox note in the turn it is reached**, and into its queue item at the next queue update.

**Questions and steering live on one standing page, not in the chat** (inbox #830 in minty-dolphin). In the chat a
question is drowned by the reports that follow it, gets repeated at the end of every message, and a
numbered list renumbered between messages lets an answer land on the wrong question. The player
asked for a standing list of tasks and questions, with their thoughts written under each one and
the answers given in line, and chose a shared doc over GitHub issues, which are too slow for a
conversation (inbox #830 in minty-dolphin).

The board is the Claude Doc "Nappy board", https://claude.ai/artifact/UbMpXbepDzN4Mfgs7tAxqm (doc id
`df72dcc8-963b-4b22-bf78-ca097d25c920`; its Main tab `4560d3a5-7376` with body node `bdec01d2-2025`,
its Review tab `86f8ada2-8639` with body node `db7c662c-d0a4`). Only a Claude Code session with the
Claude Docs tools reaches it; Codex has no route to it. **Only the orchestrating Claude Code session
acts on it**: any other session that opens it changes nothing and answers nothing (inbox #830 in
minty-dolphin), and the board says so. Claude is never @-mentioned in it, since a mention summons a
separate session that has none of this context.

## When it is read

**The board is read at session start, at every run of the orchestrating session's recurring check
(about every 30 minutes, never more than about 55 minutes apart), when the player says "doc" or "check the doc", and before the first write to it in a
turn** (the check is in **orchestrating**, "What the orchestrator keeps"). The reads at session start, on "doc"
and before a write are the player's words (inbox #830 in minty-dolphin, inbox #1267 in olive-ferret); the
player's later words replace their earlier no-polling ones for the cadence, and set the hour's
length (inbox #1619 in teal-dolphin, inbox #1621 in teal-dolphin). The check covers the inbox as well as the board: new
tasks are posted in the inbox, questions and answers are on the board (inbox #1623 in dappled-bison). Nothing notifies the terminal session of an edit, so the
recurring read is what finds an answer the player left; the player is in code mode and looks at the
board rather than the chat, so the board is where the orchestrating session communicates with them
(inbox #1619 in teal-dolphin). The read before a turn's first write is what keeps a write from
landing on a page the player has changed since, and every board read by the orchestrating session rewrites the board's time and the count of
what waits on the player in the restart prompt's `## Last checked`, whose one form is given in
**session-cleanup**, step 8 (inbox #2082 in tall-finch).
Between the session's own consecutive writes there is no read: each write's acknowledgement is the
next one's anchor ("Keeping it cheap"). A report from an agent, a merge or
a review verdict is not written to the Running table at once: the board is the player's information
and the channel they answer on, so it is updated in batches, and the orchestrator's own temporary
working state is kept in the local restart prompt (**session-cleanup**, step 8), which a fresh session
can recover from. The player usually asks for the current state before looking at the board
(inbox #986 in brisk-pelican). A batch is
whenever the orchestrator next writes the board for the player: a question, an answer, the player
asking for the state, or a recurring read, which brings the tables current with what merged and
finished since the last batch. **Both tabs are read**, since the
player answers review items and every question that needs a run of the game on the Review tab,
and design questions answerable without one on the Main tab.

## The layout

Top to bottom, every part present even when empty:

1. The title, the date and the player's mention, and one line: comment on any block to steer it.
2. `## Waiting on you`: the open questions, each as below, or the one line "Nothing is waiting on
   you right now." **A heads-up the player may want to act on goes here too, not only into a chat
   report** (inbox #850 in minty-dolphin), since a line in a report is read once and scrolled away: a review thread
   resolved by mistake, a finding that slipped past a merge. It is written as a question, its My
   pick saying what happens if they leave it, and it stays until they answer it; a choice an agent
   made where the design was silent stays in its report and the pull request's description rather
   than coming here.
3. `## Quick notes`: the place where the player writes a quick inbox note, like a task or a
   remark, without opening an issue (inbox #1626 in dappled-bison). Each recurring check reads it, and
   **captures each note into the inbox, word for word, before anything else** (**inbox**), then
   removes it from the board; the player's words are never reworded. Empty, it holds the section's
   one line saying what it is for and, after it, a **You:** line to type on, written as a bold
   label and a plain space like any You stub (inbox #1733 in spry-ferret).
4. `## Settled`: answered questions, kept until they are filed into the queue and gone the moment
   they are, or until the chat has fully discussed them (see "Settling"), each as below.
5. `## Running`: a table `Item | What it is | State | Next`, one row per piece of work in flight —
   a refactor step, a fix, inbox notes waiting to be filed. A PR is a link in the State cell. Under
   it, one line on what comes after the running work. **When the orchestrating session is out of
   tasks, that line says so and says it keeps checking** (what it looks at is in **orchestrating**,
   "What the orchestrator keeps"), so the player reads an idle session as waiting and not as gone
   (inbox #1619 in teal-dolphin).
6. `## Recently done`: a table `Merged | What`, the PR linked, newest first, the last six or so.
7. `## How this board works`: a bullet list of the rules below, in the player's terms.

That is the Main tab. **The review items have a tab of their own, Review, in the same overall style,
and it is kept in step with `docs/review/`** (inbox #948 in bouncy-marten). A review item under
`docs/review/` is a sign-off check that needs a set-up run or a device and is answered one at a
time, while the Main tab's questions are design decisions about work in flight and are answered in
a batch, so the two kinds stay apart; a review item stays a file in the repository, and the tab only
shows it. **A question the player can answer only by running the game or comparing settings in it**
(which bag fills the escape right, which charger timing feels right) **is a Review-tab item too,
with no file when no sign-off waits on it** (inbox #1765 in gray-plover, inbox #1766 in gray-plover); it
is never put on the Main tab, whatever work it decides. **The two kinds are answered differently**:
the answer to an item with a file goes to a playtest file as before, which closes the item's file
(**playtest-feedback**); the answer to a question with no file is given on the tab and recorded
where the work it decides records it (**Blocking, and no dialogs**, "A conclusion is written down
in the turn it is reached"). The tab holds
a title and one line saying what it is for, `## Waiting on you` with the items ready to answer (or
the one line "Nothing is ready for you right now."), and below it a section for items held until
something happens, such as `## Waiting for a release`, where the item's file says what it waits
for; each item is a question in the layout below with its review item's name in its Question line
(a question with no file, its own name) and the steps in its Context; and an item with a file,
added, held or closed in the repository, is added, moved or removed on the tab in the same turn,
so the tab is kept in step with `docs/review/`, and a question with no file is added when it is
asked and leaves when answered. The player would rather judge when everything is stable than decide
on a feature that may be changed later anyway (inbox #1869 in misty-chipmunk).

**What a Review-tab question that needs a run owes**, so the player can answer it from the tab
without opening anything else:

- **How to play each setting**: the exact command (`tools/game.sh serve --open` with the setting's flag) or URL for
  every setting compared, one list item each, naming what it is and which one is built by default.
- **What to look at** in the run, in a line.
- **The question a run answers**, asked once and plainly.
- **Each setting's measured cost**, where there is a measurement (a share of streets filled, a
  count of hits), beside the setting it belongs to.
- **My pick and what is built**: the setting the work builds meanwhile, so nothing waits on the
  run, and the line says when it ships.
- The You and Me stubs, as for every question.

The shape: a line on what it is, then what to do with the commands as a list, where to look, the
question a run answers, and the You and Me stubs.

**A question is a level-3 heading with a stable kebab-case name and one bullet list under it**,
nested exactly like this, the layout the player set on the board:

```markdown
### charger-size

- **Question:** how much larger should chargers' notice radius get?
- **Context:** everything needed to answer it, in this message.
  - **My pick:** the answer I would build, and why.
  - **You:** 
  - **Me:** 
```

- **Lists, never paragraphs** (inbox #830 in minty-dolphin): a loose paragraph under a heading is a format error.
- **A Context never stands as one long run of text** (inbox #1163 in gray-dolphin): it is a nested list of short
  items, each one fact or one option, and a picture or a diagram may carry what words carry badly.
  Options or steps never sit as "(1) … (2) …" inside a sentence (inbox #1163 in gray-dolphin): each goes in its own
  list item, in an ordered list where the order matters.
  An item takes a bold lead word where that helps the reader scan, and the pictures meant are a
  map, an order of steps, or a before and after.
- **A bold label ends in a plain space** (inbox #830 in minty-dolphin): `**You:** ` with the space outside the bold,
  so the player's typing after it is not bold. A Me stub is the same.
- **Context carries everything an answer needs**, as `CLAUDE.md`'s question rule says: what was
  asked and when, what it collides with, what each answer costs. A game thing is named the way the
  player knows it, with a clause saying what it is.
- **A question asks one thing** (inbox #1163 in gray-dolphin): a choice with several parts goes on the board as one
  question per part, each with its own heading, Context, My pick, You and Me, so the player answers
  each on its own line and a question never bundles a design with its open choices, or which items
  to build with their order.
- **A question that blocks says so on its Question line**, ending it with `(blocks <the work>)`,
  and its Context says what pivoting later would cost; a question that does not block ends it with
  `(built on my pick)` (see "Blocking, and no dialogs").
- A name stays with its question until it leaves the board, so the player can refer to it.

## Build first, ask only where building cannot

**For now, the orchestrating session builds its pick where the player's words leave a choice open, and the player judges it by playing** (inbox #1831 in dotted-raven). It is more efficient for them than answering on the board first. The pick is named open to the player's overturn in the brief, the pull request's description and the record, and the Review tab says what to play. This holds while the player asks for it; when they say otherwise, this section no longer applies and the rest of this skill is the rule. It covers the choices inside work the player asked for, and does not decide whether work nobody asked for is built: an entry waiting on whether the player wants a thing still waits.

A question goes on the board only where:

- **a pick cannot be built**: nothing can be built until an answer is taken, since the choice has no default that works;
- **undoing the pick is very costly**: the class "A question blocks only when changing course after the answer would be very costly" names (a system to rebuild, a save to migrate, work several pull requests stand on; inbox #1194 in gentle-owl), and, as the filer's reading, a release, a deletion of the player's own content or a published or outward-facing change; such a question blocks as "Blocking, and no dialogs" says;
- **the pick would drop, narrow, park or reinterpret something the player asked for** (**playtest-feedback**, "Never silently overturn a decision the player took"), which is no open choice but a decision that is theirs.

A candidate a builder or a reviewer lists "for the player" is built on the orchestrator's pick under the same test, not posted.

## Blocking, and no dialogs

**No question is put to the player as a modal dialog in the chat** (inbox #830 in minty-dolphin): a dialog stops
the session and the player cannot scroll back while it is open, so they lose the context they need
to answer. The board is where a question goes, one about an inbox note included, which names the note on its Question line or in its Context (**inbox**; inbox #1639 in gentle-penguin). **A blocking question still blocks** (inbox #830 in minty-dolphin):
the work it names stops until it is answered, and other work goes on.

**A question blocks only when changing course after the answer would be very costly**
(inbox #1194 in gentle-owl): a pick whose undoing means rebuilding a system, migrating a save or rewriting work several
pull requests stand on. Everything else is built on My pick at once, and the work changes to the
player's answer when it comes, before the pull request merges or in a later one, if the answer
differs. A pick on a placement, a number, a merge order, or a choice between two cheap
implementations never blocks. The exception is a pick that would drop, narrow or reinterpret
something the player asked for: **playtest-feedback**'s "Never silently overturn a decision the
player took" holds, and that part is not built until they answer, however cheap it would be to undo.

**A question the player's recorded words already answer is not asked**
(inbox #1185 and #1194 in gentle-owl): putting one up costs them a round trip to repeat themselves. Before a question goes on the
board, the note it comes from, its appended words and the settled questions on the same work are
read for an answer; where they give one, it is built, and the reading is stated in the brief and in
the pull request's description, open to the player's correction there.

**The same holds for an open point anywhere, not only a board question** (inbox #1232 in gentle-owl): an `Open:`
line in a queue item or a record, or a "whether…" a filer left. When its task's investigation
reaches it (below), it is read against the player's recorded words, the
whole entry it sits in included (items filed from one note belong together). The words answer it
where their plain meaning does, even if they never name the point (inbox #1234 in gentle-owl): a hint about a
thing she sees fires when she first sees it. Where the words answer it, the answer is stated as the
reading, and the line is rewritten when the item is next touched; it is never handed back for the
player to restate.

**An open point is investigated only with its task's full context** (inbox #1244 in gentle-owl): when the task is
created and discussed with the player, or, for a point postponed then, when the task is picked up
and its full investigation runs. Never in passing: not in an audit of other tasks' open points, not
in a status answer, which relays no open point, not from a report about other work. A question raised without the task's
context misreads the task or lacks what would make it unnecessary.

**A conclusion is written down in the turn it is reached** (inbox #1244 in gentle-owl): a reading of the player's
words, a settled answer, or a decision about how work goes on. Where it goes, and when:

- **on the inbox note it rests on, in that turn**, as a reading (a `--reading-file` block of
  `tools/inbox.py`, which marks it as the agent's; **inbox**);
- **in the queue item of the work it decides, at the next queue update**, since a queue file
  changes only through a pull request and its review; a pull request already building the work
  writes it into that work's record instead;
- **in the restart prompt's `## Plan`, until the queue item holds it** (**session-cleanup**,
  step 8).

**A conclusion that rests on a note with nothing to append to goes into the restart prompt's
`## Plan` in that turn**, and into the queue item at the next queue update as above. That is a note
already filed, which is closed, and a note the player wrote themself, which takes only the player's
own comments: `tools/inbox.py append`, the command that adds a block to an open captured note,
refuses both.

The next session reads the note, the queue and the records and not this conversation; the local
restart prompt alone is not enough.

## Before a question goes up

**Every question is checked against the player's recorded words before it is posted, and again when
the work it names merges.**

1. **Search for the question's nouns, before writing it.** Run `tools/decisions.sh --in all <noun>`
   and `rg -i <noun> docs/playtests/` for each noun the question turns on (the thing, the place,
   the number), and read the note it comes from, its appended words and the settled questions on
   the same work.
2. **Write what the search found into the Context.** The closest of the player's words found, cited
   as `CLAUDE.md` asks (`(woolly-penguin #759)`), or one line saying which nouns were searched
   and that nothing in their words speaks to them. A Context with neither is not ready to post.
3. **Class the question, and only one class goes on the Main tab:**
   - **Answered by their words:** the reading is built and stated in the pull request's
     description and the brief, never asked.
   - **Needs the game:** it goes on the Review tab (the layout, above).
   - **The orchestrator's or a builder's own call:** a size, a colour within the agreed
     vocabulary, a mechanism, which assertion a suite holds. It is not asked, and stays in the
     pull request's description.
   - **Genuinely open:** their words do not answer it, it needs no run of the game, and it is
     theirs to decide. For now it is built on My pick and played, and reaches the Main tab only
     where "Build first, ask only where building cannot" says a question goes (inbox #1831 in dotted-raven).

**A question about a model is written with its work item read**, whole, by the session that asks
(inbox #2788 in olive-lemur; **playtest-feedback**, "Every model has a work item of its own"): what its section of the player's words
already answers or approves is not asked again, in its built form either (inbox #2618 in merry-alpaca).

**A question and a report to the player are in plain words** (inbox #2788 in olive-lemur): a thing is called what it
is, not by a word made up for the work; a label such as A or B says beside it which picture and which
thing it stands for, and keeps that meaning in every picture and message; and a question that has been
answered is no longer put as one.

**An agent's "questions for the player" are put through the same steps and never relayed as
written.** A builder's list of choices "for the player" is a list of candidates: the orchestrator
searches each, classes each, and posts only the genuinely open ones, with the Context written
from the search. A report that lists five choices becomes zero to five questions, never five.
The same holds for a reviewer's or a measuring agent's "for the board".

**A pick never drifts from the evidence without saying so.** My pick follows the closest recorded
words and the lean of whoever measured; where it departs from either, the Context says that it
does and why, and a pick that would reinterpret what the player asked for is not built until they
answer (**Blocking, and no dialogs**). **A citation is never stretched**: it is cited for what
the cited words say and no more, and where a reading goes beyond them, the Context says "my
reading" beside it. A premise taken from the code and not from the design (that a thing is touched
at its shadow, say) is checked against the design's records before it is written as fact.

**At each merge, the open questions that name the merged work are re-read** with the merge's
batch (**When it is read**). A question the merge answered, made obsolete or turned into a
different question is removed or rewritten in that batch, so a board never asks about work that
has landed as though it were still ahead. A Review-tab item for the merged work gets its commands
checked against what merged.

**One question per Review-tab item**, as on the Main tab: an item that bundles several settings or
looks is split into one item each. **An answered question leaves the board in the turn it is
answered**: it moves under `## Settled` or is removed after recording its outcome as Settling says, and never stays under
`## Waiting on you` or on the Review tab with an answer typed under it.

## Answering

- **General discussion is on the You line; the answer goes on the Me line under it** (inbox #830 in minty-dolphin).
  The player's words are never written over, reworded or moved out of their line; a formatting fix
  the player asked for (unbolding their text) keeps every word.
- **A reply on a Me line is followed by a fresh You stub and a Me stub** (inbox #1163 in gray-dolphin): when the
  orchestrator writes its reply on a Me line, it adds a fresh You stub right after it, and a Me stub
  after that, so the player can answer again in line; a "settled:" reply, which moves the question
  under Settled, gets no fresh stubs. Each stub is written as the layout says: a
  bold label, then a plain space outside the bold, as "The editor's traps" says.
- **A question about specific words is a comment on them** (inbox #830 in minty-dolphin), answered in the same
  thread with a Claude Docs `create` utterance whose parent is the thread's root; never the Artifact
  tool's comment actions, whose replies do not show on the doc. A thread the player wrote in is
  never resolved by the orchestrator.
- **The player's words on the board are captured into the inbox like words in the chat**, before
  acting on them, with context naming the board question (**inbox**).

## Settling

A question is settled when the player's answer leaves nothing open. Its Me line then begins
"settled:" and says what will be built, and the question moves under `## Settled`. A Running row
moves to Recently done when its pull request merges, apart from a filing's (below), at the next
batch (**When it is read**).

**An item that is fully filed leaves the board whole, with no record of it kept there**
(inbox #877 in minty-dolphin): once the filing pull request carrying its inbox note merges, its settled question,
its mention in the Running row of notes waiting to be filed, and any line about the filing go at the
next batch, and no Recently done row or "filed" note stands in for them. The queue and the records
hold it from then on, and the board holds open things only.

**A question the player and the orchestrator have fully discussed in the chat leaves the board**
(inbox #1163 in gray-dolphin), whether or not it is settled, and that overrides keeping a settled question until it
is filed. A blocking question removed this way no longer blocks: its outcome stands. Before it
goes, the outcome is recorded on its inbox note, as the standing pick or the settled answer; where
the question has no inbox note, the outcome goes into the restart prompt and the work it decides.

## Keeping it cheap

A local script cannot run the board: it lives behind claude.ai's connector, which only the session's
Claude Docs tools call, with no credential a script could use. The saving is in what is read and how
often:

- **Read the changes, not the page.** Each tab's body has a `rev` of its own: keep the last read's
  `rev` for each tab and read `{"kind":"view","sinceRev":<rev>}` on each: only the blocks changed
  since come back. Comments the same way: `query` with `under` each tab and `afterSeq` the last
  `seq` seen there. A full read is for a lost bookmark only; `session-cleanup`'s restart prompt
  carries the numbers for both tabs.
- **Write in one call.** Several ops go in one `update`, applied in order; a write's acknowledgement
  is the next write's anchor, with no read between.
- **Keep the page small.** A filed item leaves whole and Recently done keeps the last few;
  the player's typed answers come back split into many small text runs, so a long-lived answer costs
  more on every full read.

The editor's traps that have each cost a failed call:

- A markdown source drops a trailing space, so a `**You:** ` stub written as markdown loses its plain
  space and the player's typing turns bold. Write the stub's paragraph as blocks instead: a bold
  `You:` text run followed by a plain `" "` run.

- A read prints later ids of a session short (`.10005`); a write needs the full id, the session of
  the nearest full id printed above it (`mqa612es4mw.10005`).
- A whole-block `replace` or `delete` needs `ifHash` and `ifRev` from the read that showed the block.
- A `replace` and a `move` of the same block are two calls, and one `move` takes one contiguous run
  of blocks.
- A paragraph with a comment on it is moved, never retyped, since retyping detaches the thread. In a
  list item, move it first in the item before deleting what else the item holds, or the delete is
  refused as leaving the thread nothing to hold.
- Deleting a question's heading does not delete the list under it. Name the heading and its list in
  the same delete. Deleting a list the player typed in leaves their typed runs behind as loose
  paragraphs; check for them with an outline read afterwards, and delete them once their words are
  captured.

## Proposed, not asked for

These rules above are the filer's proposals and readings, not the player's words, and hold until
the player corrects them. The citation is the player's word each one extends:

- **What "Build first, ask only where building cannot" adds to the player's note** (inbox #1831 in dotted-raven): the note says to build and playtest, for now, where possible; the three cases that still ask, the release, deletion and outward-facing examples, the Review tab naming what to play, and a builder's or reviewer's candidates built on the orchestrator's pick are the filer's reading, which the player agreed to when it was put to them (inbox #1835 in dotted-raven).
- **The pre-post check of a question** ("Before a question goes up"): the player's remark is that
  most board questions were there only because they were not checked first (inbox #1775 in
  tiny-newt); the search step, the four classes, the filter on agents' questions, the re-read at a
  merge and one question per Review item are the filer's proposal for fixing it.
- **What a batch is** ("When it is read"): the orchestrator's next write for the player
  (inbox #986 in brisk-pelican), the recurring read included, so the Running and Recently done
  tables are current within about an hour (inbox #1619 in teal-dolphin).
- **How a heads-up is written** ("The layout", part 2): as a question that stays until answered,
  an agent's own choice staying in its report (inbox #850 in minty-dolphin).
- **What the Review tab holds** ("The layout"): its sections, each item as a question, the
  same-turn update (inbox #948 in bouncy-marten).
- **What a Review-tab question that needs a run owes** ("The layout"): the player's words say
  where such a question goes (inbox #1765 in gray-plover, inbox #1766 in gray-plover); the list of what it carries, and
  that it has no file when no sign-off waits on it, are the filer's reading.
- **A bold lead word on a Context item, and which pictures are meant** ("The layout";
  inbox #1163 in gray-dolphin).
- **Where a question's outcome is recorded before it leaves the board** ("Settling";
  inbox #1163 in gray-dolphin).
- **Where the Quick notes section stands, and that a captured note is removed** ("The layout", part 3):
  the player asked for a place on the board for quick inbox notes (inbox #1626 in dappled-bison);
  that it sits between Waiting on you and Settled, and that a note is removed once captured, are
  the filer's.
- **That the inbox is listed at every run of the recurring check**, as the board is read (inbox #1623 in dappled-bison
  puts the inbox in the check and sets no beat).
- **Where the out-of-tasks note stands, and the beat of the read** ("The layout", part 5; "When it is
  read"): the note is the line under Running, and the board read is every run of the
  30-minute recurring check, so no gap passes about 55 minutes, which the player's words set
  (inbox #1619 in teal-dolphin, inbox #1621 in teal-dolphin).
- **One read covers a turn's run of writes** ("When it is read"): the pick the player took is a
  read before each write (inbox #1267 in olive-ferret), read as before the first of a turn, since each later write
  is anchored on the acknowledgement of the one before it.
- **Where a conclusion goes when its note takes no appended block** ("Blocking, and no dialogs"):
  the restart prompt's plan in that turn, and the queue item at the next queue update
  (inbox #1244 in gentle-owl).
