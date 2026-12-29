# Playtest gentle-lynx — Yes to the engine change; leaving Godot, and a small test in Rust and TypeScript

2026-12-25.

Three notes captured into the inbox by the orchestrating session from the session chat on 2026-12-26
(UTC): inbox #2864, a yes to the one change to the engine's own code; #2865, whether to leave Godot for
faster loading, or another language; #2866, a small test in Rust and in TypeScript, with a word
appended to it. The quote blocks are the player's words; everything else is the assistant's, marked as
such.

## #2864

1. **The note.**

   > Out it in the web version and I can measure

2. **Context** (the assistant's):

   Said in the chat on 2026-12-26 (UTC), in answer to the orchestrator's question whether the web version on /rc/ should get the one change to Godot's own code that pull request #2862 carries (the engine remembers which function of a script a name means, instead of searching for it at every call), once the reviewer finds nothing more. The player had asked before it: "What changes to the engine are you proposing?" and was told what it does, how large it is (about 90 lines in five files of the script part), how it is kept and taken out again, that a third fault had been mended and not yet checked, and that no phone was measured. The question was put because of their earlier words on another change of the engine, "I wouldn't go to hack the engine just yet." (#700 in velvet-marten).

3. **Read as:** (the assistant's interpretation, not the player's words)

   "Out" is read as "Put". A yes to #2862: it goes into the web version on /rc/ once its review finds nothing more, and the player then measures it on the phone (a frame recording). It lifts #700 for this change alone, not for engine changes in general. Whether it stays for a release is open until that measurement.

## #2865

1. **The note.**

   > Why not rip out godot completely? That could improve load times. We just need to reimplement the missing parts
   >
   > Also we could switch to a different language like rust with wasm

2. **Context** (the assistant's):

   Two messages in the chat on 2026-12-26 (UTC), after the yes to the engine change of #2862. The orchestrator answered the first with figures of /rc/ (v0.29.3-700, compressed): Godot 7.3 MB, the game's own file 19.3 MB, 16.2 MB of its 21.4 MB uncompressed being picture sheets, so that three quarters of the download stay without Godot; about 85,000 lines of code in src/ to translate, plus the tests; and that the lag is nearly all the game's own code, which Godot interprets, so a compiled language could be several times faster there (not measured). It suggested: first the phone measurement of the changed engine; if that is not enough, only the people and cars rebuilt once as a small test in a fast language and measured on the phone; then that part moved, and leaving Godot considered only after that. It asked whether to build the small test now. The second message came in answer. Earlier on the subject: #793 in minty-lemur, record jolly-lynx (the game stays on Godot rather than three.js).

3. **Read as:** (the assistant's interpretation, not the player's words)

   A question and an idea, not an order: leaving Godot for load time, and Rust compiled to WebAssembly as the language. Nothing is decided. The small test (one part of the crowd's step in Rust, measured on the phone beside today's) waits for the player's answer. Loading pictures only when a day needs them is the orchestrator's proposal for the load time.

## #2866

1. **The note.**

   > But pictures can be loaded on demand. Godot must be loaded before anything is down. Loading godot takes like a minute right now
   >
   > I meant replacing all godot and game code we use with rust
   >
   > Typescript would also be an option
   >
   > C++ I would avoid
   >
   > Yes build a small rust test / typescript test. It would be a different url?

2. **Context** (the assistant's):

   Five messages in the chat on 2026-12-26 (UTC), one after another while the orchestrator timed the page's start, following #2865 (leaving Godot; Rust with wasm). The orchestrator had offered a small test: the people's walking once in Rust on a separate test page, with two numbers on the phone (how long today's way takes, how long Rust takes).

3. **Read as:** (the assistant's interpretation, not the player's words)

   The idea is to replace Godot and all of the game's code, by Rust or TypeScript; C++ is out. The reason named is the start: about a minute before anything is seen, while pictures could come on demand. A small test in both languages is asked for now, at an address of its own. It is a test: the move itself is not decided.

4. **The player's words.**

   > Make it also record stats that I can download
