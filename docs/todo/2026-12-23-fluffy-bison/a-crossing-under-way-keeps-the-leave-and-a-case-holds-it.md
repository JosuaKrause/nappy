# A crossing under way keeps the leave to cross, and a case holds it

**What it is.** A thought that sends her across a street keeps the crosswalk's thought down for that one crossing. The leave ends once she is more than a crosswalk's reach from where the thought went up, but not while she is already on her way over (`SeenThingWatcher._end_the_leave()`, `src/player/hints/seen_thing_watcher.gd`).

**What is missing** (the last review of pull request #2724, https://github.com/JosuaKrause/nappy/pull/2724#pullrequestreview-6483915971): `docs/EVENTS.md` gives the three ways the leave ends and not this exception, and no case holds that distance does not end a crossing under way.

**Built when:** `docs/EVENTS.md` says it, and a case in `tests/test_hint_watchers.gd` fails when the distance ends a crossing under way.
