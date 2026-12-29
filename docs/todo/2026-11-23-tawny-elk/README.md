priority: later
after: 2026-12-29-leafy-quail

# tawny-elk — Reads of an inner class's fields are seen by no check · filed 2026-11-23

**It is about the old game** (a check of the old game's code), which gets no more work: it closes when that code goes (leafy-quail), unless the game in Rust has the same.

**What is wrong.** `tools/check_field_reads.py` finds a read of a `var` that another class under `src/` declares at the top level of a file with a `class_name` or an autoload name. A var only an inner class declares is not a var to it (its header says so). So reads of another file's inner-class fields appear in neither `tools/field_reads.txt` nor any item: `SealPlanner.Candidate`'s `id`, `strength` and `def_ids` and `SitedSeal`'s `segment`, `candidate` and `along` (`src/routes/seal_planner.gd`), and `ResistanceSteps.Step`'s `is_pickup`, `index`, `title` and `target_kind` (`src/resistance/resistance_steps.gd`), read from other files such as `src/resistance/resistance_director.gd`, `src/ui/hud.gd` and `src/dev/route_rig_planner.gd`. The field-reads rule (**designing-classes**, "Fields are not API") is unenforced there. A filing from a review, not from the player's words; the band, `later`, is the filer's proposal.

**Found by** the design of the scene recipes' pass (the design `minty-quail-scene-recipes-pass`, local to the orchestrator's checkout and never committed).

**What a builder does.** Either teach the check inner classes reached as `Outer.Inner` (listing today's reads in `tools/field_reads.txt`, a list that only shrinks), or put each of these behind methods by hand, and say which and why. The builder's list is every field of the three inner classes (`Candidate`'s `id`, `strength`, `def_ids`; `SitedSeal`'s `segment`, `candidate`, `along`; `Step`'s `index`, `title`, `is_pickup`, `target_kind`), and the reads are found by `rg -n '\.(id|strength|def_ids|segment|candidate|along|index|title|is_pickup|target_kind)\b' src`, run again and each hit judged by its receiver (`index` and `title` are read in `src/resistance/resistance_director.gd` and `src/ui/hud.gd`, among others). A check's count change is explained to the check before the pull request opens.

**Shown fixed.** `tools/check_field_reads.py` lists today's reads of these fields in `tools/field_reads.txt` and fails on any new read of one from another file; or no read of these fields from another file remains and the check says so.
