priority: now

# sandy-bunny — The whole game moves from Godot to Rust · filed 2026-12-25

**What is decided** (the record is `docs/decisions/2026-12-25-sandy-bunny.md`): the whole game, engine and code, is written again in Rust, without Godot. It plays as nearly the same as can be checked. **Until the new one has taken the old one's place nothing new comes into how the old game plays.**

**Where it stands:** the whole game is there, from day 1 to the last screen, and plays at https://nappy.josuakrause.com/rc/. The old game plays at `/old/`, and its release v0.29.2 at the front address until the player says that the new one is released. Fourteen days, the escape and every staged scene are the same as in the old game, step by step (the record sandy-bunny-plaid-heron). **What is still missing before a release is one item,** [before-the-front-address.md](before-the-front-address.md).

**How it is built:** [plan.md](plan.md), signed by two planners. The plan has seven steps, 0 to 6. **Steps 0 to 5 are built** (the records sandy-bunny-cozy-newt, sandy-bunny-sandy-otter and sandy-bunny-plaid-heron), and of step 6, the new game taking the old one's place, `/rc/` has turned (sandy-bunny-frosty-hawk). The release, the last comparisons and the old code going are left.

**What waits for the player:** whether the release waits for the cars and for day 1's lesson, the word "release", and what only they can try on their own devices; all are in that item.

**The player's words** (the playtest files are `docs/playtests/2026-12-25-gentle-lynx.md`, `docs/playtests/2026-12-26-plush-hedgehog.md`, `docs/playtests/2026-12-26-calm-ibis.md`, `docs/playtests/2026-12-27-amber-kestrel.md` and `docs/playtests/2026-12-28-freckled-marmot.md`), direct quotes, in the order said:

