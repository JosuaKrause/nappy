priority: now

# pebbly-marmot — A door shuts as soon as whoever came out is there · filed 2026-12-22

**The player's words** (the playtest file is `docs/playtests/2026-12-22-round-heron.md`, inbox #2673 in round-heron), direct quote: "in general doors should close immediately after the person appeared". Of her own door, earlier (inbox #2081 in dappled-otter), direct quote: "since we do have an animation in the beginning now the door should open, then the player should spawn, and the door should close again"

**Read as** (the assistant's reading, not the player's words): it is a rule for every door somebody comes out of, those the game draws later too, and her own front door is meant ("in general"). The door begins to shut as soon as the person is there, with no time standing open behind them.

**Context.** The vehicles' doors are pull request #2671 (the entry minty-squirrel), which puts the rule in theirs (`src/events/data/vehicle_door.gd`). On `main`, her front door stays open 0.6 s after she is out and then shuts (`src/day/door_opening.gd`). It is being built on the branch `fix-her-door-shuts-as-soon-as-she-is-out`, whose pull request takes this entry out.

**The band `now`** is the filer's proposal; the note names none.

**Items.**
1. [her-front-door-shuts-as-she-is-out.md](her-front-door-shuts-as-she-is-out.md)
