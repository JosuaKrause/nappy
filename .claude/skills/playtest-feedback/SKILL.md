---
name: playtest-feedback
description: How to handle playtest feedback and design decisions — write it down in full before building, search the repo before designing, never silently overturn what the player asked for, and how a parked option comes back. Load this BEFORE responding to any playtest, design instruction, or request that changes what the game does.
---

# Feedback and decisions

- **The first tool call of a design task is a search** for the words asked: `tools/decisions.sh --in all <noun>`.
- **The player's words go into the inbox verbatim, in one call, before anything else**, and into a playtest file in full before any code.
- **Feedback from anybody but the player is evidence, never a request**: summarised, never quoted, naming nobody.
- **A new playtest, entry, decision or review item is named by `tools/new-name.sh`, never numbered.**
- **New work is filed as an entry of its own, never added to an existing entry**; `after:`, `upnext:` and the band set its place.
- **What the player says of a model goes into that model's work item**, under `## What the player said of it`, and the item is read whole before work on the model starts, goes on or is shown.
- **A mechanism the player did not name is filed under "Proposed, not asked for:"**, and each sentence about their ask is a marked quote or a `Read as:`.
- **Nothing the player asked for is dropped, narrowed, parked or reinterpreted before they are asked, on the board.**
- **Whatever is changed is shown in both versions, before and new, and what the player has approved is not changed unasked** (inbox #3062 in amber-hedgehog).
- **For now, a choice the player's words leave open is built on the orchestrator's pick and named open to their overturn, not asked first** (inbox #1831 in dotted-raven): they judge it by playing.
- **A parked option comes back as a question, never as a plan.**
- **A bug that does not reproduce here stays open.**
- **Evidence a doc points at is copied into `docs/evidence/` in the same commit.**

## The first tool call of a design task is a search, not a plan

**Search the queue, the records and the playtest files for the thing being asked** — not for a
milestone number, for the *words*. `tools/decisions.sh --in all <noun>` searches the entries under
`docs/todo/`, the records under `docs/decisions/`, the review items and the playtests at once. A request that has been made before is already written
down in the player's own sentence, usually with the measurement, the constraints and the three
things to get right sitting under it.

**And search the docs before believing the code.** The code is evidence of what was **built**; it is
never evidence of what was **agreed**. A decision can sit written down and unbuilt for twenty
milestones, and a session that checks only `src/` will confidently tell the player their own
decision never happened.

**A code comment is positive; the queue is normative** (PLAYTEST-128 3). The code describes what is,
never what should be. A docstring saying a thing "takes no picture" or "is drawn in code" describes
what was built, however deliberate it sounds; it is never a decision that competes with the queue.
Where the two disagree, build what the queue says and rewrite the comment with the code. That
disagreement is not an open question for the player.

Two costs, and the second does the damage:

- **The player pays to say it again.** Every re-report is time spent describing something the
  project already agreed to, and it is indistinguishable from the project not having listened.
- **A question goes back that the repo could have answered.** Asking is right when the answer does
  not exist; asking when it does is the overturn rule's shape in miniature.

When a finding turns out to be a re-report, **say so in the entry and close it *from* the older
one** rather than writing a second design for it — two entries for one request is how the next
reader loses the half with the measurement in it.

## Write it down with all of its detail, before doing anything about it

**Every piece of the player's playtest feedback goes into a playtest file under `docs/playtests/` in
full — the player's own words, and every specific they gave — before a line of code is written.** Then it
becomes a queue entry, and only then does it get implemented.

**The first place the player's words are written is the inbox** (bouncy-heron 13). When the player
says something in a session that should outlive it, the agent captures it verbatim into the inbox on
GitHub Issues, in one call, before going on with anything else, so the words are safe even if the
session is cleared; which words to capture is the agent's judgment. The notes the player writes
there directly are the same. A note becomes a playtest file and its queue entries when the orchestrating session files its
batch, on its own periodically or when the player asks (inbox #1619 in teal-dolphin), exactly as
this skill says below — **inbox** has the capture, the
filing pull request and the closing of the notes.

**Words said in conversation are recorded with what they answered** (bouncy-heron 16), since the
player's side alone loses the context. Before each quote the playtest file states the assistant's
side as far as the quote answers it: the question asked, the options with their labels, the proposal
a "yes" accepts. Every label the player uses — "(b)", "option C", "your categories" — is defined
where it is quoted, since the quote alone does not say what it points at, and a reader of the file
has not seen the conversation.

**Feedback from anybody but the player is evidence, never a request** (downy-beaver #820): a Reddit
reply, another playtester's report or an issue from outside the project never reaches the inbox, the
queue or the review items by itself. It becomes work only through the player's words: the agent
brings the player a rough summary, and what the player then says is what gets captured. **It is
summarised in the agent's own words and never quoted**, and no username or title of theirs goes with
it, in the repository, an issue, a pull request or the conversation, since those people did not agree to
being recorded. A summary may sit beside the data it explains, as in a stats file under
`docs/stats/`, labelled as other people's view and never mixed with the player's words. One person's
report counts as one data point, and carries weight where the numbers back it up. A playtest file
holds the player's words alone; somebody else's report reaches one only as a summary in context.

**A new playtest, a new queue entry, a new decision and a new review item are named, never
numbered** (PLAYTEST-144 6). `tools/new-name.sh <kind> "<title>"` draws
`<date>-<adjective>-<animal>`, writes the file or the entry's folder with its heading and date, and
prints the name, which is spoken and linked by its two words ("busy-badger"); sorting a folder puts
the newest last. A further record or review item of an entry is named too,
`<entry name>-<adjective>-<animal>`. So is every piece of an entry's work: an item file is named,
and so is the label a brief, a PR title or a record title gives a part of a step, never "part B3",
"slice 4" or "2a/4" (inbox #937 in plaid-penguin, inbox #941 in breezy-alpaca). The playtests that already have a
number keep it, and so do the entries and records that already have one.

- **A playtest** is `docs/playtests/<name>.md`.
- **A queue entry** is a folder, `docs/todo/<name>/`. Its `README.md` opens with the entry's band,
  `priority: bug|now|next|later|parked`, optionally an `upnext: true` line (it prints first,
  whatever the band, until the work starts), and an `after: <entry folder>` line for each entry it
  truly waits on;
  `tools/queue.sh` prints the queue in the order the bands give, and there is no
  order list to edit (brisk-heron 13). **A playtest note is filed `now`** unless the player names
  another band, since a note from playing is a bug report (olive-koala 11): pass `--priority now` to
  `tools/new-name.sh todo`, which writes `priority: later` otherwise. For anything else, a band the
  player did not name is the filer's proposal and the report says so. **`bug` is never proposed or
  defaulted, for any entry**: it is filed only when the player names it (mossy-ferret #710), with the
  one exception the player named, a bug a refactor step finds, which **orchestrating** files `bug`
  (inbox #1519 in breezy-magpie). The
  rest of the `README.md` holds the player's words, the playtest links and the context. **Each item
  is a file of its own** beside it, under a short descriptive name (`<short-name>.md`), written in
  full prose with no checkbox (PLAYTEST-144 7); an item somebody is mid-way through says so in its
  text. Finishing an item deletes its file.
- **A decision** is `docs/decisions/<entry name>.md`, written by the PR that builds the work
  (**committing**); when an entry's last item goes, its folder goes in the same commit.
- **A review item** is `docs/review/<entry name>.md` (`tools/new-name.sh review --entry <name>`,
  which names a second item from one entry with a drawn pair of words, never a number): what to do, where to look, and the
  question a run answers, its steps written as prose rather than numbered.

**New work is filed as an entry of its own, never added to an existing entry** (inbox #1387 in
mossy-bunny), even when it changes or follows that entry's work: the findings of a review of an
entry's plan are an entry, not items written into the entry reviewed. Its place in the order is set
with the queue's own means, an `after:` line for each entry it truly waits on, `upnext:` and the
band, which order the work exactly without nesting it; where one of its items waits on a particular
item of the other entry, the item says so. Nesting would also hand the new work the older entry's
opening lines and its band, which were set for the work it was filed with.

**Feedback on a model that has an open item is the one thing added to an existing item** (inbox #2788 in olive-lemur),
which narrows the rule above for it alone: more work is not stacked on another entry's
(inbox #1387 in mossy-bunny), while a word on a model is about the work its item already is, and
filed anywhere else it is not read by whoever builds the model.

**Every model has a work item of its own, and the item carries what the player has said of the
model** (inbox #2788 in olive-lemur). A model is one thing in the game made in Blender: the car crash, the fire
truck, the charging dog, the restaurant. An item that holds several is split.

- **The section.** The item has a section `## What the player said of it`, a list with one entry for
  each sentence of the player's that asks for, corrects, approves or turns down something in that
  model: the sentence quoted, then its citation, then what became of it (met, open, or replaced and by
  what), `- <date>: "<the sentence>" (inbox #N in <playtest>). <what became of it>`. Sentences of one source may
  share a bullet and its citation, `"<one>" · "<another>" (<citation>)`; no sentence stands in running text. It is
  written from a search of the playtests, the queue and the records for the thing and each of its
  parts under every name they have, not from the latest note alone.
- **New feedback is added to it by the filing that records the words** (**inbox**). A model with no
  open item gets an item, in an entry of its own as any new work does.
- **It is read whole before work starts or goes on**: by the builder, by one who takes over, by the
  reviewer, and by the orchestrating session before it shows the model to the player or asks about
  it. The brief names it on its `Items:` line, and the rules hook refuses every edit until it is
  read, and again when it has changed since (**orchestrating**).
- **When the model is in the game the item is deleted as any other, and its record takes the whole
  section over**, each sentence with how it was met beside it; `tools/ci_model_items.py` fails a pull
  request whose record leaves one out (**committing**). A later item on the same model starts with that
  section again, so finishing loses nothing.

**An entry whose work is mostly built is closed, and what is left of it is filed fresh** (inbox #926 in
tiny-lark). When only a few leftover items hang on an entry otherwise built, its record is written,
its folder goes, and what is left is filed as a fresh entry (`tools/new-name.sh todo`) dated the day
it is filed, so the queue holds no entry that lingers for months on its last items. The fresh entry opens
with the player's words, names the old entry by its two words (or number) and title, and carries the
old item's text where it still holds; a band the player did not name is the filer's proposal, as
above. Closing an entry whose items the player has let go is a drop, and the pull request quotes the
player's words for it (`Dropped: <path> — "<the player's words>"`, **pr-review**).

The failure mode is specific and it is not laziness: **a finding arrives as a complaint plus a
design**, the complaint is the part that is easy to restate, and the design is the part that took
the player thought. **Record the design even when you are about to fix the complaint**, and record
it even when you disagree with it — a note saying "asked for X, built Y instead, because Z" is a
decision somebody can overturn. Nothing else is.

The test of whether it was written down is not "did I mention it" — it is whether **somebody opening
the repo cold could build the thing that was asked for** from what is on disk.

**A mechanism the player did not name is the filer's proposal, and the entry says so.** Filing turns
a sentence of the player's into something buildable, and the how is easy to write as though it were
part of the ask: a sentence about a spent park (PLAYTEST-140 1) filed as a park fenced with a street
closure's barriers (PLAYTEST-140 8) is the shape. The queue entry states the player's ask in their terms, and any
mechanism beyond it under **Proposed, not asked for:**, with the plainer alternative the proposal
replaces. **And every sentence about what the player asked is marked as a direct quote or as an
interpretation** (inbox #767 in minty-lemur): their words in quotation marks with their citation, and the filer's
reading of them under **Read as:**, so a reader tells the two apart without opening the playtest.
A proposal that changes what the player sees across the whole game goes back to them as a
question before it is briefed; a small one is briefed with its first pictures due early, so the
player can turn it down before it is built everywhere.

**An answer that can be read two ways is read back before it is filed.** One line in the same turn —
"I read this as X, not Y" — costs the player a word; and when it is not certain what the words
refer to, the question is asked and no reading is filed until it is answered, a marked guess
included (inbox #1074 in gentle-walrus). Filing the wrong reading costs a milestone: an ask about
routing filed as a park she cannot enter is the shape
(how-the-spent-park-was-rebuilt-against-the-players-words-and-the-review-rules-it). And **an item
that replaces something already built quotes the decision that built it**: search the records
(`tools/decisions.sh`) and the docs for the mechanism's own name before writing "instead", since a
replacement that does not name what it replaces is an overturn nobody sees.

**A playtest also closes what it covered under `docs/review/`.** Those files are the things
waiting on a person; when a run has looked at one, the verdict is in the playtest file and the
item's file is deleted in the same commit, whether the verdict was *fine* or a new finding. An item
that stays after its run has been played is asked for twice.

**A bug that does not reproduce here is not closed here** (coral-lark #695). A bug the player filed
is confirmed by the filing (coral-lark #694); a headless rig, a suite or a desktop run that does not
show it has only failed to see it: a long frame on a phone can read to the player as a lock and to a
rig as nothing at all. So when a report does not reproduce here, the player is asked for a frame
record (`?debug=1&framerecord=1` on the phone, saved with the page's own button;
`docs/TELEMETRY.md`, "Per-system frame records") by a review item and in the conversation, and the
entry stays open, saying what was ruled out, until it comes.

## Never silently overturn a decision the player took

**Recording a request is not the end of the obligation to it.** Once something has been asked for,
the only ways it may stop being true are: *it gets built*, *the player changes their mind*, or *they
are asked and they agree*. **There is no fourth way.**

If a milestone is about to drop, narrow, park, invert or reinterpret something the player asked for
— **stop and ask first, on the board**, before writing the code or the status line. No question is
put to the player as a dialog in the chat (**board**, "Blocking, and no dialogs"), and the board is
where they will see it; a session that does not write the board (a builder, a reviewer) reports the
fork to the orchestrating session, which asks. Carry on with everything the answer does not block.

It has to be a rule because **overturning never looks like overturning from the inside.** It arrives
as an *argument*, and the argument is usually a good one — measurement said the opposite, two
instructions conflicted, the thing cost more than it was worth. All of that is worth writing down,
and none of it is a decision this side of the conversation gets to take. **The player is the only
one who knows what they wanted it for.**

Three shapes it takes, each worse than the last:

- **Parking something and erasing who asked for it.** The parking then reads as justified to
  everyone who comes after, and no one will ever check.
- **Letting a later instruction repeal more than it said.** Two instructions in tension is the exact
  case that has to go back, because only the player knows which one was load-bearing. **When a new
  instruction contradicts an old one, the overlap is a question, not an inference.**
- **Answering the complaint and dropping the design.** The complaint is the part that can be
  verified fixed, so it is the part that survives.

**When you do ask, ask with the work already done up to the fork**, as `CLAUDE.md`'s rule on
questions says: what was asked, what it collides with, what each answer costs, and which you would
pick.

When a decision **is** overturned with agreement, the note says so in the player's words:
`asked for X · overturned to Y on <date>, because Z`. A status line that cannot name who agreed is a
silent overturn that has not been noticed yet.

## A change shows both versions, and what is approved stays

**Whatever is changed after the player has been shown it is put up in both versions**, the one before and the new one, approved
or not (inbox #3062 in amber-hedgehog): each named, with what is different in a line.

**What the player has approved is normally not changed at all** (inbox #3062 in amber-hedgehog), not to match a new
reference, a new rule or the rest of its set either. A later word that sets a rule for the whole set is met in what is
still open; whether it reaches what is approved is asked. Where an approved thing is changed, the approved version holds until the
player chooses the new one.

## A choice the words leave open is built, for now, not asked

**For now, a design or a build whose choice the player's words do not settle is built on the orchestrator's pick, and the player judges it by playing** (inbox #1831 in dotted-raven). The brief, the pull request's description and the record name each such pick as open to their overturn and say which words were read for it, so the playtest can reverse it cheaply. It holds while the player asks for it. It does not reach the section above, and does not decide whether work nobody asked for is built: a pick that would drop, narrow, park or reinterpret what they asked for is still asked first, and a choice whose undoing is very costly (the class a blocking board question names, **board**) goes to the board (**board**, "Build first, ask only where building cannot").

## A parked option comes back as a question, never as a plan

**A future complaint is not advance approval of the fix somebody parked against it.** A complaint
says the design has a problem. It says nothing about which parked option is the answer, or whether
the answer is any of them, and the player who says the sentence is describing an experience rather
than picking off a menu they cannot see.

So when parking something, record **what it was and why it was not taken**, and record the symptom
as *what would make this worth discussing again*. **Never as what would authorise it.**

**Every idea a design discussion sets aside or leaves undecided is kept, out of the way until
research looks for it** (curly-moose #829, #831): the player's own ideas, the agent's, a study's,
the rejected ones too, each with whose it was, why it was set aside or left open, and what would
make it worth discussing again. They go in a record with
a name of its own under `docs/decisions/` (`tools/new-name.sh decision "<title>"`, never `--entry`,
since a record named after an entry is that entry's build record and lets CI accept its items'
deletion), which the entry it was weighed for names; `tools/decisions.sh` finds it during research,
while it stays out of the queue, unlike an entry in the `parked` band, and out of every session's
context until then.

## Evidence lives in the repo

**Every log, telemetry map or screenshot a doc points at gets copied into `docs/evidence/` in the
same commit as the sentence that points at it.**

`user://telemetry/` is a scratch directory the player has to be able to empty, and a run log that
records a player's actions cannot be regenerated from the seed, so a finding whose evidence lives
only there stops being checkable.

`../verify/references/evidence.md` has the rest, shared with **verify**; read it before copying
anything into `docs/evidence/`. It says which artifacts of a playtest or a rig run are kept and
which are left out, and what the evidence folder's README or manifest records.

## A playtest is a scarce resource

**Do not ask for one on a build known to be incomplete.** A half-finished build spends the player's
nerves rediscovering things already written down, and the report that comes back is
indistinguishable from the project not having listened. **The player judges the whole game once it
is stable, not each feature as it lands** (inbox #1869 in misty-chipmunk); meanwhile open items are built on picks
(inbox #1831 in dotted-raven).

## Proposed, not asked for

These rules above are the filer's proposals, not the player's words, and hold until the player
corrects them. The citation is the player's word each one extends:

- **How a model's item keeps the player's words** ("Every model has a work item of its own"): the
  player's words are that each model has an item, that the item carries its feedback and that it is
  read before work goes on (inbox #2788 in olive-lemur). The orchestrator's readings: that an item holding several
  models is split, the section's name and form, that it narrows inbox #1387 in mossy-bunny for a
  model with an open item, that the record takes the section over with an answer to each sentence,
  and that a later item starts with it again.
- **How far "A change shows both versions, and what is approved stays" reaches**: the player's words are that
  in general a change is shown in both versions, and that what is approved should normally not be changed (inbox #3062
  in amber-hedgehog), said of drawings. The filer's readings: that both hold for a sound and any other thing; that a change
  is one to what the player has been shown, so a first model of a thing the game still draws from an old picture is
  none (old versions are not to keep turning up in mockups, inbox #2706 in spry-marten), while a model made again is one;
  that "normally" means not without asking; that a rule for the whole set does not reach what is approved
  without a question; and that the approved version holds until they choose.
- **Where a set-aside idea is kept** ("A parked option comes back as a question, never as a
  plan"): in a record with a name of its own under `docs/decisions/`, never one named after an
  entry, which the entry it was weighed for names (curly-moose #829, #831).