- "Why not rip out godot completely? That could improve load times. We just need to reimplement the missing parts" · "Also we could switch to a different language like rust with wasm" (inbox #2865 in gentle-lynx).
- "But pictures can be loaded on demand. Godot must be loaded before anything is down. Loading godot takes like a minute right now" · "I meant replacing all godot and game code we use with rust" · "Typescript would also be an option" · "C++ I would avoid" · "Yes build a small rust test / typescript test. It would be a different url?" (inbox #2866 in gentle-lynx).
- "Make it also record stats that I can download" (inbox #2866 in gentle-lynx).
- "Doesn't matter if escape numbers changed. The original numbers weren't that good and are certainly not gospel" (inbox #2890 in plush-hedgehog).
- "rust has a better ceiling if we decide to add more features later. does it make it harder to write the code?" · "I thought our architecture overhaul fixed the ownership issue already" · "you can always fall back to boxing" (inbox #2897 in calm-ibis).
- "okay let's migrate to rust. can we do it progressively? or does it have to go in one go. in that case let's wrap up the current PRs and then start rewriting mostly in parallel and with isolated unit tests so there are no cross dependencies" (inbox #2897 in calm-ibis).
- "create a plan for me to look at", and "okay go ahead" to finishing what is open and to the plan first (calm-ibis, "From the same chat").
- "for the rewrite you can probably go beyond the 12 subagent cap" (inbox #2897 in calm-ibis).
- "use roll ups to merge rust rewrite prs together to avoid ci delays. also use roll ups in general, oo" (inbox #2893 in plush-hedgehog).
- "yes", asked whether the old game may stand still for three weeks to two months so that the rewrite can start (inbox #2897 in calm-ibis).
- "I thought you had merged all open PRs? if not, that's fine as well. need to update the PRs later for after the migration" (inbox #2897 in calm-ibis).
- "Keep everything the same for the rewrite which makes it verifiable. After we switched over completely we can resume features etc" (amber-kestrel, "Keep everything the same").
- "When is /rc/ going to be the rust version? I want to switch ASAP" (inbox #3082 in freckled-marmot).

**Read as** (the assistant's reading, not the player's words):

- The rewrite does not wait for every open pull request. What is nearly ready goes into the old game; what is not stays open and is brought up to date for the new one after the switch.
- "Pictures can be loaded on demand" is why the start can get short without Godot: the page starts with what the title and the first day draw, and each further picture sheet is downloaded before the day that needs it. That way of doing it was the orchestrating session's proposal; the player then said what is loaded when: "load everything that can show up at that day" (inbox #3062 in amber-hedgehog), and it is built so.
- The escape is held to its rules, not to its numbers.
- No change in play, controls or UI comes into the new game before the switch is complete; features resume after it.

## What waits for the new game

**An entry whose work changes the old game's code or its tests is not started there any more: it has the line `after: 2026-12-25-sandy-bunny`,** which `tools/queue.sh` prints behind it. It is taken up in Rust once the switch is done, and a fault it names that the new game does not have closes it. Its band stays and says how urgent it is then.

**What goes on meanwhile:** models, renders and pictures, sounds to listen to, texts, designs and plans, the tools for them, the inbox and the queue. A design, a model or a picture that is a part of a waiting entry may be made; putting it into the game waits. A fault that keeps somebody from playing is mended in the old game all the same.

**Entries without the line, of which a part waits:**
- curly-walrus (everything in the game gets a model), brisk-toad (further models), sandy-penguin (the city at people's scale), mossy-toad (what the fronts still only paint), crisp-chipmunk (the people still drawn by hand), downy-puffin and bouncy-lark (the parents' pictures), quiet-gecko (the water towers), golden-magpie (the parents' long shadows), pebbly-squirrel (the graffiti's signs) and velvet-magpie (what a thing blocks is taken from its model): the models and pictures go on. A picture under a name the game has reaches it by itself; one that needs a change of the code waits.
- fluffy-bison (loose ends the last reviews named) and minty-walrus (tools that leave stale pictures or classes): what is about the game's code waits, what is about a skill or a tool does not.

**One entry with the line has a pull request that still goes into the old game:** sandy-walrus (the tutorial's cars) #2891, the cars at the second crossing. What it leaves open waits.

**What falls away with Godot's slowness** closes only once the new game shows the fault gone: merry-walrus (the game is laggy again), brisk-egret (the sheets' upload to the graphics card) and downy-hare (the web build's frame). plaid-lemur (the lock of the build of Godot's web template) goes with Godot.

**Found on the way, for the builders:** the comments of `src/player/camera_tick_place.gd`, `tests/test_camera_tick_place.gd` and `tests/test_camera_view_gap.gd` say that the day's events run before her in a tick. They run after her (`docs/ARCHITECTURE.md`). The comments are mended only by a pull request that is in the file anyway, and else go with the old game.

## How long the start takes, measured

On 2026-12-26 (UTC), the build v0.29.3-700 of `/rc/`, one run in headless Chrome on a desktop computer, with the network held to 10 Mbit/s, the processor slowed 4 times and nothing cached. Times are from the page's opening. Gate 1 is held, under the same limits, against the later moment named under the table; what step 1 measured is in the record sandy-bunny-cozy-newt.

| What | Seconds |
|---|---|
| until the engine (7.2 MB) and the game's file (19.3 MB), both compressed, are downloaded | 28.5 |
| until Godot is up | 1.5 more |
| until the first line of the game's own code | 13 more |
| the rest of the start, until the loading screen is gone | 11 more |
| in all | 53.7 |

**Its limits:** it is no phone's figure (a slowed desktop processor is not a phone, and the graphics were drawn by the processor, with no graphics card), and it is one run. **It ends before the day is planned:** under the same limits she could walk about 30 s after the loading screen had gone (two later runs, on a busy computer), and that later moment is the old wait step 1 is held to (plan.md, section 9). Without the two limits the same page's loading screen is gone after 7.8 s. Of the game's file, 16.2 MB of 21.4 MB uncompressed were picture sheets, which a page needs whatever runs it, though not at once.

**The band `now`** is the filer's proposal, the player having named none.

**Found beside the builds and reviews, each in an entry of its own:** misty-otter (rules the dawn lacks), velvet-moose (the live events), tall-squirrel (the screens and the root), bouncy-pelican (the page), pebbly-kestrel (contracts and comparisons), freckled-alpaca (the kept log with two tabs), minty-moose (a run and the trailer recorded from the new game, before the old code goes), downy-walrus (the page again), velvet-panda (small leftovers), plaid-magpie (the first page), leafy-toad (staged scenes on the page), and, after the switch, the faults of the old game carried over: lilac-osprey, calm-hedgehog (a patrol car at the curb), misty-gecko (the column's truck), tawny-tapir (what appears or goes in sight), coral-ferret (the caret over a horn), tall-badger (a birch in an archway) and plush-pelican (a morning car at the map's edge).

**Items,** in order.
1. [before-the-front-address.md](before-the-front-address.md): what is missing before the new game is released
2. [the-last-comparisons-with-the-old-game.md](the-last-comparisons-with-the-old-game.md): done before the old code goes; a release does not wait for it
3. [the-new-game-takes-the-old-ones-place.md](the-new-game-takes-the-old-ones-place.md): the old code goes, and the pull requests that waited are taken up
