# The old evidence may move to a place of its own

**An open thought. Nothing here is to be started** until the player takes it up: "we can think about moving it elsewhere later" (inbox #2911 in calm-ibis). It was put to them as something for after the move to Rust.

**What it would bring:** a fresh copy of `main` up to 2 GB smaller. `docs/evidence/` is about that large.

**Why the old evidence is not deleted instead.** They were for it, "especially if it can easily be regenerated if needed" (inbox #2834 in bouncy-bunny). Looked at folder by folder, only about 10 MB of the 2 GB can be proven to go (pull request #2886, closed without going in; its last review has the count). A folder had to prove all of these:

- **A full recipe:** the command that made the picture is written in the folder, and GitHub has the commit with the script it runs.
- **A clean checkout:** a log, a paper or a run's name gives the game's version with that commit, and nothing says that the checkout was changed.
- **Nobody was asked about it:** no playtest, note, review item or text of the page of pictures put it before the player.
- **Old and let go:** its newest file is older than seven days, and no code, tool, current document, open item or open pull request names it.

Four folders have all four, 49 files. What goes by mistake is gone from `main`, and a list of reasons to stay can never be shown to be whole. Once the game is in Rust, a picture of the old game can be made again only at its old commit, with Godot.

**What a move would have to settle:**

- where the evidence goes, and who can see it there;
- **the links:** records, documents, review items and playtest files show or link these pictures by their path in the repository. Those links would have to change, and a playtest file is never rewritten;
- what a tool, a test or a model's script reads from `docs/evidence/`, which stays or is read from the new place;
- the history, which keeps every file whatever `main` holds. They said that it need not be rewritten: "for now it's okay if the history isn't rewritten since subagents only check out shallow anyway." (inbox #2834 in bouncy-bunny).
