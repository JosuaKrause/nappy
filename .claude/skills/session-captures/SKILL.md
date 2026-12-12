---
name: session-captures
description: Where gameplay stills, bursts and run folders are kept as evidence, and what a frame may be said to prove. Load BEFORE copying a capture into docs/evidence/.
---

# Session captures

**The rules not to miss:**

- **New evidence goes in a folder of its own directly under `docs/evidence/`**, named
  `<words>-<slug>-<date>` (polite-sparrow). This skill owns that name, and every other skill
  follows it.
- **`docs/evidence/archive/session-captures/` holds earlier captures only** (polite-sparrow).
- **A capture is dated runtime evidence, never an approved visual reference**: it records one
  build, seed, route and presentation state.
- **Retain what the run was meant to show**, with contradictory results and failed trials, and
  leave the rest in scratch space.
- **Evidence is kept small**: only what is relevant to the item, and a `.gz` is an option for text
  (inbox #2137 in azure-kestrel). The evidence already in the repository is left as it is: a rewritten
  file is a new blob beside the old one, so shrinking or zipping it only adds space (the same note). New
  evidence is at most 1 MB per file as stored (a `.gz` at its compressed size), a folder has no cap of its
  own and no list exempts a file; those are the orchestrating session's choices, open to the player's
  overturn (golden-owl-olive-bison). `tools/lint.sh` fails a file over the cap in a folder dated 2026-12-12
  or later, or that a pull request adds or changes (`tools/check_evidence_folders.py`).
- **A new evidence folder carries a README or manifest** that explains where, why and how the evidence
  came to be (inbox #2138 in amber-lynx): the claim and its limits (why), the command and settings
  (how), and the source revision (where). The filing reads "where" as naming the
  commit its pictures and numbers came from in full, 40 hex digits (inbox #2138 in amber-lynx), and the
  orchestrating session chose to ask for `refs/pull/N/head` beside it for a pull request's head, since a
  squash-merged branch is gone (golden-owl-mossy-walrus); both are open to the player's overturn.
  `tools/lint.sh` fails a folder dated 2026-12-12 or later whose README, GENERATION.md or manifest names
  no commit in full, a folder with no README or manifest, and a README footprint line whose file count
  is not the folder's (`tools/check_evidence_folders.py`). It reads no more of the explanation than a
  40-hex run, and does not check that the commit is reachable (the same check must pass in CI and
  locally), so the why and the how are what a review reads. Folders from before 2026-12-12 stay as they
  are (inbox #2137 in azure-kestrel).
- **A capture that aborts, or a headless display, is reported**, never replaced by a made-up frame.
- **A short clip is committed only when a pull request needs it to show motion; a recording of a
  whole run never is** (PLAYTEST-139 11; woolly-finch 30).
- **An agent's sparse worktree leaves `docs/evidence/` out**: a new file there is committed with
  `git add --sparse <path>`.

## Where new evidence goes, and what its folder is called

Everything a run or a rig leaves as evidence, the folders under
`docs/evidence/archive/session-captures/` included, is dated runtime evidence. It records a
particular build, seed, route and presentation state; it is not an approved visual reference.

For a new capture, use a display-capable session and a bounded command such as:

```sh
tools/shot.sh /private/tmp/nappy-shot.png 4 --seed 4242 --spawn arterial --walk 2s3e
```

New evidence goes in `docs/evidence/<words>-<slug>-<date>/`, a folder named for the queue entry or
the playtest it belongs to (polite-sparrow). `<words>` are the two words of the queue entry
(`busy-otter-roof-cases-2026-09-27/`), and an entry from before names gives its number instead
(`m203-roof-cases-2026-09-26/`): the evidence folder takes its entry's name, in the naming table
the player accepted (PLAYTEST-144 8). Evidence that belongs to a playtest takes the playtest's name
the same way (`playtest-144-phone-v0.18.0-2026-09-26/`). The slug says what it shows, so two
folders for one entry differ by their slugs. When selected artifacts come from a telemetry run,
keep them under that run folder's original name (polite-sparrow).
`docs/evidence/archive/session-captures/<date>/` holds earlier captures only, so nothing new goes
there (polite-sparrow). Update every in-repo link when moving one. If capture aborts or the display
is headless, report it instead of fabricating a frame.

**Retain what the run or rig was meant to show, not everything it happened to write.** Keep the
stills, burst frames, timing sidecars, maps or log excerpts that support the intended claim and its
limits. Keep relevant primary player evidence, contradictory results and failed trials; selection
must not turn mixed evidence into a clean success. What is kept is also small: a log is gzipped where a `.gz` serves and only what is relevant is kept
(inbox #2137 in azure-kestrel), within the 1 MB a new file may be as stored (golden-owl-olive-bison). Leave unrelated automatic screenshots, generic
boot output, irrelevant logs and redundant copies in scratch space. A complete `run.log` belongs
only when its ordered behavior, non-replayable player input, diagnostics or otherwise unrecorded
provenance supports the claim.

A new evidence folder carries a README or manifest that names the claim and its limits and records
the source revision (the commit in full, 40 hex digits), command and settings, plus the seed and timing when they matter. It also says
which run artifacts were retained and why, so a selected still has enough ancestry to interpret
without requiring unrelated neighbors from the same run. Many older folders have neither; what
was written about one is in the decision records — under the entry, milestone or playtest its
name starts with (`tools/decisions.sh M180`), found by searching `docs/decisions/` for its name, or
through the commit that added it (`git log --diff-filter=A -- docs/evidence/<folder>/` names the
pull request) when no record names the folder at all.

## Animation sequences

Motion is a burst. What it writes and how `tools/clip.sh` converts it is in `docs/TELEMETRY.md`,
"Animation bursts". Judge speed from `burst.json`'s frame times, never the 12fps target; capture
and encode overhead is not an animation defect.

**A short clip is committed only when a pull request needs it to show motion; a recording of a whole
run never is** (PLAYTEST-139 11; woolly-finch 30). A burst's MP4 belongs in an evidence folder when
a still cannot show what the PR changed — a turn, a gait, a pursuer arriving. A review video of a
rig run and the trailer are made and watched locally and stay out of the repository.

## Proposed, not asked for

- **That "where" is the full commit, and `refs/pull/N/head` beside it for a pull request's head** is the
  filing's reading of the player's words and the orchestrating session's choice: the player said only that
  a README explains where, why and how the evidence came to be (inbox #2138 in amber-lynx; golden-owl-mossy-walrus).

- **The date in a folder's name is the day the evidence is made** is the filer's reading: the
  player's wording gives the name a date and does not say which day (polite-sparrow).
