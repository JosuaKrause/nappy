# sandy-bunny — The whole game moves from Godot to Rust, beside the old one · 2026-12-26

**Asked in October: whether the game leaves Godot, and it stayed (the record jolly-lynx, the game stays on Godot rather than three.js) · overturned on 2026-12-26 to the whole game in Rust, without Godot, by the player.** Their words (inbox #2897 in calm-ibis): "rust has a better ceiling if we decide to add more features later. does it make it harder to write the code?" · "I thought our architecture overhaul fixed the ownership issue already" · "you can always fall back to boxing" · "okay let's migrate to rust. can we do it progressively? or does it have to go in one go. in that case let's wrap up the current PRs and then start rewriting mostly in parallel and with isolated unit tests so there are no cross dependencies". With the plan in hand they were asked whether the old game may stand still for three weeks to two months so that the rewrite can start, and said "yes".

This record replaces jolly-lynx. Of its reasons against, two still hold and are what the player now accepts: a rewrite of the whole code, and weeks to months with no new gameplay. A third holds too and is work of the plan: the test rigs, the recipes and the way clips are made are Godot's. That three.js only renders and is for 3D is about three.js, which is not what the game moves to; what Godot does beside rendering is written anew (plan.md, section 2). Its advice for the load time, to shrink the Godot web export first, no longer holds: the wait has two halves, Godot with the game's code and the download of nearly all pictures before anything is seen, and only a page without Godot can show something early.

The entry is sandy-bunny, whose signed plan is `docs/todo/2026-12-29-leafy-quail/plan.md`; the record sandy-bunny-teal-sparrow closes it. This filing finishes two of its items: the trial, which is measured and decided on here, and the pictures loaded on demand, which are steps 1 and 3 of the plan.

## What was weighed

- **Godot kept,** and its lag worked at piece by piece. The start stays as long as it is.
- **Rust inside Godot, part by part.** godot-rust calls its web export experimental and needs a nightly compiler, Godot's extensions need headers that GitHub Pages does not send, and the start stays as it is until Godot is gone.
- **TypeScript.** The player: "Typescript would also be an option", "C++ I would avoid" (inbox #2866 in gentle-lynx). In the trial's table below a step in TypeScript takes 1.6 to 2.1 times Rust's with 200 people, 0.9 to 1.7 times with 400, where the runs of the two overlap, and 1.1 to 1.8 times with 800; on the player's phone 1.5 to 1.9 times. They chose Rust. **Read as** (the assistant's reading, not the player's words): for the room it leaves for more features, since they said "rust has a better ceiling if we decide to add more features later" and asked in the same message whether it makes the code harder to write.
- **The whole game in one cut.** Nothing to open until the end, and every fault at once.
- **A Rust game beside the old one, which grows until it takes its place.** This one.

## The trial's figures

The walking people of the crowd, the same step on the same ground, in Chrome on a PC at the size of the player's phone; both ports have everybody at Godot's places, bit for bit, at 132,000 places (`trials/rust-and-typescript/README.md`; Godot's column is pull request #2901's).

| One step | Rust | TypeScript | Godot |
|---|---|---|---|
| 200 people | 0.022 to 0.026 ms | 0.042 to 0.047 ms | 2.74 to 2.98 ms |
| 400 people | 0.044 to 0.076 ms | 0.069 to 0.073 ms | 5.43 to 6.00 ms |
| 800 people | 0.084 to 0.132 ms | 0.139 to 0.148 ms | 11.1 to 11.5 ms |

**Godot takes about 120 times Rust's time for this step. It is no ratio of the whole game:** the slice is 43 to 50 in 100 of what the crowd costs in a step without cars, and 27 to 29 with 34 cars; events, the baby's meter, shadows and the drawing are not in it. On the player's phone Rust took 0.035, 0.066 and 0.131 ms for 200, 400 and 800 people and TypeScript 0.067, 0.103 and 0.196, the middle of their four runs (`docs/evidence/sandy-bunny-plans-2026-12-26/the-trial-on-the-phone.json`). The player decided before Godot's column was in. The start of the whole game, one run in a slowed Chrome: 53.7 s (the record sandy-bunny-teal-sparrow).

## How the plan came about

Two planners, a Fable and an Opus one, wrote a plan each apart, criticized each other's, and signed one after two rounds; a reader of neither side read the draft. All of it, with the scripts that counted, is in `docs/evidence/sandy-bunny-plans-2026-12-26/`.

**The Fable planner conceded:** routes, regions and closures belong to the first step, since a city cannot be made without them; settings, rows and shapes are contracts and no first wave, since they name each other in rings; an event is a core and its abilities, since an ability handed the whole event does not compile; how others see her is made after her step and not before; rollups are squashed, as the repository allows nothing else; the list of files of the other plan is the cut of the game. **It held** the letters baked into a sheet for all text, that the recordings leave the tests after the switch, and that the bound for her slide is measured before it is set.

**The Opus planner conceded:** the bake of the drawn pictures without Godot is a part of its own, before the switch; no browser text; three authors for the contracts and not one; recorded answers looked up by step and question and never by their order; a real city, made by the new game, before the first gate; one to two weeks as a length of time. **It held** that the big wave of parts waits behind the first gate, one module for the angles with two sources, and that a gate missed twice is the player's to decide on and not a stop of our own.

**The fresh reader changed:** walks recorded for the proof, since nobody walks in the old full runs; the phone's speed asked again at steps 3 and 4; the start called fair only once people and events are in it; the length of time, counted again; room for more in the game as a reason of the player's own, with a figure for it.

**What the plan rejected,** each with its reason, is in its last section ("What was rejected, and why"): among them a gate on a recorded city, a trait for each of the old classes' 1,159 public methods, an engine or `wgpu`, Rust's own sines, new behavior before the switch, and an address that changes as soon as one day can be played.

## The old game until the switch

**It stands still in how it plays.** What may still change:
- the pull requests that were nearly ready on 2026-12-26 go in: #2888, #2901, #2838, #2891, #2892, #2898, #2899 and #2341;
- a fault that keeps somebody from playing is mended, in both games;
- models, renders and pictures under a name the game has, sounds to listen to, texts, designs, the queue and the inbox go on.

The pull requests that were not ready stay open and are brought up to date for the new game after the switch ("need to update the PRs later for after the migration", inbox #2897 in calm-ibis): #2640, #2781, #2762 and #2748.

**How the queue shows it:** each entry whose work changes the old game's code or tests has the line `after: 2026-12-25-sandy-bunny`. `tools/queue.sh` knows the line, prints it, holds the entry behind sandy-bunny and lets go of it by itself when sandy-bunny closes; band and text of the entry stay. **Rejected:** the band `parked`, which loses each entry's own band and reads as set aside; a sentence in each entry, which no tool shows; a rule in one place alone, which whoever picks from the queue does not see.

## Open to the player's overturn

- That the line stands on entries about the old game's tests, rigs and speed too, and not only on those that change how it plays (the filer's reading of the plan's section 14, which lets nothing under `src/`, `tests/` and `scenes/` change).
- That models and pictures go on during the move (the plan's, told to them with the question they said yes to).
- What share of the helpers' work goes into the rewrite, and what is enough at steps 1 and 2. They are asked once step 1 stands.
