# misty-marmot — M shows the map at /rc/ with ?debug=1 · 2026-12-29

**The player's words:** "M doesn't work on rc in debug mode." (inbox #3108 in breezy-llama)

The debug view's keys, `M` with the map of the day among them, were built for a debug build alone. The page at `/rc/next/` was
one until the switch; `/rc/` is a published page, so the keys went with the switch. **The page of the channel `rc` asked with
`?debug=1` has the whole debug view now**: `M`, `1` to `7`, `P`, `F9` and `B`, and `?debug=1&layers=map` shows the map on a
phone, where a tap takes it away.

**Only the debug view's own switches ask for the channel.** The run's configuration still says that the page is no debug build,
so a run is saved and counted as before, and the words that a debug build alone reads (`at`, `tile`, `force`, `pelican`,
`frame-trace`) stay its own. The review opened `/rc/` with `?debug=1` over a saved run, and the run was byte for byte the same.

**Our pick, open to the player:** the page at the front address answers no key and has no map, whatever it is asked.

**Rejected:** publishing `/rc/` as a debug build, which would have switched on all of those with it.

What the page does is held in Chrome by `try.mjs`, on the page built as `rc` and as `release`. `docs/TELEMETRY.md`, "The debug
view", says which page has what.
