# What old evidence can be made again

**Why it is here:** the player asked for old evidence that can easily be made again to be deleted
(inbox #2834 in bouncy-bunny), and the table is read and reviewed before anything goes.

**Claim.** `table.md` says for every folder under `docs/evidence/`, as it is at commit
a7972aebd16a4adb30f5ed48f284b378e9e51883 of `main`, which of its pictures and clips would go and what
proves that they can, or which proofs it lacks. Nothing is deleted by it, and it is not the table of the
deletion: that one is made anew on its day (the queue item
`docs/todo/2026-12-25-brisk-gecko/the-old-evidence-is-deleted.md`). MB counts the files as they are, not
git's history, which stays as large.

**How.** `uv run python tools/evidence_deletion.py --ref a7972aebd16a4adb30f5ed48f284b378e9e51883
--day 2026-12-26 --out <file>`; `--list <file>` writes the paths that go, and `--unread <file>` what is to be
read of the folders that lack only the reading. The open pull requests move, so a later run differs where
they do.

## Everything stays unless its folder proves that it can go

A list of reasons to stay can never be shown to be whole, and what goes by mistake is gone from `main`. So a
folder gives up pictures only with every one of these, and the tool looks for each by itself:

1. **A full recipe.** The folder's paper writes the command, and GitHub has its commit with the script the
   command runs. A folder with a script of its own stays, since what that script reads is not known.
2. **A clean checkout.** A log, a paper or a run's name gives the game's version with that commit
   (`v0.21.2-5-g7af21806`), and nothing in the folder says `-dirty`.
3. **Nobody was asked about it.** No playtest, inbox note, review item (open or answered) or text of the page
   of pictures names the folder, and nothing in it looks like a play of the player's.
4. **Old and let go.** Its newest file is older than seven days, and no code, tool, CI step, current document,
   open item, other folder's script or open pull request names it.

**And a person has read it.** `tools/evidence-deletion-read.tsv` has a line for each capture that goes: the
folder's papers, what records say of it and the pull request that brought it were read for a picture put to
the player, and the build line in every picture was looked at. A line lapses when the folder or what is
written about it changes. A folder with no line stays.

Only pictures and clips go; every log, measurement, script and paper stays.

**These are picks, open to the player's overturn** (which old evidence stays is the orchestrating session's
proposal; how a proof is looked for is the builder's). The one that decides the most is how strict proof 2 is:
a README that names a commit in its own words, with no build line, log or run name, is not enough, since a
picture of a changed checkout can lie beside such a sentence.

## The folders that pass the search and stay all the same

| folder | what the reading found |
|---|---|
| `m137-trap-comes-to-her-2026-09-25` | its pull request shows the pictures as "the current proposal" beside questions the player answered there |
| `m183-blackout-2026-09-24` | its record calls the dark escape's colors a proposal put in a review item, and the build line in some of its loose stills says `-dirty` |
| `azure-beaver-authored-scenes-2026-10-08` | a review item asked the player to walk these scenes; no build line names the stills' commit; one run was from a changed checkout |

## What was looked at

- **Every picture that goes:** its build line, at the picture's top right. It is clean and names the commit
  in all but those of two folders whose pictures show none (`leafy-goose-glow-line-gone-2026-12-10`,
  `m108-crowd-car-turn-burst-2026-09-11`), where the run's name or log does.
- **Fifty of them, one by one:** all of the folders with seven or fewer, the city map and the three clips, and
  the rest drawn with Python's `random.Random("brisk-gecko-50")` and `("brisk-gecko-50b")`. All are the game's
  own frames from the builders' runs. Who walks (the mother or the father) is rolled from the seed, so the
  commands are whole.
- **The flags of each command** are declared at its commit. No command was run.
- **The same picture elsewhere:** none that goes is on the page of pictures' branch or in another folder, but
  the automatic city map, which `m108-event-strides-2026-09-12/` has too.

## Limits

- GitHub keeps the first text of the page of pictures and its last hundred edits, those of 2026-12-25 and
  2026-12-26. What the page showed between 2026-12-14 and then is not known from it. The folders that go are
  older than the page, and none shows a new model.
- The board, a shared document outside the repository, was not searched.
- What the game draws at the old commit is the same scene, not the same bytes: a walk is driven by the clock
  on the wall, so the crowd stands a few pixels apart.
