# Visual attempts come back early

Part of the agent contract (`agent-contract.md`, beside this file), read by an agent whose work is
artwork, sound or any result judged by eye or ear, before its first attempt.

The player welcomes repeated feedback and prefers seeing an attempt to waiting through a long
internal revision loop. For artwork, sound or any visual or audible result:

- Come back early with a preview yourself: a prompt preview in the player's requested format,
  naming the visual point that remains uncertain. Keep cheap integrity checks and provenance, but do
  not hold a useful attempt for polish or repeated generation. The player's response steers the next
  pass while independent work continues.
- The player's CLI cannot display images: push the review artifacts first, then embed them in the
  PR description as images with commit-pinned URLs, as **committing** says. A local file link is
  not a delivered visual review.
- **A question the player is to answer by eye gets a picture of its own** (woolly-penguin #758). A
  full sheet is evidence of what was drawn; the decision is shown apart from it, in a picture of the
  options alone, with the question written above it in the PR description, and a choice is never
  asked by row number. The picture holds only the options and the stages either side of them, each
  labelled with a letter the question uses, each option said in words.
- **A pull request that went through several visual passes opens with the current proposal**, its
  pictures embedded, and lists the superseded passes last as plain links (woolly-finch 29). A
  description that grows a section per pass reads as a history, and the reviewer has to work out
  which picture is the one being asked about.
- **A delivered review file stays byte-for-byte unchanged.** Render into job-owned scratch, wait
  for the writer to finish, then copy the completed artifact to a new versioned delivery filename
  and record its hash. Once the player has a link, no render or copy overwrites that file: further
  attempts get new filenames. Independent work can continue while the player reviews, but it cannot
  change the artifact being reviewed.
- Label an attempt's actual verification limits: an existing file and plausible stream metadata do
  not prove its audio or picture matches the requested result.
- Showing an attempt does not authorize runtime installation. **For now a model that is built,
  reviewed and green goes into the game without waiting for the player's answer**, and is shown on the
  page of pictures all the same (inbox #2785 in velvet-sparrow).

## The page of pictures

**Pictures and clips reach the player on one standing pull request, the page of pictures, and never
in the chat, where no link to one is sent either** (inbox #2788 in olive-lemur). The orchestrating session keeps the page; a builder
delivers what goes on it in this form.

- **Its pictures are kept on its own branch and linked by that branch's commits**, put there with
  `tools/page-branch.py` (**session-captures**, "The page of pictures' branch").
- **The newest stands at the top of the description**, and the top holds only what they are to look at.
- **Every picture has a name in words, written as text beside it** and used by no other picture, so
  that they can say which one they mean.
- **Every picture has a line saying what to compare or what to watch for**, or that there is nothing
  to decide. A question stands there only while it is open.
- **A picture or clip holds only the new models, at their real size, and new is shown against new, never
  against an old version**, in what it shows and in what stands around it (inbox #2706 in spry-marten, inbox
  #2752 in calm-gecko). Where the running game still draws an old one, a place without it is taken, or the new
  one is laid or composed in and the picture's line says so, or the picture waits. The difference it is about
  can be seen at the size it is shown. **The one exception is a thing changed after the player has been shown it**, approved or
  not: its earlier version stands beside the new one, and what stands around the two stays new (inbox #3062 in amber-hedgehog;
  **playtest-feedback**, "A change shows both versions, and what is approved stays").
- **Each thing in a picture has a reason to be where it is, and the picture is looked at with the game's own
  camera** (inbox #2752 in calm-gecko, inbox #2763 in spry-hedgehog): before it goes to the player, each piece
  is asked how it came there, and feet stand on floors, never on walls.
- **What is answered or settled is moved, pictures and all, into the folded section of answered things**
  (inbox #2564 in fluffy-koala), and what they have approved is not put to them again, in its built form
  either (inbox #2618 in merry-alpaca, inbox #2752 in calm-gecko). Their words on a thing are searched before
  a question about it goes on the page, into a description or a report (inbox #2788 in olive-lemur; **board**,
  "Before a question goes up").
- **A label means the same in every picture and in every message**: an A in one picture is not
  another thing's A in the text beside it, and a message names the picture by its name.

## Proposed, not asked for

- **What of "The page of pictures" is a reading**: that new is never shown against an old version
  (the player asked that old versions not keep turning up in mockups, inbox #2706 in spry-marten,
  and why small things were still being added, inbox #2752 in calm-gecko), the ways round an old
  model the game still draws and that a composed picture says so, that every thing has a reason (the
  player asked for one of a fallen tree and of bricks on a roof), that every picture is looked at
  with the game's own camera, feet on floors (their remark was of one picture, in which she walked
  on a wall, inbox #2763 in spry-hedgehog), that their words are searched before a question goes
  into a description or a report (theirs is that feedback is read before work on a thing goes on,
  inbox #2788 in olive-lemur), that a builder delivers in the same form, that no two pictures share
  a name, that the difference has to be visible at the size shown, and that a label keeps its
  meaning from one picture to the next. The rest is the player's.
- **That a model waits for the yes given on the page once the going in without waiting ends**
  (the point right above "The page of pictures") is the filer's reading of the player's word to decide there one by one
  (inbox #2209 in woolly-raven; plush-owl), and holds again when the player says so (inbox #2785 in velvet-sparrow).
- **The form of the picture a by-eye question gets** (only the options and the stages either side,
  each lettered, each said in words) is the filer's proposal, open to the player's correction. The
  player asked for a picture of the options apart from the sheet (woolly-penguin #758).
