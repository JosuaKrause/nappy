priority: later

# freckled-marten — The new game measures whether her walked sidewalks keep a free line · filed 2026-12-29

**The player's words** (the playtest file is `docs/playtests/2026-11-17-silky-lemur.md`):

- "sure" (inbox #1461 in silky-lemur), written in answer to this question: "may two events at opposite ends of a
  street, whose draws don't see each other, together leave her walked sidewalk with no free line through it?", with the
  pick "leave it open, and close it only if the probe shows free lines lost".

**Read as** (the assistant's reading, not the player's words): the case stays open only while a measurement shows that no
free line is lost to it, so the game in Rust needs that measurement; a loss it shows is what closes the case.

**The context.** The free line is a way along a sidewalk she walks on a route street that costs her nothing. Two rows in
units at the two ends of one walked sidewalk, neither standing on that street, each reaching far into it from opposite
sides, are never judged together (`docs/CITY.md`, "Guarantees"). The old game's measurement is the probe
`tests/probes/m129_zero_cost_line.gd`, which floods such a line along every route of a planned day, and its last figures
are in the record `docs/decisions/2026-11-11-polite-tapir-golden-egret.md`. Nothing in `game/` measures it.

**The band `later`** is the filer's proposal, open to the player's overturn: no words of theirs name one.

**Items.**
1. [the-free-line-measured.md](the-free-line-measured.md)
