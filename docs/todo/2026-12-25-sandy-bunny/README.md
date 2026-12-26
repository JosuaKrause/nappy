priority: now

# sandy-bunny — Whether Godot and the game's code are replaced by Rust or TypeScript · filed 2026-12-25

**The player's words** (the playtest file is `docs/playtests/2026-12-25-gentle-lynx.md`), direct quotes, in the order said:

- "Why not rip out godot completely? That could improve load times. We just need to reimplement the missing parts" · "Also we could switch to a different language like rust with wasm" (inbox #2865 in gentle-lynx).
- "But pictures can be loaded on demand. Godot must be loaded before anything is down. Loading godot takes like a minute right now" · "I meant replacing all godot and game code we use with rust" · "Typescript would also be an option" · "C++ I would avoid" · "Yes build a small rust test / typescript test. It would be a different url?" (inbox #2866 in gentle-lynx).
- "Make it also record stats that I can download" (inbox #2866 in gentle-lynx).

**Read as** (the assistant's reading, not the player's words):

- What is weighed is replacing all of Godot and all of the game's code, by Rust or by TypeScript; C++ is out.
- The reason named is the start of the page: how long it takes before anything is seen.
- A small test in both languages, at an address of its own, is asked for. The move itself is not decided.

**What is open** is three things in this order: the trial, which is being built (branch `trial-the-crowd-in-rust-and-typescript`); the player's own measurement of it on their phone; and their decision after it. **Nothing of the move itself is a task.**

**It meets a decision.** The record jolly-lynx keeps the game on Godot rather than three.js, after the player's own question and their "Okay fair enough" (minty-lemur #793). The words above ask the question again, for Rust or TypeScript. The record is named and not overturned: it stands until the player decides otherwise, and its advice for load time, to measure and shrink the Godot web export first, holds meanwhile.

**How long the start takes, measured** on 2026-12-26 (UTC), the build v0.29.3-700 of `/rc/`, one run in headless Chrome on a desktop computer, with the network held to 10 Mbit/s, the processor slowed 4 times and nothing cached. Times are from the page's opening.

| What | Seconds |
|---|---|
| until the engine (7.2 MB) and the game's file (19.3 MB), both compressed, are downloaded | 28.5 |
| until Godot is up | 1.5 more |
| until the first line of the game's own code | 13 more |
| the rest of the start, until the loading screen is gone | 11 more |
| in all | 53.7 |

**Its limits:** it is no phone's figure (a slowed desktop processor is not a phone, and the graphics were drawn by the processor, with no graphics card), it is one run, and it says nothing of how long a page without Godot would take. Without the two limits the same page's loading screen is gone after 7.8 s. Of the game's file, 16.2 MB of 21.4 MB uncompressed were picture sheets (the orchestrating session's figures of the same build), which a page needs whatever runs it.

**The band `now`** is the filer's proposal: the player named none, and the trial is being built while they wait for its address.

**Items.**
1. [the-trial-is-measured-and-the-move-is-decided.md](the-trial-is-measured-and-the-move-is-decided.md)
2. [pictures-are-loaded-only-when-a-day-needs-them.md](pictures-are-loaded-only-when-a-day-needs-them.md)
